# Recipe Vault

A modular iOS SwiftUI application for organizing, securing, and managing a personal cookbook.

## Architecture & Project Structure

Each UI screen and its presentation/business logic is isolated into its own Swift Package module under `Modules/`, while `RecipeVaultApp/` serves as a thin composition root wired via `RecipeVault.xcodeproj`.

```text
recipe-vault/
├── README.md                        # Project overview, setup, and usage guide
├── docs/
│   └── RecipeVault_SRS.docx         # System Requirements Specification (SRS)
├── RecipeVault.xcodeproj            # iOS App Xcode project (bundle id: com.recipevault.app)
├── RecipeVaultApp/                  # App entry point, assets, Info.plist (NSFaceIDUsageDescription)
│   ├── Info.plist
│   ├── Assets.xcassets/
│   └── Sources/
│       ├── RecipeVaultApp.swift     # @main composition root
│       └── AppRootView.swift        # Auth lock <-> TabView navigation coordinator
└── Modules/                         # Local Swift Package (Swift 6.0, iOS 17.0+)
    ├── Package.swift
    ├── Sources/
    │   ├── RecipeVaultCore/         # Models, JSON persistence, CookbookStore, security, theme
    │   ├── AuthenticationModule/    # Face ID + local manual login fallback with validations
    │   ├── DashboardModule/         # Overview metrics, meal-type shortcuts, recently added
    │   ├── RecipeListModule/        # Scrollable cards, search (name/ingredient), filters, favourites
    │   ├── RecipeDetailModule/      # Full recipe layout, edit trigger, delete confirmation
    │   └── RecipeEditorModule/      # Add & Edit recipe form with dynamic ingredients/steps
    └── Tests/
        └── RecipeVaultTests/        # Unit & integration tests (11 tests across 4 suites)
```

## Features

1. **Biometric Authentication (Face ID)** — Prompts Face ID automatically on launch (`LocalAuthentication`). When unavailable, cancelled, or locked out, falls back seamlessly to local manual login with input validations (`chef` / `1234` default credentials, plus ability to update the local passcode).
2. **Dashboard** — Displays live total recipes, distinct cuisines, favourite recipes count, meal-type shortcuts, and recently added dishes with direct navigation into the cookbook.
3. **Recipe List** — Scrollable recipe cards showing name, cuisine, preparation time, meal type, and single-tap favourite indicator.
4. **Add Recipe** — Create recipes with name, cuisine, meal type, preparation time, dynamic ingredient list, ordered cooking steps, and personal notes; immediately reflected in the list and dashboard.
5. **Recipe Details** — Clean layout with interactive ingredient checklist, numbered step-by-step method, metadata badges, and personal notes.
6. **Edit Recipe** — Modify any existing recipe detail, ingredient quantity, cooking step, or preparation time.
7. **Delete Recipe** — Confirmation dialog before deletion, with an explicit warning when deleting a recipe marked as a Favourite.
8. **Search & Filter** — Live search by recipe name or ingredient, combined with meal-type filters (`Breakfast`, `Lunch`, `Dinner`, `Snacks`, `Desserts`).
9. **Favourite Recipes** — One-tap favourite toggle on cards and details, plus a dedicated Favourites filter and tab.

## Requirements

- **OS / Platform:** iOS 17.0+ (iPhone & iPad, Portrait & Landscape)
- **Language / Toolchain:** Swift 6.0 / SwiftUI, Xcode
- **Dependencies:** Apple system frameworks only (`SwiftUI`, `Observation`, `LocalAuthentication`, `Foundation`, `CryptoKit`, `Testing`)

## Getting Started

1. Open `RecipeVault.xcodeproj` in Xcode.
2. Select the `RecipeVaultApp` scheme and an iPhone Simulator (or physical device).
3. Build and run (`Cmd + R`).
4. When Face ID is unavailable or not enrolled (such as on a fresh Simulator), use the default local manual credentials:
   - **Username:** `chef`
   - **Passcode:** `1234`
   - You can also switch to **Update Passcode** on the lock screen to set your own local credentials.

## Building & Testing

- **Build in Xcode (iOS Simulator):**
  ```bash
  xcodebuild build -project RecipeVault.xcodeproj -scheme RecipeVaultApp -destination 'generic/platform=iOS Simulator'
  ```
- **Run Unit & Integration Tests:**
  ```bash
  swift test --package-path Modules
  ```

## Documentation

- Full System Requirements Specification: [docs/RecipeVault_SRS.docx](docs/RecipeVault_SRS.docx)
