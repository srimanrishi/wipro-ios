import DashboardModule
import Foundation
import RecipeEditorModule
import RecipeListModule
import RecipeVaultCore
import Testing

@Suite("Dashboard Stats, Navigation Transitions, and Recipe Editor")
@MainActor
struct DashboardAndEditorValidationTests {

    @Test("Dashboard metrics and navigation transitions sync with Recipe List")
    func dashboardStatsAndCoordinatorTransitions() {
        let store = CookbookStore(repository: InMemoryRecipeRepository(initialRecipes: DefaultRecipeSeed.recipes()))
        let coordinator = VaultNavigationCoordinator()
        let dashboardVM = DashboardViewModel(store: store, coordinator: coordinator)
        let listVM = RecipeListViewModel(store: store)

        #expect(dashboardVM.stats.totalRecipes == 5)
        #expect(dashboardVM.stats.totalCuisines == 5)
        #expect(dashboardVM.stats.favouriteRecipesCount == 2)

        dashboardVM.openMealType(.breakfast)
        #expect(coordinator.selectedTab == .recipes)
        if let pending = coordinator.consumePendingFilters() {
            listVM.applyExternalFilters(mealType: pending.mealType, favouritesOnly: pending.favouritesOnly)
        }
        #expect(listVM.selectedMealType == .breakfast)
        #expect(listVM.filteredRecipes.count == 1)

        dashboardVM.openFavourites()
        #expect(coordinator.selectedTab == .favourites)
    }

    @Test("Editor validates required fields and cleanly creates and updates recipes")
    func editorValidationAddAndEdit() {
        let store = CookbookStore(repository: InMemoryRecipeRepository())
        let addVM = RecipeEditorViewModel(mode: .add, store: store)

        addVM.preparationTimeText = "0"
        #expect(!addVM.save())
        #expect(addVM.validationErrors.nameError != nil)
        #expect(addVM.validationErrors.cuisineError != nil)
        #expect(addVM.validationErrors.prepTimeError != nil)
        #expect(addVM.validationErrors.ingredientsError != nil)
        #expect(addVM.validationErrors.stepsError != nil)
        #expect(store.recipes.isEmpty)

        addVM.name = "Lemon Herb Salmon"
        addVM.cuisine = "Mediterranean"
        addVM.mealType = .dinner
        addVM.preparationTimeText = "22"
        addVM.ingredients = [
            Ingredient(name: "Salmon fillet", quantity: "2"),
            Ingredient(name: "Lemon", quantity: "1")
        ]
        addVM.cookingSteps = [
            EditableCookingStep(text: "Season salmon with lemon juice and herbs."),
            EditableCookingStep(text: "Bake at 200C for 15 minutes.")
        ]
        addVM.notes = "Serve with roasted asparagus."
        addVM.isFavourite = true

        #expect(addVM.save())
        #expect(store.recipes.count == 1)

        let savedRecipe = store.recipes[0]
        let editVM = RecipeEditorViewModel(mode: .edit(savedRecipe), store: store)
        editVM.preparationTimeText = "25"
        editVM.ingredients[0].quantity = "4 fillets"
        editVM.cookingSteps[1].text = "Bake at 200C for 18 minutes."

        #expect(editVM.save())
        #expect(store.recipes.count == 1)
        let updated = store.recipe(withID: savedRecipe.id)
        #expect(updated?.preparationTimeMinutes == 25)
        #expect(updated?.ingredients.first?.quantity == "4 fillets")
        #expect(updated?.steps.last == "Bake at 200C for 18 minutes.")
        #expect(updated?.createdAt == savedRecipe.createdAt)
    }
}
