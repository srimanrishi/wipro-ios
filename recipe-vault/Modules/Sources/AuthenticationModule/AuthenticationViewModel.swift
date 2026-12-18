import Foundation
import Observation
import RecipeVaultCore

/// Manages launch biometric (Face ID) authentication and local manual login fallback with field validations.
@MainActor
@Observable
public final class AuthenticationViewModel {
    public private(set) var isUnlocked: Bool = false
    public private(set) var isAuthenticatingBiometrics: Bool = false
    public private(set) var biometricsAvailable: Bool = false
    public private(set) var biometricKind: BiometricKind = .none
    public private(set) var biometricStatusMessage: String?

    public var showManualLogin: Bool = false
    public var isSetupMode: Bool = false
    public var username: String = ""
    public var password: String = ""
    public var confirmPassword: String = ""
    public private(set) var validationErrors = CredentialValidationErrors()
    public private(set) var authErrorMessage: String?

    private var hasAttemptedLaunchBiometrics: Bool = false
    private let biometricService: any BiometricAuthProviding
    private let credentialsStore: any LocalCredentialsManaging

    /// Creates an authentication view model with injectable biometric and credential services.
    public init(
        biometricService: any BiometricAuthProviding = LiveBiometricAuthService(),
        credentialsStore: any LocalCredentialsManaging = UserDefaultsLocalCredentialsStore()
    ) {
        self.biometricService = biometricService
        self.credentialsStore = credentialsStore
        refreshBiometricAvailability()
    }

    /// Returns the currently stored local username so the UI can provide helpful context.
    public var defaultHintText: String {
        if credentialsStore.storedUsername == UserDefaultsLocalCredentialsStore.defaultUsername {
            return "Default local credentials: username \"chef\", passcode \"1234\"."
        }
        return "Sign in with your saved local username and passcode."
    }

    /// Evaluates whether Face ID / Touch ID is currently available on this device.
    public func refreshBiometricAvailability() {
        switch biometricService.checkAvailability() {
        case .available(let kind):
            biometricsAvailable = true
            biometricKind = kind
            biometricStatusMessage = nil
        case .unavailable(let reason):
            biometricsAvailable = false
            biometricKind = .none
            biometricStatusMessage = reason
            showManualLogin = true
        }
    }

    /// Automatically initiates Face ID once when the lock screen first appears.
    public func performInitialAuthenticationIfNeeded() async {
        guard !isUnlocked, !hasAttemptedLaunchBiometrics else { return }
        hasAttemptedLaunchBiometrics = true
        refreshBiometricAvailability()

        if biometricsAvailable {
            await authenticateWithBiometrics()
        } else {
            showManualLogin = true
        }
    }

    /// Triggers biometric verification and unlocks on success, falling back gracefully on error or cancellation.
    public func authenticateWithBiometrics() async {
        guard !isAuthenticatingBiometrics else { return }
        isAuthenticatingBiometrics = true
        authErrorMessage = nil

        let result = await biometricService.authenticate(
            reason: "Unlock Recipe Vault to access your personal cookbook."
        )
        isAuthenticatingBiometrics = false

        switch result {
        case .authenticated:
            unlockAndClearSecrets()
        case .cancelled:
            biometricStatusMessage = "\(biometricKind.displayName) was cancelled. You can retry or use manual login."
            showManualLogin = true
        case .unavailable(let reason):
            biometricsAvailable = false
            biometricKind = .none
            biometricStatusMessage = reason
            showManualLogin = true
        case .failed(let message):
            biometricStatusMessage = message
            showManualLogin = true
        }
    }

    /// Validates and submits either manual sign-in or local credential setup.
    /// - Returns: `true` if authentication succeeded and the vault unlocked.
    @discardableResult
    public func submitManualAuthentication() -> Bool {
        authErrorMessage = nil

        if isSetupMode {
            let errors = credentialsStore.validateRegistration(
                username: username,
                password: password,
                confirmPassword: confirmPassword
            )
            validationErrors = errors
            guard !errors.hasErrors else { return false }

            credentialsStore.updateCredentials(username: username, password: password)
            unlockAndClearSecrets()
            return true
        } else {
            let errors = credentialsStore.validateSignIn(username: username, password: password)
            validationErrors = errors
            guard !errors.hasErrors else { return false }

            guard credentialsStore.authenticate(username: username, password: password) else {
                authErrorMessage = "Incorrect username or passcode. Please check your credentials."
                return false
            }

            unlockAndClearSecrets()
            return true
        }
    }

    /// Switches between Sign In and Create/Update Local Passcode modes while resetting transient errors.
    public func toggleMode(isSetup: Bool) {
        isSetupMode = isSetup
        validationErrors = CredentialValidationErrors()
        authErrorMessage = nil
        confirmPassword = ""
    }

    /// Re-locks the cookbook and prepares for biometric or manual re-authentication.
    public func lockVault() {
        isUnlocked = false
        hasAttemptedLaunchBiometrics = false
        password = ""
        confirmPassword = ""
        validationErrors = CredentialValidationErrors()
        authErrorMessage = nil
        refreshBiometricAvailability()
    }

    private func unlockAndClearSecrets() {
        password = ""
        confirmPassword = ""
        validationErrors = CredentialValidationErrors()
        authErrorMessage = nil
        biometricStatusMessage = nil
        isUnlocked = true
    }
}
