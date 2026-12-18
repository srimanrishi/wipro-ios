import CryptoKit
import Foundation

/// Validation errors produced by the manual local authentication form.
public struct CredentialValidationErrors: Equatable, Sendable {
    public var usernameError: String?
    public var passwordError: String?
    public var confirmPasswordError: String?

    public init(
        usernameError: String? = nil,
        passwordError: String? = nil,
        confirmPasswordError: String? = nil
    ) {
        self.usernameError = usernameError
        self.passwordError = passwordError
        self.confirmPasswordError = confirmPasswordError
    }

    public var hasErrors: Bool {
        usernameError != nil || passwordError != nil || confirmPasswordError != nil
    }
}

/// Validates and verifies manual local login credentials when biometric authentication is unavailable or bypassed.
public protocol LocalCredentialsManaging: Sendable {
    var storedUsername: String { get }
    func validateSignIn(username: String, password: String) -> CredentialValidationErrors
    func validateRegistration(username: String, password: String, confirmPassword: String) -> CredentialValidationErrors
    func authenticate(username: String, password: String) -> Bool
    func updateCredentials(username: String, password: String)
}

/// Stores hashed local fallback credentials in `UserDefaults` with a pre-seeded demo account (`chef` / `1234`).
public final class UserDefaultsLocalCredentialsStore: LocalCredentialsManaging, @unchecked Sendable {
    private enum Keys {
        static let username = "recipe_vault_local_username"
        static let passwordHash = "recipe_vault_local_password_hash"
    }

    public static let defaultUsername = "chef"
    public static let defaultPassword = "1234"

    private let defaults: UserDefaults
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        seedDefaultIfNeeded()
    }

    public var storedUsername: String {
        lock.lock()
        defer { lock.unlock() }
        return defaults.string(forKey: Keys.username) ?? Self.defaultUsername
    }

    public func validateSignIn(username: String, password: String) -> CredentialValidationErrors {
        var errors = CredentialValidationErrors()
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedUser.isEmpty {
            errors.usernameError = "Username is required."
        } else if trimmedUser.count < 3 {
            errors.usernameError = "Username must be at least 3 characters."
        }

        if password.isEmpty {
            errors.passwordError = "Passcode is required."
        } else if password.count < 4 {
            errors.passwordError = "Passcode must be at least 4 characters."
        }

        return errors
    }

    public func validateRegistration(
        username: String,
        password: String,
        confirmPassword: String
    ) -> CredentialValidationErrors {
        var errors = validateSignIn(username: username, password: password)
        if confirmPassword.isEmpty {
            errors.confirmPasswordError = "Please confirm your passcode."
        } else if password != confirmPassword {
            errors.confirmPasswordError = "Passcodes do not match."
        }
        return errors
    }

    public func authenticate(username: String, password: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let savedUser = (defaults.string(forKey: Keys.username) ?? Self.defaultUsername).lowercased()
        let savedHash = defaults.string(forKey: Keys.passwordHash) ?? Self.hash(Self.defaultPassword)

        return trimmedUser == savedUser && Self.hash(password) == savedHash
    }

    public func updateCredentials(username: String, password: String) {
        lock.lock()
        defer { lock.unlock() }

        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(trimmedUser, forKey: Keys.username)
        defaults.set(Self.hash(password), forKey: Keys.passwordHash)
    }

    private func seedDefaultIfNeeded() {
        lock.lock()
        defer { lock.unlock() }

        if defaults.string(forKey: Keys.username) == nil || defaults.string(forKey: Keys.passwordHash) == nil {
            defaults.set(Self.defaultUsername, forKey: Keys.username)
            defaults.set(Self.hash(Self.defaultPassword), forKey: Keys.passwordHash)
        }
    }

    private static func hash(_ value: String) -> String {
        let digest = SHA256.hash(data: Data(value.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
