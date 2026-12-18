import Foundation
import LocalAuthentication

/// Supported biometric hardware types surfaced to the authentication UI.
public enum BiometricKind: Equatable, Sendable {
    case faceID
    case touchID
    case opticID
    case none

    /// User-facing label describing the detected biometric method.
    public var displayName: String {
        switch self {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        case .none: return "Biometrics"
        }
    }

    /// SF Symbol name matching the biometric hardware type.
    public var systemImage: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.shield"
        }
    }
}

/// Availability evaluation result before attempting biometric authentication.
public enum BiometricAvailability: Equatable, Sendable {
    case available(BiometricKind)
    case unavailable(reason: String)
}

/// Outcome of a biometric authentication prompt.
public enum BiometricAuthResult: Equatable, Sendable {
    case authenticated
    case cancelled
    case unavailable(reason: String)
    case failed(message: String)
}

/// Protocol abstracting biometric authentication so the UI and view model are fully testable.
public protocol BiometricAuthProviding: Sendable {
    func checkAvailability() -> BiometricAvailability
    func authenticate(reason: String) async -> BiometricAuthResult
}

/// Live `LocalAuthentication` implementation evaluating Face ID / biometrics on device.
public struct LiveBiometricAuthService: BiometricAuthProviding {
    public init() {}

    public func checkAvailability() -> BiometricAvailability {
        let context = LAContext()
        var authError: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError)

        if canEvaluate {
            return .available(mapBiometryType(context.biometryType))
        }

        let reason = mapLAErrorMessage(authError)
        return .unavailable(reason: reason)
    }

    public func authenticate(reason: String) async -> BiometricAuthResult {
        let context = LAContext()
        context.localizedFallbackTitle = "Use Manual Login"

        var authError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            return .unavailable(reason: mapLAErrorMessage(authError))
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            return success ? .authenticated : .failed(message: "Biometric verification did not succeed.")
        } catch let error as LAError {
            return mapLAErrorToResult(error)
        } catch {
            return .failed(message: error.localizedDescription)
        }
    }

    private func mapBiometryType(_ type: LABiometryType) -> BiometricKind {
        switch type {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .opticID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }

    private func mapLAErrorToResult(_ error: LAError) -> BiometricAuthResult {
        switch error.code {
        case .userCancel, .systemCancel, .appCancel:
            return .cancelled
        case .userFallback:
            return .cancelled
        case .biometryNotAvailable, .biometryNotEnrolled, .passcodeNotSet:
            return .unavailable(reason: mapLAErrorMessage(error as NSError))
        case .biometryLockout:
            return .unavailable(reason: "Face ID is locked out after multiple failed attempts. Use manual login.")
        case .authenticationFailed:
            return .failed(message: "Face ID could not recognize you. Try again or use manual login.")
        default:
            return .failed(message: error.localizedDescription)
        }
    }

    private func mapLAErrorMessage(_ error: NSError?) -> String {
        guard let nsError = error else {
            return "Biometric authentication is unavailable on this device."
        }
        let laError = LAError(_nsError: nsError)
        switch laError.code {
        case .biometryNotAvailable:
            return "Face ID hardware is unavailable on this device."
        case .biometryNotEnrolled:
            return "Face ID is not set up on this device. Please sign in manually."
        case .biometryLockout:
            return "Face ID is temporarily locked. Please sign in manually."
        case .passcodeNotSet:
            return "Device passcode is not configured. Please sign in manually."
        default:
            return nsError.localizedDescription
        }
    }
}
