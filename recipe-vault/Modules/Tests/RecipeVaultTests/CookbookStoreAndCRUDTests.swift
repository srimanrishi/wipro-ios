import Foundation
import RecipeDetailModule
import RecipeVaultCore
import Testing

@Suite("Cookbook Persistence, CRUD, and Delete Confirmation")
@MainActor
struct CookbookStoreAndCRUDTests {

    @Test("JSON repository seeds starter recipes on first launch and persists subsequent edits")
    func jsonRepositoryRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("RecipeVaultTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("recipes.json")
        let repo = JSONRecipeRepository(fileURL: fileURL, seedOnFirstLaunch: true)

        let store = CookbookStore(repository: repo)
        #expect(store.recipes.count == DefaultRecipeSeed.recipes().count)

        let added = Recipe(
            name: "Avocado Toast",
            cuisine: "American",
            mealType: .breakfast,
            preparationTimeMinutes: 8,
            ingredients: [
                Ingredient(name: "Sourdough bread", quantity: "2 slices"),
                Ingredient(name: "Avocado", quantity: "1 ripe")
            ],
            steps: ["Toast bread.", "Mash avocado and spread on top."],
            notes: "Add chili flakes."
        )
        store.addRecipe(added)

        let reloadedStore = CookbookStore(repository: repo)
        #expect(reloadedStore.recipe(withID: added.id)?.name == "Avocado Toast")
    }

    @Test("Detail view model warns specifically when deleting a favourite recipe")
    func deleteConfirmationWarnsForFavouriteRecipe() {
        let favRecipe = Recipe(
            name: "Butter Chicken",
            cuisine: "Indian",
            mealType: .dinner,
            preparationTimeMinutes: 45,
            ingredients: [Ingredient(name: "Chicken", quantity: "500 g")],
            steps: ["Simmer in spiced tomato butter sauce."],
            isFavourite: true
        )
        let regularRecipe = Recipe(
            name: "Boiled Egg",
            cuisine: "Continental",
            mealType: .breakfast,
            preparationTimeMinutes: 10,
            ingredients: [Ingredient(name: "Egg", quantity: "2")],
            steps: ["Boil for 7 minutes."],
            isFavourite: false
        )

        let repo = InMemoryRecipeRepository(initialRecipes: [favRecipe, regularRecipe])
        let store = CookbookStore(repository: repo)

        let favDetailVM = RecipeDetailViewModel(recipeID: favRecipe.id, store: store)
        favDetailVM.requestDeleteConfirmation()
        #expect(favDetailVM.isShowingDeleteConfirmation)
        #expect(favDetailVM.deleteConfirmationTitle == "Delete Favourite Recipe?")
        #expect(favDetailVM.deleteConfirmationMessage.contains("Favourite"))

        let regularDetailVM = RecipeDetailViewModel(recipeID: regularRecipe.id, store: store)
        regularDetailVM.requestDeleteConfirmation()
        #expect(regularDetailVM.deleteConfirmationTitle == "Delete Recipe?")
        #expect(!regularDetailVM.deleteConfirmationMessage.contains("Favourite"))

        favDetailVM.confirmDelete()
        #expect(store.recipe(withID: favRecipe.id) == nil)
        #expect(store.recipes.count == 1)
    }
}
