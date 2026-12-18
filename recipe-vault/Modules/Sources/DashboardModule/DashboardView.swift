import RecipeVaultCore
import SwiftUI

/// Home overview displaying cookbook metrics, meal-type quick filters, and recently added recipes.
public struct DashboardView<DetailDestination: View, AddRecipeDestination: View>: View {
    @Bindable private var viewModel: DashboardViewModel
    @State private var selectedRecipeID: UUID?
    @State private var isPresentingAddRecipe: Bool = false

    private let onLockVault: () -> Void
    private let detailDestination: (UUID) -> DetailDestination
    private let addRecipeDestination: () -> AddRecipeDestination

    public init(
        viewModel: DashboardViewModel,
        onLockVault: @escaping () -> Void,
        @ViewBuilder detailDestination: @escaping (UUID) -> DetailDestination,
        @ViewBuilder addRecipeDestination: @escaping () -> AddRecipeDestination
    ) {
        self.viewModel = viewModel
        self.onLockVault = onLockVault
        self.detailDestination = detailDestination
        self.addRecipeDestination = addRecipeDestination
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    heroWelcomeCard
                    metricsGrid
                    mealCategoriesSection
                    recentRecipesSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .background(VaultTheme.groupedBackground)
            .navigationTitle("Recipe Vault")
            .vaultNavigationTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        onLockVault()
                    } label: {
                        Label("Lock", systemImage: "lock.fill")
                    }
                    .accessibilityLabel("Lock Recipe Vault")
                }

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
        }
    }

    private var heroWelcomeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your Personal Cookbook")
                        .font(.title3.bold())
                    Text("Organize, search, and cook your favourite dishes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(VaultTheme.accent)
            }

            HStack(spacing: 12) {
                Button {
                    viewModel.openAllRecipes()
                } label: {
                    Label("Browse Cookbook", systemImage: "list.bullet.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(VaultTheme.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(.white)
                }

                Button {
                    isPresentingAddRecipe = true
                } label: {
                    Label("New Recipe", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(VaultTheme.accentSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .foregroundStyle(VaultTheme.accent)
                }
            }
        }
        .padding(16)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }

    private var metricsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Overview")
                .font(.headline)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                Button {
                    viewModel.openAllRecipes()
                } label: {
                    MetricTile(
                        title: "Recipes",
                        value: "\(viewModel.stats.totalRecipes)",
                        systemImage: "fork.knife",
                        tint: VaultTheme.accent
                    )
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.openAllRecipes()
                } label: {
                    MetricTile(
                        title: "Cuisines",
                        value: "\(viewModel.stats.totalCuisines)",
                        systemImage: "globe.americas.fill",
                        tint: VaultTheme.emerald
                    )
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.openFavourites()
                } label: {
                    MetricTile(
                        title: "Favourites",
                        value: "\(viewModel.stats.favouriteRecipesCount)",
                        systemImage: "heart.fill",
                        tint: VaultTheme.favouriteRed
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var mealCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Explore by Meal Type")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(MealType.allCases) { mealType in
                        Button {
                            viewModel.openMealType(mealType)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: mealType.systemImage)
                                    .foregroundStyle(VaultTheme.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mealType.rawValue)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(viewModel.recipeCount(for: mealType)) saved")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(VaultTheme.subtleBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var recentRecipesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recently Added")
                    .font(.headline)
                Spacer()
                if !viewModel.stats.recentRecipes.isEmpty {
                    Button("See All") {
                        viewModel.openAllRecipes()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VaultTheme.accent)
                }
            }

            if viewModel.stats.recentRecipes.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No recipes added yet")
                        .font(.subheadline.weight(.medium))
                    Text("Tap + to save your first recipe.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
            } else {
                VStack(spacing: 10) {
                    ForEach(viewModel.stats.recentRecipes) { recipe in
                        Button {
                            selectedRecipeID = recipe.id
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(recipe.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    HStack(spacing: 8) {
                                        InfoPill(text: recipe.cuisine, systemImage: "globe", tint: VaultTheme.emerald)
                                        InfoPill(text: recipe.formattedPrepTime, systemImage: "clock", tint: .secondary)
                                    }
                                }

                                Spacer()

                                FavouriteToggleButton(isFavourite: recipe.isFavourite) {
                                    viewModel.toggleFavourite(id: recipe.id)
                                }
                            }
                            .padding(14)
                            .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                                    .stroke(VaultTheme.subtleBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(tint)

            Text(value)
                .font(.title2.bold())
                .foregroundStyle(.primary)

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }
}
