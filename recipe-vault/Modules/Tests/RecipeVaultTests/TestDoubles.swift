import Foundation
import RecipeVaultCore

/// Thread-safe in-memory repository for deterministic unit tests.
final class InMemoryRecipeRepository: RecipeRepositoryProtocol, @unchecked Sendable {
    private var storage: [Recipe]
    private let lock = NSLock()

    init(initialRecipes: [Recipe] = []) {
        self.storage = initialRecipes
    }

    func loadRecipes() throws -> [Recipe] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    func saveRecipes(_ recipes: [Recipe]) throws {
        lock.lock()
        defer { lock.unlock() }
        storage = recipes
    }
}

/// Configurable mock biometric service for testing Face ID available, unavailable, cancel, and failure flows.
struct MockBiometricAuthService: BiometricAuthProviding {
    let availability: BiometricAvailability
    let authResult: BiometricAuthResult

    func checkAvailability() -> BiometricAvailability {
        availability
    }

    func authenticate(reason: String) async -> BiometricAuthResult {
        authResult
    }
}

/// Creates an isolated `UserDefaults` suite per test case.
func makeIsolatedDefaults(suiteName: String = UUID().uuidString) -> UserDefaults {
    let defaults = UserDefaults(suiteName: suiteName)!
    defaults.removePersistentDomain(forName: suiteName)
    return defaults
}
