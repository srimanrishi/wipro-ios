import Foundation
import Observation
import RecipeVaultCore

/// Presentation and action logic for viewing, favouriting, and safely deleting a single recipe.
@MainActor
@Observable
public final class RecipeDetailViewModel {
    public let recipeID: UUID
    public var isShowingDeleteConfirmation: Bool = false
    public var checkedIngredientIDs: Set<UUID> = []

    private let store: CookbookStore

    public init(recipeID: UUID, store: CookbookStore) {
        self.recipeID = recipeID
        self.store = store
    }

    /// Live recipe lookup so edits and favourite toggles update the screen immediately.
    public var recipe: Recipe? {
        store.recipe(withID: recipeID)
    }

    /// Dynamic delete confirmation title emphasizing favourite protection when applicable.
    public var deleteConfirmationTitle: String {
        guard let recipe else { return "Delete Recipe?" }
        return recipe.isFavourite ? "Delete Favourite Recipe?" : "Delete Recipe?"
    }

    /// Dynamic confirmation prompt ensuring favourite recipes are not deleted accidentally.
    public var deleteConfirmationMessage: String {
        guard let recipe else {
            return "Are you sure you want to delete this recipe?"
        }
        if recipe.isFavourite {
            return "\"\(recipe.name)\" is marked as a Favourite. Are you sure you want to remove it from your cookbook? This action cannot be undone."
        }
        return "Are you sure you want to delete \"\(recipe.name)\"? This action cannot be undone."
    }

    /// Requests the delete confirmation prompt.
    public func requestDeleteConfirmation() {
        isShowingDeleteConfirmation = true
    }

    /// Toggles the recipe's favourite status in a single tap.
    public func toggleFavourite() {
        store.toggleFavourite(id: recipeID)
    }

    /// Toggles an ingredient's temporary cooking check-off state.
    public func toggleIngredientChecked(_ ingredientID: UUID) {
        if checkedIngredientIDs.contains(ingredientID) {
            checkedIngredientIDs.remove(ingredientID)
        } else {
            checkedIngredientIDs.insert(ingredientID)
        }
    }

    /// Deletes the recipe after user confirmation.
    public func confirmDelete() {
        isShowingDeleteConfirmation = false
        store.deleteRecipe(id: recipeID)
    }
}
