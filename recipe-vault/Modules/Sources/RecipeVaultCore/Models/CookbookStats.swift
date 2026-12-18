import Foundation

/// Aggregated metrics displayed on the Dashboard overview screen.
public struct CookbookStats: Equatable, Sendable {
    public let totalRecipes: Int
    public let totalCuisines: Int
    public let favouriteRecipesCount: Int
    public let recentRecipes: [Recipe]

    public init(
        totalRecipes: Int,
        totalCuisines: Int,
        favouriteRecipesCount: Int,
        recentRecipes: [Recipe]
    ) {
        self.totalRecipes = totalRecipes
        self.totalCuisines = totalCuisines
        self.favouriteRecipesCount = favouriteRecipesCount
        self.recentRecipes = recentRecipes
    }

    /// Computes live cookbook summary statistics from a collection of recipes.
    /// - Parameters:
    ///   - recipes: All recipes currently stored in the vault.
    ///   - recentLimit: Maximum number of recently added recipes to return.
    public static func compute(from recipes: [Recipe], recentLimit: Int = 5) -> CookbookStats {
        let distinctCuisines = Set(
            recipes
                .map { $0.cuisine.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
        )

        let favouriteCount = recipes.filter(\.isFavourite).count
        let sortedRecent = recipes.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt > rhs.createdAt
            }
            return lhs.updatedAt > rhs.updatedAt
        }

        return CookbookStats(
            totalRecipes: recipes.count,
            totalCuisines: distinctCuisines.count,
            favouriteRecipesCount: favouriteCount,
            recentRecipes: Array(sortedRecent.prefix(max(0, recentLimit)))
        )
    }
}
