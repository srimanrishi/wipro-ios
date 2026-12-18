import Foundation
import Observation

/// Top-level tabs available once the user unlocks Recipe Vault.
public enum VaultTab: String, CaseIterable, Identifiable, Sendable {
    case dashboard = "Dashboard"
    case recipes = "Recipes"
    case favourites = "Favourites"

    public var id: String { rawValue }
}

/// Coordinates cross-module navigation transitions (e.g., Dashboard shortcuts -> filtered Recipe List).
@MainActor
@Observable
public final class VaultNavigationCoordinator {
    public var selectedTab: VaultTab = .dashboard
    public var requestedMealTypeFilter: MealType?
    public var requestedFavouritesOnly: Bool = false
    public var requestedRecipeID: UUID?

    public init() {}

    /// Opens the Recipe List tab with optional pre-applied filter state.
    public func openRecipeList(mealType: MealType? = nil, favouritesOnly: Bool = false) {
        requestedMealTypeFilter = mealType
        requestedFavouritesOnly = favouritesOnly
        selectedTab = favouritesOnly ? .favourites : .recipes
    }

    /// Opens the Recipe List/Favourites tab and drills directly into a specific recipe.
    public func openRecipeDetail(id: UUID) {
        requestedRecipeID = id
        selectedTab = .recipes
    }

    /// Clears pending one-shot meal type filter requests once consumed by the destination module.
    public func consumePendingFilters() -> (mealType: MealType?, favouritesOnly: Bool)? {
        guard requestedMealTypeFilter != nil || requestedFavouritesOnly else {
            return nil
        }
        let filters = (requestedMealTypeFilter, requestedFavouritesOnly)
        requestedMealTypeFilter = nil
        requestedFavouritesOnly = false
        return filters
    }

    /// Consumes a pending deep-link recipe ID once handled by the navigation stack.
    public func consumePendingRecipeID() -> UUID? {
        defer { requestedRecipeID = nil }
        return requestedRecipeID
    }
}

/// Central reactive store managing all cookbook recipes, persistence synchronization, and error reporting.
@MainActor
@Observable
public final class CookbookStore {
    public private(set) var recipes: [Recipe] = []
    public private(set) var lastErrorMessage: String?

    private let repository: any RecipeRepositoryProtocol

    /// Initializes the store and loads persisted recipes immediately.
    /// - Parameter repository: Persistence backend used to load and save recipes.
    public init(repository: any RecipeRepositoryProtocol = JSONRecipeRepository()) {
        self.repository = repository
        load()
    }

    /// Aggregated metrics computed live from the current recipe list.
    public var stats: CookbookStats {
        CookbookStats.compute(from: recipes)
    }

    /// Reloads all recipes from disk, surfacing recoverable errors without crashing.
    public func load() {
        do {
            recipes = try repository.loadRecipes()
                .sorted { $0.createdAt > $1.createdAt }
            lastErrorMessage = nil
        } catch {
            recipes = []
            lastErrorMessage = "Unable to load saved recipes: \(error.localizedDescription)"
        }
    }

    /// Finds a recipe by its unique identifier.
    public func recipe(withID id: UUID) -> Recipe? {
        recipes.first { $0.id == id }
    }

    /// Adds a new recipe and immediately persists the updated cookbook.
    public func addRecipe(_ recipe: Recipe) {
        var updated = recipes
        updated.insert(recipe, at: 0)
        commit(updated)
    }

    /// Updates an existing recipe matching `recipe.id` and immediately persists changes.
    public func updateRecipe(_ recipe: Recipe) {
        guard let index = recipes.firstIndex(where: { $0.id == recipe.id }) else {
            return
        }
        var updated = recipes
        var modified = recipe
        modified.updatedAt = Date()
        updated[index] = modified
        commit(updated)
    }

    /// Deletes a recipe by ID and persists the change.
    public func deleteRecipe(id: UUID) {
        let updated = recipes.filter { $0.id != id }
        guard updated.count != recipes.count else { return }
        commit(updated)
    }

    /// Toggles the favourite status of a recipe with a single action and persists immediately.
    public func toggleFavourite(id: UUID) {
        guard let index = recipes.firstIndex(where: { $0.id == id }) else {
            return
        }
        var updated = recipes
        updated[index].isFavourite.toggle()
        updated[index].updatedAt = Date()
        commit(updated)
    }

    /// Clears any displayed persistence error banner.
    public func clearError() {
        lastErrorMessage = nil
    }

    private func commit(_ updatedRecipes: [Recipe]) {
        recipes = updatedRecipes
        do {
            try repository.saveRecipes(updatedRecipes)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "Failed to save cookbook changes: \(error.localizedDescription)"
        }
    }
}
