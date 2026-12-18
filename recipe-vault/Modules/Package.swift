// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

/// Modular Swift Package defining the core domain layer and each feature screen module
/// for the Recipe Vault iOS application.
let package = Package(
    name: "RecipeVaultModules",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "RecipeVaultCore", targets: ["RecipeVaultCore"]),
        .library(name: "AuthenticationModule", targets: ["AuthenticationModule"]),
        .library(name: "DashboardModule", targets: ["DashboardModule"]),
        .library(name: "RecipeListModule", targets: ["RecipeListModule"]),
        .library(name: "RecipeDetailModule", targets: ["RecipeDetailModule"]),
        .library(name: "RecipeEditorModule", targets: ["RecipeEditorModule"])
    ],
    targets: [
        // MARK: - Core Domain, Persistence, Security & Design System
        .target(
            name: "RecipeVaultCore",
            path: "Sources/RecipeVaultCore"
        ),

        // MARK: - Feature Screen Modules
        .target(
            name: "AuthenticationModule",
            dependencies: ["RecipeVaultCore"],
            path: "Sources/AuthenticationModule"
        ),
        .target(
            name: "DashboardModule",
            dependencies: ["RecipeVaultCore"],
            path: "Sources/DashboardModule"
        ),
        .target(
            name: "RecipeListModule",
            dependencies: ["RecipeVaultCore"],
            path: "Sources/RecipeListModule"
        ),
        .target(
            name: "RecipeDetailModule",
            dependencies: ["RecipeVaultCore"],
            path: "Sources/RecipeDetailModule"
        ),
        .target(
            name: "RecipeEditorModule",
            dependencies: ["RecipeVaultCore"],
            path: "Sources/RecipeEditorModule"
        ),

        // MARK: - Unit & Integration Tests
        .testTarget(
            name: "RecipeVaultTests",
            dependencies: [
                "RecipeVaultCore",
                "AuthenticationModule",
                "DashboardModule",
                "RecipeListModule",
                "RecipeDetailModule",
                "RecipeEditorModule"
            ],
            path: "Tests/RecipeVaultTests"
        )
    ]
)
