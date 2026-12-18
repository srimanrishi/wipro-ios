import Foundation
import Observation
import RecipeVaultCore

/// Presentation and filtering logic for the Recipe List and dedicated Favourites screens.
@MainActor
@Observable
public final class RecipeListViewModel {
    public var searchQuery: String = ""
    public var selectedMealType: MealType?
    public var showFavouritesOnly: Bool

    /// Indicates whether this view model powers the dedicated Favourites tab.
    public let isDedicatedFavouritesMode: Bool

    private let store: CookbookStore

    public init(
        store: CookbookStore,
        isDedicatedFavouritesMode: Bool = false
    ) {
        self.store = store
        self.isDedicatedFavouritesMode = isDedicatedFavouritesMode
        self.showFavouritesOnly = isDedicatedFavouritesMode
    }

    /// Recipes matching active search query (name or ingredient), meal-type filter, and favourites toggle.
    public var filteredRecipes: [Recipe] {
        store.recipes.filter { recipe in
            if (isDedicatedFavouritesMode || showFavouritesOnly) && !recipe.isFavourite {
                return false
            }
            if let selectedMealType, recipe.mealType != selectedMealType {
                return false
            }
            return recipe.matches(searchQuery: searchQuery)
        }
    }

    /// Total unfiltered count of recipes in the vault (or total favourites in dedicated mode).
    public var baselineRecipeCount: Int {
        isDedicatedFavouritesMode
            ? store.recipes.filter(\.isFavourite).count
            : store.recipes.count
    }

    /// Whether any search or filter criterion is currently active.
    public var hasActiveFilters: Bool {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty
            || selectedMealType != nil
            || (!isDedicatedFavouritesMode && showFavouritesOnly)
    }

    /// Applies one-shot filter parameters forwarded from the Dashboard navigation coordinator.
    public func applyExternalFilters(mealType: MealType?, favouritesOnly: Bool) {
        selectedMealType = mealType
        if !isDedicatedFavouritesMode {
            showFavouritesOnly = favouritesOnly
        }
    }

    /// Resets search query and all user-applied filters.
    public func clearFilters() {
        searchQuery = ""
        selectedMealType = nil
        if !isDedicatedFavouritesMode {
            showFavouritesOnly = false
        }
    }

    /// Toggles the favourite indicator for a single recipe.
    public func toggleFavourite(id: UUID) {
        store.toggleFavourite(id: id)
    }
}
