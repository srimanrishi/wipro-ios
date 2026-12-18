import Foundation

/// Categories for organizing recipes by meal occasion.
public enum MealType: String, CaseIterable, Codable, Identifiable, Sendable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case snacks = "Snacks"
    case desserts = "Desserts"

    public var id: String { rawValue }

    /// SF Symbol icon representing each meal category.
    public var systemImage: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snacks: return "leaf.fill"
        case .desserts: return "birthday.cake.fill"
        }
    }
}

/// Represents a single ingredient entry with its measurement quantity.
public struct Ingredient: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var quantity: String

    /// Creates a new ingredient item.
    /// - Parameters:
    ///   - id: Unique identifier for list diffing and editing.
    ///   - name: Ingredient name (e.g., "Garlic").
    ///   - quantity: Amount and unit (e.g., "3 cloves").
    public init(id: UUID = UUID(), name: String, quantity: String) {
        self.id = id
        self.name = name
        self.quantity = quantity
    }

    /// Formatted display line combining quantity and ingredient name.
    public var formattedLine: String {
        let trimmedQuantity = quantity.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedQuantity.isEmpty {
            return trimmedName
        }
        return "\(trimmedQuantity) \(trimmedName)"
    }
}

/// Core domain model representing a saved recipe in the personal cookbook.
public struct Recipe: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var cuisine: String
    public var mealType: MealType
    public var preparationTimeMinutes: Int
    public var ingredients: [Ingredient]
    public var steps: [String]
    public var notes: String
    public var isFavourite: Bool
    public let createdAt: Date
    public var updatedAt: Date

    /// Creates a new `Recipe` value.
    public init(
        id: UUID = UUID(),
        name: String,
        cuisine: String,
        mealType: MealType,
        preparationTimeMinutes: Int,
        ingredients: [Ingredient],
        steps: [String],
        notes: String = "",
        isFavourite: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.cuisine = cuisine
        self.mealType = mealType
        self.preparationTimeMinutes = preparationTimeMinutes
        self.ingredients = ingredients
        self.steps = steps
        self.notes = notes
        self.isFavourite = isFavourite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Human-readable preparation duration (e.g., "25 min" or "1 hr 15 min").
    public var formattedPrepTime: String {
        let minutes = max(0, preparationTimeMinutes)
        if minutes < 60 {
            return "\(minutes) min"
        }
        let hours = minutes / 60
        let remaining = minutes % 60
        if remaining == 0 {
            return "\(hours) hr"
        }
        return "\(hours) hr \(remaining) min"
    }

    /// Evaluates whether the recipe matches a search query by recipe name or ingredient name.
    /// - Parameter query: User-entered search string.
    public func matches(searchQuery query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }

        if name.localizedCaseInsensitiveContains(trimmed) {
            return true
        }

        return ingredients.contains { ingredient in
            ingredient.name.localizedCaseInsensitiveContains(trimmed)
        }
    }
}
