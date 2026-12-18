import Foundation
import Observation
import RecipeVaultCore

/// Mode configuring the editor for creating a new recipe or updating an existing one.
public enum RecipeEditorMode: Sendable {
    case add
    case edit(Recipe)
}

/// Validation feedback surfaced on the Add/Edit Recipe form.
public struct RecipeValidationErrors: Equatable, Sendable {
    public var nameError: String?
    public var cuisineError: String?
    public var prepTimeError: String?
    public var ingredientsError: String?
    public var stepsError: String?

    public init(
        nameError: String? = nil,
        cuisineError: String? = nil,
        prepTimeError: String? = nil,
        ingredientsError: String? = nil,
        stepsError: String? = nil
    ) {
        self.nameError = nameError
        self.cuisineError = cuisineError
        self.prepTimeError = prepTimeError
        self.ingredientsError = ingredientsError
        self.stepsError = stepsError
    }

    public var hasErrors: Bool {
        nameError != nil
            || cuisineError != nil
            || prepTimeError != nil
            || ingredientsError != nil
            || stepsError != nil
    }
}

/// Identifiable wrapper for cooking step text entries to avoid index-based list mutations crashing SwiftUI.
public struct EditableCookingStep: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var text: String

    public init(id: UUID = UUID(), text: String = "") {
        self.id = id
        self.text = text
    }
}

/// Form state, field validation, and persistence bridge for Add & Edit Recipe workflows.
@MainActor
@Observable
public final class RecipeEditorViewModel {
    public var name: String
    public var cuisine: String
    public var mealType: MealType
    public var preparationTimeText: String
    public var ingredients: [Ingredient]
    public var cookingSteps: [EditableCookingStep]
    public var notes: String
    public var isFavourite: Bool
    public private(set) var validationErrors = RecipeValidationErrors()

    public let isEditing: Bool
    private let existingRecipe: Recipe?
    private let store: CookbookStore

    /// Suggested cuisines for quick one-tap entry.
    public static let suggestedCuisines = [
        "Italian", "Indian", "Mexican", "Japanese", "Mediterranean", "American", "Thai"
    ]

    public init(mode: RecipeEditorMode, store: CookbookStore) {
        self.store = store

        switch mode {
        case .add:
            self.isEditing = false
            self.existingRecipe = nil
            self.name = ""
            self.cuisine = ""
            self.mealType = .dinner
            self.preparationTimeText = "20"
            self.ingredients = [Ingredient(name: "", quantity: "")]
            self.cookingSteps = [EditableCookingStep(text: "")]
            self.notes = ""
            self.isFavourite = false

        case .edit(let recipe):
            self.isEditing = true
            self.existingRecipe = recipe
            self.name = recipe.name
            self.cuisine = recipe.cuisine
            self.mealType = recipe.mealType
            self.preparationTimeText = "\(max(1, recipe.preparationTimeMinutes))"
            self.ingredients = recipe.ingredients.isEmpty
                ? [Ingredient(name: "", quantity: "")]
                : recipe.ingredients
            self.cookingSteps = recipe.steps.isEmpty
                ? [EditableCookingStep(text: "")]
                : recipe.steps.map { EditableCookingStep(text: $0) }
            self.notes = recipe.notes
            self.isFavourite = recipe.isFavourite
        }
    }

    public var screenTitle: String {
        isEditing ? "Edit Recipe" : "Add Recipe"
    }

    /// Appends a blank ingredient row.
    public func addIngredientRow() {
        ingredients.append(Ingredient(name: "", quantity: ""))
    }

    /// Removes an ingredient row safely while keeping at least one input row available.
    public func removeIngredient(id: UUID) {
        ingredients.removeAll { $0.id == id }
        if ingredients.isEmpty {
            ingredients.append(Ingredient(name: "", quantity: ""))
        }
    }

    /// Appends a blank cooking step row.
    public func addStepRow() {
        cookingSteps.append(EditableCookingStep(text: ""))
    }

    /// Removes a cooking step row safely while keeping at least one input row available.
    public func removeStep(id: UUID) {
        cookingSteps.removeAll { $0.id == id }
        if cookingSteps.isEmpty {
            cookingSteps.append(EditableCookingStep(text: ""))
        }
    }

    /// Increments or decrements preparation time safely by the given delta.
    public func adjustPreparationTime(by delta: Int) {
        let current = Int(preparationTimeText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 15
        let updated = max(1, current + delta)
        preparationTimeText = "\(updated)"
    }

    /// Validates all fields and persists the new or updated recipe.
    /// - Returns: `true` if validation passed and the recipe was saved.
    @discardableResult
    public func save() -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCuisine = cuisine.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedPrepTime = Int(preparationTimeText.trimmingCharacters(in: .whitespacesAndNewlines))

        let cleanedIngredients = ingredients.compactMap { item -> Ingredient? in
            let itemName = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let itemQty = item.quantity.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !itemName.isEmpty else { return nil }
            return Ingredient(id: item.id, name: itemName, quantity: itemQty)
        }

        let cleanedSteps = cookingSteps
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var errors = RecipeValidationErrors()
        if trimmedName.isEmpty {
            errors.nameError = "Recipe name is required."
        }
        if trimmedCuisine.isEmpty {
            errors.cuisineError = "Cuisine is required."
        }
        if parsedPrepTime == nil || (parsedPrepTime ?? 0) <= 0 {
            errors.prepTimeError = "Enter a preparation time of at least 1 minute."
        }
        if cleanedIngredients.isEmpty {
            errors.ingredientsError = "Add at least one ingredient."
        }
        if cleanedSteps.isEmpty {
            errors.stepsError = "Add at least one cooking step."
        }

        validationErrors = errors
        guard !errors.hasErrors, let validPrepTime = parsedPrepTime else {
            return false
        }

        let now = Date()
        let cleanedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existingRecipe {
            let updated = Recipe(
                id: existingRecipe.id,
                name: trimmedName,
                cuisine: trimmedCuisine,
                mealType: mealType,
                preparationTimeMinutes: validPrepTime,
                ingredients: cleanedIngredients,
                steps: cleanedSteps,
                notes: cleanedNotes,
                isFavourite: isFavourite,
                createdAt: existingRecipe.createdAt,
                updatedAt: now
            )
            store.updateRecipe(updated)
        } else {
            let created = Recipe(
                name: trimmedName,
                cuisine: trimmedCuisine,
                mealType: mealType,
                preparationTimeMinutes: validPrepTime,
                ingredients: cleanedIngredients,
                steps: cleanedSteps,
                notes: cleanedNotes,
                isFavourite: isFavourite,
                createdAt: now,
                updatedAt: now
            )
            store.addRecipe(created)
        }

        return true
    }
}
