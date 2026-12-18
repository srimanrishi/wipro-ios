import RecipeVaultCore
import SwiftUI

/// Detailed view showing ingredients, numbered cooking steps, metadata, personal notes, and edit/delete actions.
public struct RecipeDetailView<EditDestination: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var viewModel: RecipeDetailViewModel
    @State private var isPresentingEditor: Bool = false

    private let editDestination: (Recipe) -> EditDestination

    public init(
        viewModel: RecipeDetailViewModel,
        @ViewBuilder editDestination: @escaping (Recipe) -> EditDestination
    ) {
        self.viewModel = viewModel
        self.editDestination = editDestination
    }

    public var body: some View {
        Group {
            if let recipe = viewModel.recipe {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        headerCard(recipe)
                        ingredientsSection(recipe)
                        stepsSection(recipe)
                        notesSection(recipe)
                        deleteSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                }
                .background(VaultTheme.groupedBackground)
                .navigationTitle(recipe.name)
                .vaultNavigationTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Edit") {
                            isPresentingEditor = true
                        }
                    }
                }
                .sheet(isPresented: $isPresentingEditor) {
                    editDestination(recipe)
                }
                .alert(
                    viewModel.deleteConfirmationTitle,
                    isPresented: $viewModel.isShowingDeleteConfirmation
                ) {
                    Button("Cancel", role: .cancel) {}
                    Button("Delete", role: .destructive) {
                        viewModel.confirmDelete()
                        dismiss()
                    }
                } message: {
                    Text(viewModel.deleteConfirmationMessage)
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("Recipe Unavailable")
                        .font(.headline)
                    Text("This recipe may have been deleted.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(VaultTheme.groupedBackground)
            }
        }
    }

    private func headerCard(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(recipe.name)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)

                    Text("\(recipe.ingredients.count) ingredients • \(recipe.steps.count) steps")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                FavouriteToggleButton(isFavourite: recipe.isFavourite) {
                    viewModel.toggleFavourite()
                }
            }

            HStack(spacing: 8) {
                InfoPill(text: recipe.cuisine, systemImage: "globe", tint: VaultTheme.emerald)
                InfoPill(text: recipe.formattedPrepTime, systemImage: "clock", tint: .secondary)
                MealTypeBadge(mealType: recipe.mealType)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }

    private func ingredientsSection(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ingredients")
                .font(.headline)

            VStack(spacing: 10) {
                ForEach(recipe.ingredients) { ingredient in
                    let isChecked = viewModel.checkedIngredientIDs.contains(ingredient.id)
                    Button {
                        viewModel.toggleIngredientChecked(ingredient.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isChecked ? VaultTheme.emerald : .secondary)

                            Text(ingredient.name)
                                .font(.body)
                                .strikethrough(isChecked)
                                .foregroundStyle(isChecked ? .secondary : .primary)

                            Spacer()

                            if !ingredient.quantity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(ingredient.quantity)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)

                    if ingredient.id != recipe.ingredients.last?.id {
                        Divider()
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
    }

    private func stepsSection(_ recipe: Recipe) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Step-by-Step Method")
                .font(.headline)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(VaultTheme.accent, in: Circle())

                        Text(step)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                    .stroke(VaultTheme.subtleBorder, lineWidth: 1)
            )
        }
    }

    @ViewBuilder
    private func notesSection(_ recipe: Recipe) -> some View {
        let trimmedNotes = recipe.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: 10) {
            Text("Personal Notes")
                .font(.headline)

            Text(trimmedNotes.isEmpty ? "No personal notes added yet." : trimmedNotes)
                .font(.body)
                .foregroundStyle(trimmedNotes.isEmpty ? .secondary : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                        .stroke(VaultTheme.subtleBorder, lineWidth: 1)
                )
        }
    }

    private var deleteSection: some View {
        Button(role: .destructive) {
            viewModel.requestDeleteConfirmation()
        } label: {
            Label("Delete Recipe", systemImage: "trash")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(VaultTheme.favouriteRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(VaultTheme.favouriteRed)
        }
        .padding(.top, 4)
    }
}
