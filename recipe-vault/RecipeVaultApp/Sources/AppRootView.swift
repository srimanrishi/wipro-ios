import AuthenticationModule
import DashboardModule
import RecipeDetailModule
import RecipeEditorModule
import RecipeListModule
import RecipeVaultCore
import SwiftUI

/// Root coordinator switching between the Face ID / local lock screen and the authenticated cookbook tabs.
struct AppRootView: View {
    @Bindable var authViewModel: AuthenticationViewModel
    @Bindable var cookbookStore: CookbookStore
    @Bindable var navigationCoordinator: VaultNavigationCoordinator

    @State private var dashboardViewModel: DashboardViewModel
    @State private var allRecipesViewModel: RecipeListViewModel
    @State private var favouritesViewModel: RecipeListViewModel

    init(
        authViewModel: AuthenticationViewModel,
        cookbookStore: CookbookStore,
        navigationCoordinator: VaultNavigationCoordinator
    ) {
        self.authViewModel = authViewModel
        self.cookbookStore = cookbookStore
        self.navigationCoordinator = navigationCoordinator
        _dashboardViewModel = State(
            initialValue: DashboardViewModel(store: cookbookStore, coordinator: navigationCoordinator)
        )
        _allRecipesViewModel = State(
            initialValue: RecipeListViewModel(store: cookbookStore, isDedicatedFavouritesMode: false)
        )
        _favouritesViewModel = State(
            initialValue: RecipeListViewModel(store: cookbookStore, isDedicatedFavouritesMode: true)
        )
    }

    var body: some View {
        Group {
            if authViewModel.isUnlocked {
                authenticatedContent
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                AuthenticationView(viewModel: authViewModel)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authViewModel.isUnlocked)
        .alert(
            "Cookbook Storage Notice",
            isPresented: Binding(
                get: { cookbookStore.lastErrorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        cookbookStore.clearError()
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                cookbookStore.clearError()
            }
        } message: {
            Text(cookbookStore.lastErrorMessage ?? "")
        }
    }

    private var authenticatedContent: some View {
        TabView(selection: $navigationCoordinator.selectedTab) {
            DashboardView(
                viewModel: dashboardViewModel,
                onLockVault: {
                    authViewModel.lockVault()
                },
                detailDestination: { recipeID in
                    makeDetailView(for: recipeID)
                },
                addRecipeDestination: {
                    makeAddRecipeView()
                }
            )
            .tabItem {
                Label("Dashboard", systemImage: "square.grid.2x2.fill")
            }
            .tag(VaultTab.dashboard)

            RecipeListView(
                viewModel: allRecipesViewModel,
                coordinator: navigationCoordinator,
                detailDestination: { recipeID in
                    makeDetailView(for: recipeID)
                },
                addRecipeDestination: {
                    makeAddRecipeView()
                }
            )
            .tabItem {
                Label("Recipes", systemImage: "book.pages.fill")
            }
            .tag(VaultTab.recipes)

            RecipeListView(
                viewModel: favouritesViewModel,
                coordinator: nil,
                detailDestination: { recipeID in
                    makeDetailView(for: recipeID)
                },
                addRecipeDestination: {
                    makeAddRecipeView()
                }
            )
            .tabItem {
                Label("Favourites", systemImage: "heart.fill")
            }
            .tag(VaultTab.favourites)
        }
    }

    private func makeDetailView(for recipeID: UUID) -> some View {
        RecipeDetailView(
            viewModel: RecipeDetailViewModel(recipeID: recipeID, store: cookbookStore),
            editDestination: { recipe in
                RecipeEditorView(
                    viewModel: RecipeEditorViewModel(mode: .edit(recipe), store: cookbookStore)
                )
            }
        )
    }

    private func makeAddRecipeView() -> some View {
        RecipeEditorView(
            viewModel: RecipeEditorViewModel(mode: .add, store: cookbookStore)
        )
    }
}
