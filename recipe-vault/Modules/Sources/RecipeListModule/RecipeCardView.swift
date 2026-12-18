import RecipeVaultCore
import SwiftUI

/// Card component rendering a recipe's summary: name, cuisine, prep time, meal type, and favourite toggle.
public struct RecipeCardView: View {
    public let recipe: Recipe
    public let onToggleFavourite: () -> Void

    public init(recipe: Recipe, onToggleFavourite: @escaping () -> Void) {
        self.recipe = recipe
        self.onToggleFavourite = onToggleFavourite
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(recipe.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    Text("\(recipe.ingredients.count) ingredients • \(recipe.steps.count) steps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                FavouriteToggleButton(
                    isFavourite: recipe.isFavourite,
                    action: onToggleFavourite
                )
            }

            HStack(spacing: 8) {
                InfoPill(text: recipe.cuisine, systemImage: "globe", tint: VaultTheme.emerald)
                InfoPill(text: recipe.formattedPrepTime, systemImage: "clock", tint: .secondary)
                MealTypeBadge(mealType: recipe.mealType)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            VaultTheme.cardBackground,
            in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }
}
