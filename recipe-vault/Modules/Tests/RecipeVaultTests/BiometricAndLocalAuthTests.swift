import AuthenticationModule
import Foundation
import RecipeVaultCore
import Testing

@Suite("Biometric and Local Manual Authentication")
@MainActor
struct BiometricAndLocalAuthTests {

    @Test("Automatic Face ID unlocks cookbook on launch when available")
    func faceIDUnlocksOnLaunch() async {
        let defaults = makeIsolatedDefaults()
        let credentials = UserDefaultsLocalCredentialsStore(defaults: defaults)
        let biometric = MockBiometricAuthService(
            availability: .available(.faceID),
            authResult: .authenticated
        )
        let vm = AuthenticationViewModel(biometricService: biometric, credentialsStore: credentials)

        #expect(vm.biometricsAvailable)
        #expect(vm.biometricKind == .faceID)
        #expect(!vm.isUnlocked)

        await vm.performInitialAuthenticationIfNeeded()

        #expect(vm.isUnlocked)
        #expect(vm.authErrorMessage == nil)
    }

    @Test("Unavailable Face ID automatically opens manual login with explanation")
    func unavailableBiometricsShowsManualLogin() async {
        let defaults = makeIsolatedDefaults()
        let credentials = UserDefaultsLocalCredentialsStore(defaults: defaults)
        let biometric = MockBiometricAuthService(
            availability: .unavailable(reason: "Face ID is not enrolled."),
            authResult: .unavailable(reason: "Face ID is not enrolled.")
        )
        let vm = AuthenticationViewModel(biometricService: biometric, credentialsStore: credentials)

        await vm.performInitialAuthenticationIfNeeded()

        #expect(!vm.isUnlocked)
        #expect(!vm.biometricsAvailable)
        #expect(vm.showManualLogin)
        #expect(vm.biometricStatusMessage == "Face ID is not enrolled.")
    }

    @Test("Cancelled Face ID falls back to manual login")
    func cancelledFaceIDFallsBackToManual() async {
        let defaults = makeIsolatedDefaults()
        let credentials = UserDefaultsLocalCredentialsStore(defaults: defaults)
        let biometric = MockBiometricAuthService(
            availability: .available(.faceID),
            authResult: .cancelled
        )
        let vm = AuthenticationViewModel(biometricService: biometric, credentialsStore: credentials)

        await vm.authenticateWithBiometrics()

        #expect(!vm.isUnlocked)
        #expect(vm.showManualLogin)
        #expect(vm.biometricStatusMessage?.contains("cancelled") == true)
    }

    @Test("Manual login enforces basic field validations")
    func manualLoginValidatesInputs() {
        let defaults = makeIsolatedDefaults()
        let credentials = UserDefaultsLocalCredentialsStore(defaults: defaults)
        let biometric = MockBiometricAuthService(
            availability: .unavailable(reason: "No hardware"),
            authResult: .unavailable(reason: "No hardware")
        )
        let vm = AuthenticationViewModel(biometricService: biometric, credentialsStore: credentials)

        vm.username = "ab"
        vm.password = "12"
        let didUnlockShort = vm.submitManualAuthentication()

        #expect(!didUnlockShort)
        #expect(!vm.isUnlocked)
        #expect(vm.validationErrors.usernameError != nil)
        #expect(vm.validationErrors.passwordError != nil)

        vm.username = "chef"
        vm.password = "9999"
        let didUnlockWrong = vm.submitManualAuthentication()
        #expect(!didUnlockWrong)
        #expect(vm.authErrorMessage != nil)

        vm.username = "chef"
        vm.password = "1234"
        let didUnlockValid = vm.submitManualAuthentication()
        #expect(didUnlockValid)
        #expect(vm.isUnlocked)
    }

    @Test("Updating local passcode validates matching confirmation and unlocks")
    func updateLocalPasscodeAndLockVault() {
        let defaults = makeIsolatedDefaults()
        let credentials = UserDefaultsLocalCredentialsStore(defaults: defaults)
        let biometric = MockBiometricAuthService(
            availability: .unavailable(reason: "Unavailable"),
            authResult: .unavailable(reason: "Unavailable")
        )
        let vm = AuthenticationViewModel(biometricService: biometric, credentialsStore: credentials)
        vm.toggleMode(isSetup: true)

        vm.username = "alex"
        vm.password = "secret1"
        vm.confirmPassword = "secret2"
        #expect(!vm.submitManualAuthentication())
        #expect(vm.validationErrors.confirmPasswordError == "Passcodes do not match.")

        vm.confirmPassword = "secret1"
        #expect(vm.submitManualAuthentication())
        #expect(vm.isUnlocked)

        vm.lockVault()
        #expect(!vm.isUnlocked)

        vm.toggleMode(isSetup: false)
        vm.username = "alex"
        vm.password = "secret1"
        #expect(vm.submitManualAuthentication())
        #expect(vm.isUnlocked)
    }
}
