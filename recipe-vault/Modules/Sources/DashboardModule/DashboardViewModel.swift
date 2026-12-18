import Foundation
import Observation
import RecipeVaultCore

/// Presentation model for the Cookbook Dashboard home screen.
@MainActor
@Observable
public final class DashboardViewModel {
    private let store: CookbookStore
    private let coordinator: VaultNavigationCoordinator

    public init(store: CookbookStore, coordinator: VaultNavigationCoordinator) {
        self.store = store
        self.coordinator = coordinator
    }

    /// Live summary metrics computed from the shared cookbook store.
    public var stats: CookbookStats {
        store.stats
    }

    /// Number of saved recipes matching a specific meal category.
    public func recipeCount(for mealType: MealType) -> Int {
        store.recipes.filter { $0.mealType == mealType }.count
    }

    /// Distinct cuisines currently represented in the cookbook, sorted alphabetically.
    public var cuisinesList: [String] {
        let trimmed = store.recipes
            .map { $0.cuisine.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var seen = Set<String>()
        return trimmed.filter { item in
            seen.insert(item.lowercased()).inserted
        }.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// Navigates to the full Recipe List with all filters cleared.
    public func openAllRecipes() {
        coordinator.openRecipeList(mealType: nil, favouritesOnly: false)
    }

    /// Navigates directly to the Favourites view.
    public func openFavourites() {
        coordinator.openRecipeList(mealType: nil, favouritesOnly: true)
    }

    /// Navigates to the Recipe List pre-filtered to a selected meal category.
    public func openMealType(_ mealType: MealType) {
        coordinator.openRecipeList(mealType: mealType, favouritesOnly: false)
    }

    /// Toggles a recipe's favourite flag directly from the recent recipes section.
    public func toggleFavourite(id: UUID) {
        store.toggleFavourite(id: id)
    }
}
