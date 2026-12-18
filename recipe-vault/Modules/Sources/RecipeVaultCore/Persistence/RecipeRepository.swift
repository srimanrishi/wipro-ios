import Foundation

/// Abstraction over recipe storage for decoupling persistence from UI/business logic and enabling deterministic testing.
public protocol RecipeRepositoryProtocol: Sendable {
    /// Loads all persisted recipes from storage.
    func loadRecipes() throws -> [Recipe]

    /// Persists the complete array of recipes atomically to storage.
    func saveRecipes(_ recipes: [Recipe]) throws
}

/// File-backed JSON repository storing recipes safely inside the application support directory.
public final class JSONRecipeRepository: RecipeRepositoryProtocol, @unchecked Sendable {
    private let fileURL: URL
    private let seedOnFirstLaunch: Bool
    private let fileManager: FileManager
    private let lock = NSLock()

    /// Creates a JSON repository at the given file URL.
    /// - Parameters:
    ///   - fileURL: Destination JSON file URL. Defaults to Application Support `RecipeVault/recipes.json`.
    ///   - seedOnFirstLaunch: When `true`, populates starter recipes if the storage file does not yet exist.
    ///   - fileManager: File manager instance used for directory and file operations.
    public init(
        fileURL: URL? = nil,
        seedOnFirstLaunch: Bool = true,
        fileManager: FileManager = .default
    ) {
        self.fileManager = fileManager
        self.seedOnFirstLaunch = seedOnFirstLaunch

        if let fileURL {
            self.fileURL = fileURL
        } else {
            let baseDirectory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? fileManager.temporaryDirectory
            self.fileURL = baseDirectory
                .appendingPathComponent("RecipeVault", isDirectory: true)
                .appendingPathComponent("recipes.json", isDirectory: false)
        }
    }

    public func loadRecipes() throws -> [Recipe] {
        lock.lock()
        defer { lock.unlock() }

        if !fileManager.fileExists(atPath: fileURL.path) {
            guard seedOnFirstLaunch else {
                return []
            }
            let seeded = DefaultRecipeSeed.recipes()
            try persistLocked(seeded)
            return seeded
        }

        let data = try Data(contentsOf: fileURL)
        if data.isEmpty {
            return []
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([Recipe].self, from: data)
    }

    public func saveRecipes(_ recipes: [Recipe]) throws {
        lock.lock()
        defer { lock.unlock() }
        try persistLocked(recipes)
    }

    private func persistLocked(_ recipes: [Recipe]) throws {
        let directory = fileURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(recipes)
        try data.write(to: fileURL, options: [.atomic])
    }
}

/// Provides curated starter recipes covering every meal type on initial launch.
public enum DefaultRecipeSeed {
    public static func recipes(referenceDate: Date = Date()) -> [Recipe] {
        [
            Recipe(
                name: "Creamy Garlic Mushroom Pasta",
                cuisine: "Italian",
                mealType: .dinner,
                preparationTimeMinutes: 25,
                ingredients: [
                    Ingredient(name: "Fettuccine pasta", quantity: "250 g"),
                    Ingredient(name: "Cremini mushrooms", quantity: "200 g"),
                    Ingredient(name: "Garlic", quantity: "4 cloves"),
                    Ingredient(name: "Heavy cream", quantity: "180 ml"),
                    Ingredient(name: "Parmesan cheese", quantity: "50 g"),
                    Ingredient(name: "Olive oil", quantity: "2 tbsp")
                ],
                steps: [
                    "Boil salted water and cook fettuccine until al dente.",
                    "Saute sliced mushrooms in olive oil over medium-high heat until browned.",
                    "Add minced garlic and cook for 45 seconds until fragrant.",
                    "Pour in heavy cream and simmer gently for 3 minutes, then stir in grated Parmesan.",
                    "Toss pasta with the sauce and a splash of pasta water before serving."
                ],
                notes: "Finish with freshly cracked black pepper and chopped parsley.",
                isFavourite: true,
                createdAt: referenceDate.addingTimeInterval(-3600 * 24 * 5),
                updatedAt: referenceDate.addingTimeInterval(-3600 * 24 * 5)
            ),
            Recipe(
                name: "Masala Oats & Poached Egg Bowl",
                cuisine: "Indian",
                mealType: .breakfast,
                preparationTimeMinutes: 15,
                ingredients: [
                    Ingredient(name: "Rolled oats", quantity: "1 cup"),
                    Ingredient(name: "Eggs", quantity: "2"),
                    Ingredient(name: "Onion", quantity: "1 small"),
                    Ingredient(name: "Turmeric", quantity: "1/2 tsp"),
                    Ingredient(name: "Garam masala", quantity: "1/2 tsp"),
                    Ingredient(name: "Cilantro", quantity: "2 tbsp")
                ],
                steps: [
                    "Saute finely diced onion with turmeric and garam masala in a teaspoon of oil.",
                    "Add rolled oats and two cups of water, simmering for 5 minutes until creamy.",
                    "Poach eggs in gently simmering water for 3 minutes.",
                    "Top the spiced oats with poached eggs and fresh cilantro."
                ],
                notes: "Great high-protein weekday breakfast.",
                isFavourite: false,
                createdAt: referenceDate.addingTimeInterval(-3600 * 24 * 4),
                updatedAt: referenceDate.addingTimeInterval(-3600 * 24 * 4)
            ),
            Recipe(
                name: "Mediterranean Chickpea Salad",
                cuisine: "Mediterranean",
                mealType: .lunch,
                preparationTimeMinutes: 12,
                ingredients: [
                    Ingredient(name: "Chickpeas", quantity: "1 can (400 g)"),
                    Ingredient(name: "Cucumber", quantity: "1 medium"),
                    Ingredient(name: "Cherry tomatoes", quantity: "150 g"),
                    Ingredient(name: "Feta cheese", quantity: "80 g"),
                    Ingredient(name: "Lemon juice", quantity: "2 tbsp"),
                    Ingredient(name: "Extra virgin olive oil", quantity: "2 tbsp")
                ],
                steps: [
                    "Rinse and drain chickpeas thoroughly.",
                    "Dice cucumber and halve cherry tomatoes in a large mixing bowl.",
                    "Whisk lemon juice, olive oil, dried oregano, and sea salt.",
                    "Toss vegetables and chickpeas with dressing, then crumble feta on top."
                ],
                notes: "Tastes even better after chilling for 20 minutes.",
                isFavourite: true,
                createdAt: referenceDate.addingTimeInterval(-3600 * 24 * 3),
                updatedAt: referenceDate.addingTimeInterval(-3600 * 24 * 3)
            ),
            Recipe(
                name: "Crispy Edamame Sesame Crunch",
                cuisine: "Japanese",
                mealType: .snacks,
                preparationTimeMinutes: 10,
                ingredients: [
                    Ingredient(name: "Shelled edamame", quantity: "200 g"),
                    Ingredient(name: "Sesame oil", quantity: "1 tbsp"),
                    Ingredient(name: "Soy sauce", quantity: "1 tbsp"),
                    Ingredient(name: "Toasted sesame seeds", quantity: "1 tbsp")
                ],
                steps: [
                    "Blanch edamame for 3 minutes and pat completely dry.",
                    "Pan-sear in sesame oil over medium-high heat until lightly blistered.",
                    "Remove from heat, drizzle soy sauce, and toss with toasted sesame seeds."
                ],
                notes: "Add chili flakes if you want extra heat.",
                isFavourite: false,
                createdAt: referenceDate.addingTimeInterval(-3600 * 24 * 2),
                updatedAt: referenceDate.addingTimeInterval(-3600 * 24 * 2)
            ),
            Recipe(
                name: "Warm Cinnamon Churro Bites",
                cuisine: "Mexican",
                mealType: .desserts,
                preparationTimeMinutes: 30,
                ingredients: [
                    Ingredient(name: "All-purpose flour", quantity: "1 cup"),
                    Ingredient(name: "Butter", quantity: "3 tbsp"),
                    Ingredient(name: "Sugar", quantity: "1/3 cup"),
                    Ingredient(name: "Ground cinnamon", quantity: "1.5 tsp"),
                    Ingredient(name: "Eggs", quantity: "2")
                ],
                steps: [
                    "Simmer water and butter, then stir in flour until a smooth dough forms.",
                    "Beat in eggs one at a time until glossy.",
                    "Bake or air-fry piped bites at 200C for 16 minutes until golden.",
                    "Toss warm bites in cinnamon sugar and serve with dark chocolate dip."
                ],
                notes: "Best served warm straight from the oven.",
                isFavourite: false,
                createdAt: referenceDate.addingTimeInterval(-3600 * 12),
                updatedAt: referenceDate.addingTimeInterval(-3600 * 12)
            )
        ]
    }
}
