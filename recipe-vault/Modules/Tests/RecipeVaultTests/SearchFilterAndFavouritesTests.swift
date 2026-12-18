import Foundation
import RecipeListModule
import RecipeVaultCore
import Testing

@Suite("Search, Meal Type Filtering, and Favourites")
@MainActor
struct SearchFilterAndFavouritesTests {

    private func makeSampleStore() -> CookbookStore {
        let recipes = [
            Recipe(
                name: "Pancakes",
                cuisine: "American",
                mealType: .breakfast,
                preparationTimeMinutes: 15,
                ingredients: [Ingredient(name: "Maple syrup", quantity: "2 tbsp"), Ingredient(name: "Flour", quantity: "1 cup")],
                steps: ["Whisk batter and cook on griddle."],
                isFavourite: true
            ),
            Recipe(
                name: "Garlic Stir Fry",
                cuisine: "Thai",
                mealType: .dinner,
                preparationTimeMinutes: 20,
                ingredients: [Ingredient(name: "Garlic", quantity: "5 cloves"), Ingredient(name: "Tofu", quantity: "250 g")],
                steps: ["Stir-fry tofu with garlic and soy sauce."],
                isFavourite: false
            ),
            Recipe(
                name: "Mango Sorbet",
                cuisine: "Mexican",
                mealType: .desserts,
                preparationTimeMinutes: 10,
                ingredients: [Ingredient(name: "Mango", quantity: "2 cups")],
                steps: ["Blend frozen mango until smooth."],
                isFavourite: true
            )
        ]
        return CookbookStore(repository: InMemoryRecipeRepository(initialRecipes: recipes))
    }

    @Test("Search matches both recipe name and ingredient names")
    func searchMatchesNameAndIngredients() {
        let store = makeSampleStore()
        let listVM = RecipeListViewModel(store: store)

        listVM.searchQuery = "pancake"
        #expect(listVM.filteredRecipes.map(\.name) == ["Pancakes"])

        listVM.searchQuery = "garlic"
        #expect(listVM.filteredRecipes.map(\.name) == ["Garlic Stir Fry"])

        listVM.searchQuery = "syrup"
        #expect(listVM.filteredRecipes.map(\.name) == ["Pancakes"])
    }

    @Test("Meal type and favourites filters compose cleanly and support single-tap toggle")
    func mealTypeAndFavouritesFiltering() {
        let store = makeSampleStore()
        let listVM = RecipeListViewModel(store: store)

        listVM.showFavouritesOnly = true
        #expect(listVM.filteredRecipes.count == 2)

        listVM.selectedMealType = .desserts
        #expect(listVM.filteredRecipes.map(\.name) == ["Mango Sorbet"])

        listVM.clearFilters()
        #expect(listVM.filteredRecipes.count == 3)

        let dedicatedFavVM = RecipeListViewModel(store: store, isDedicatedFavouritesMode: true)
        #expect(dedicatedFavVM.filteredRecipes.count == 2)

        let stirFryID = store.recipes.first { $0.name == "Garlic Stir Fry" }!.id
        listVM.toggleFavourite(id: stirFryID)
        #expect(dedicatedFavVM.filteredRecipes.count == 3)

        listVM.toggleFavourite(id: stirFryID)
        #expect(dedicatedFavVM.filteredRecipes.count == 2)
    }
}
