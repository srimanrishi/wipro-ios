import SwiftUI

/// Centralized visual tokens and reusable components shared across all Recipe Vault feature modules.
public enum VaultTheme {
    public static let accent = Color(red: 0.85, green: 0.36, blue: 0.19)
    public static let accentSoft = Color(red: 0.85, green: 0.36, blue: 0.19).opacity(0.14)
    public static let gold = Color(red: 0.87, green: 0.62, blue: 0.16)
    public static let emerald = Color(red: 0.16, green: 0.56, blue: 0.42)
    public static let favouriteRed = Color(red: 0.86, green: 0.22, blue: 0.29)

    public static var cardBackground: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    public static var groupedBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemGroupedBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    public static var subtleBorder: Color {
        Color.primary.opacity(0.08)
    }

    public static let cardCornerRadius: CGFloat = 16
}

/// Compact pill displaying the meal category with its icon.
public struct MealTypeBadge: View {
    public let mealType: MealType

    public init(mealType: MealType) {
        self.mealType = mealType
    }

    public var body: some View {
        Label(mealType.rawValue, systemImage: mealType.systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(VaultTheme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(VaultTheme.accentSoft, in: Capsule())
    }
}

/// Compact pill displaying a recipe's cuisine or preparation time.
public struct InfoPill: View {
    public let text: String
    public let systemImage: String?
    public let tint: Color

    public init(text: String, systemImage: String? = nil, tint: Color = .secondary) {
        self.text = text
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: Capsule())
    }
}

/// Single-tap heart button used across recipe cards and the detail header.
public struct FavouriteToggleButton: View {
    public let isFavourite: Bool
    public let action: () -> Void

    public init(isFavourite: Bool, action: @escaping () -> Void) {
        self.isFavourite = isFavourite
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: isFavourite ? "heart.fill" : "heart")
                .font(.title3.weight(.semibold))
                .foregroundStyle(isFavourite ? VaultTheme.favouriteRed : .secondary)
                .frame(width: 36, height: 36)
                .background(
                    (isFavourite ? VaultTheme.favouriteRed : Color.secondary).opacity(0.12),
                    in: Circle()
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavourite ? "Remove from favourites" : "Mark as favourite")
    }
}
