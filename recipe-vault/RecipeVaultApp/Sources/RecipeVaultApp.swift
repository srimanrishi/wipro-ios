import AuthenticationModule
import RecipeVaultCore
import SwiftUI

/// Application entry point composing the shared cookbook store, navigation coordinator, and authentication state.
@main
struct RecipeVaultApp: App {
    @State private var authViewModel = AuthenticationViewModel()
    @State private var cookbookStore = CookbookStore()
    @State private var navigationCoordinator = VaultNavigationCoordinator()

    var body: some Scene {
        WindowGroup {
            AppRootView(
                authViewModel: authViewModel,
                cookbookStore: cookbookStore,
                navigationCoordinator: navigationCoordinator
            )
            .tint(VaultTheme.accent)
        }
    }
}
