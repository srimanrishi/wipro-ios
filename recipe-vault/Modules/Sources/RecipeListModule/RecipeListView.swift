import RecipeVaultCore
import SwiftUI

/// Scrollable list of saved recipes with live search (name or ingredient), meal-type filters, and favourites toggle.
public struct RecipeListView<DetailDestination: View, AddRecipeDestination: View>: View {
    @Bindable private var viewModel: RecipeListViewModel
    private let coordinator: VaultNavigationCoordinator?

    @State private var selectedRecipeID: UUID?
    @State private var isPresentingAddRecipe: Bool = false

    private let detailDestination: (UUID) -> DetailDestination
    private let addRecipeDestination: () -> AddRecipeDestination

    public init(
        viewModel: RecipeListViewModel,
        coordinator: VaultNavigationCoordinator? = nil,
        @ViewBuilder detailDestination: @escaping (UUID) -> DetailDestination,
        @ViewBuilder addRecipeDestination: @escaping () -> AddRecipeDestination
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        self.detailDestination = detailDestination
        self.addRecipeDestination = addRecipeDestination
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar

                ScrollView {
                    if viewModel.filteredRecipes.isEmpty {
                        emptyStateView
                            .padding(.top, 48)
                            .padding(.horizontal, 24)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.filteredRecipes) { recipe in
                                Button {
                                    selectedRecipeID = recipe.id
                                } label: {
                                    RecipeCardView(recipe: recipe) {
                                        viewModel.toggleFavourite(id: recipe.id)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
            .background(VaultTheme.groupedBackground)
            .navigationTitle(viewModel.isDedicatedFavouritesMode ? "Favourites" : "Recipes")
            .vaultNavigationTitleDisplayMode(.large)
            .searchable(
                text: $viewModel.searchQuery,
                prompt: "Search by recipe name or ingredient"
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isPresentingAddRecipe = true
                    } label: {
                        Label("Add Recipe", systemImage: "plus")
                    }
                }
            }
            .navigationDestination(item: $selectedRecipeID) { recipeID in
                detailDestination(recipeID)
            }
            .sheet(isPresented: $isPresentingAddRecipe) {
                addRecipeDestination()
            }
            .onAppear {
                syncCoordinatorRequests()
            }
            .onChange(of: coordinator?.selectedTab) { _, _ in
                syncCoordinatorRequests()
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if !viewModel.isDedicatedFavouritesMode {
                    FilterChip(
                        title: "Favourites",
                        systemImage: viewModel.showFavouritesOnly ? "heart.fill" : "heart",
                        isSelected: viewModel.showFavouritesOnly,
                        activeTint: VaultTheme.favouriteRed
                    ) {
                        viewModel.showFavouritesOnly.toggle()
                    }
                }

                FilterChip(
                    title: "All",
                    systemImage: nil,
                    isSelected: viewModel.selectedMealType == nil,
                    activeTint: VaultTheme.accent
                ) {
                    viewModel.selectedMealType = nil
                }

                ForEach(MealType.allCases) { mealType in
                    FilterChip(
                        title: mealType.rawValue,
                        systemImage: mealType.systemImage,
                        isSelected: viewModel.selectedMealType == mealType,
                        activeTint: VaultTheme.accent
                    ) {
                        if viewModel.selectedMealType == mealType {
                            viewModel.selectedMealType = nil
                        } else {
                            viewModel.selectedMealType = mealType
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(VaultTheme.groupedBackground)
    }

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: viewModel.isDedicatedFavouritesMode ? "heart.slash" : "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)

            if viewModel.baselineRecipeCount == 0 {
                Text(viewModel.isDedicatedFavouritesMode ? "No Favourite Recipes Yet" : "Your Cookbook Is Empty")
                    .font(.headline)

                Text(
                    viewModel.isDedicatedFavouritesMode
                        ? "Tap the heart icon on any recipe to keep your favourite dishes one step away."
                        : "Add your first recipe to start building your personal collection."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

                if !viewModel.isDedicatedFavouritesMode {
                    Button {
                        isPresentingAddRecipe = true
                    } label: {
                        Label("Add Recipe", systemImage: "plus")
                            .fontWeight(.semibold)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(VaultTheme.accent, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 4)
                }
            } else {
                Text("No Matching Recipes")
                    .font(.headline)

                Text("Try clearing your search term or selecting a different meal type filter.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if viewModel.hasActiveFilters {
                    Button("Clear Filters") {
                        viewModel.clearFilters()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VaultTheme.accent)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
    }

    private func syncCoordinatorRequests() {
        guard let coordinator else { return }
        if !viewModel.isDedicatedFavouritesMode, let filters = coordinator.consumePendingFilters() {
            viewModel.applyExternalFilters(mealType: filters.mealType, favouritesOnly: filters.favouritesOnly)
        }
        if let pendingID = coordinator.consumePendingRecipeID() {
            selectedRecipeID = pendingID
        }
    }
}

private struct FilterChip: View {
    let title: String
    let systemImage: String?
    let isSelected: Bool
    let activeTint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                isSelected ? activeTint : VaultTheme.cardBackground,
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? activeTint : VaultTheme.subtleBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
