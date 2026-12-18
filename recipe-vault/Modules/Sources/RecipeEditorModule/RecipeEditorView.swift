import RecipeVaultCore
import SwiftUI

/// Form screen supporting both creating a new recipe and editing an existing recipe.
public struct RecipeEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var viewModel: RecipeEditorViewModel

    public init(viewModel: RecipeEditorViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            Form {
                basicDetailsSection
                ingredientsSection
                stepsSection
                notesSection
            }
            .vaultInsetGroupedListStyle()
            .navigationTitle(viewModel.screenTitle)
            .vaultNavigationTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.save() {
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var basicDetailsSection: some View {
        Section("Recipe Details") {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Recipe Name (e.g., Garlic Butter Salmon)", text: $viewModel.name)
                if let error = viewModel.validationErrors.nameError {
                    validationLabel(error)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                TextField("Cuisine (e.g., Italian, Indian)", text: $viewModel.cuisine)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(RecipeEditorViewModel.suggestedCuisines, id: \.self) { suggestion in
                            Button(suggestion) {
                                viewModel.cuisine = suggestion
                            }
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                viewModel.cuisine.caseInsensitiveCompare(suggestion) == .orderedSame
                                    ? VaultTheme.accent
                                    : VaultTheme.accentSoft,
                                in: Capsule()
                            )
                            .foregroundStyle(
                                viewModel.cuisine.caseInsensitiveCompare(suggestion) == .orderedSame
                                    ? .white
                                    : VaultTheme.accent
                            )
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let error = viewModel.validationErrors.cuisineError {
                    validationLabel(error)
                }
            }

            Picker("Meal Type", selection: $viewModel.mealType) {
                ForEach(MealType.allCases) { type in
                    Label(type.rawValue, systemImage: type.systemImage)
                        .tag(type)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Prep Time (min)")
                    Spacer()
                    Button {
                        viewModel.adjustPreparationTime(by: -5)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(VaultTheme.accent)
                    }
                    .buttonStyle(.plain)

                    TextField("20", text: $viewModel.preparationTimeText)
                        .vaultNumberKeyboard()
                        .multilineTextAlignment(.center)
                        .frame(width: 56)

                    Button {
                        viewModel.adjustPreparationTime(by: 5)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(VaultTheme.accent)
                    }
                    .buttonStyle(.plain)
                }

                if let error = viewModel.validationErrors.prepTimeError {
                    validationLabel(error)
                }
            }

            Toggle(isOn: $viewModel.isFavourite) {
                Label("Mark as Favourite", systemImage: viewModel.isFavourite ? "heart.fill" : "heart")
                    .foregroundStyle(viewModel.isFavourite ? VaultTheme.favouriteRed : .primary)
            }
        }
    }

    private var ingredientsSection: some View {
        Section {
            ForEach($viewModel.ingredients) { $ingredient in
                HStack(spacing: 10) {
                    TextField("Qty (e.g. 2 tbsp)", text: $ingredient.quantity)
                        .frame(width: 110)

                    Divider()

                    TextField("Ingredient name", text: $ingredient.name)

                    Button {
                        viewModel.removeIngredient(id: ingredient.id)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(VaultTheme.favouriteRed)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove ingredient")
                }
            }

            Button {
                viewModel.addIngredientRow()
            } label: {
                Label("Add Ingredient", systemImage: "plus.circle.fill")
                    .foregroundStyle(VaultTheme.accent)
            }

            if let error = viewModel.validationErrors.ingredientsError {
                validationLabel(error)
            }
        } header: {
            Text("Ingredients")
        }
    }

    private var stepsSection: some View {
        Section {
            ForEach(Array(viewModel.cookingSteps.enumerated()), id: \.element.id) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1).")
                        .font(.subheadline.bold())
                        .foregroundStyle(VaultTheme.accent)
                        .padding(.top, 6)

                    TextField(
                        "Describe step \(index + 1)",
                        text: stepBinding(for: step.id),
                        axis: .vertical
                    )
                    .lineLimit(2...5)

                    Button {
                        viewModel.removeStep(id: step.id)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(VaultTheme.favouriteRed)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                    .accessibilityLabel("Remove step \(index + 1)")
                }
            }

            Button {
                viewModel.addStepRow()
            } label: {
                Label("Add Cooking Step", systemImage: "plus.circle.fill")
                    .foregroundStyle(VaultTheme.accent)
            }

            if let error = viewModel.validationErrors.stepsError {
                validationLabel(error)
            }
        } header: {
            Text("Cooking Steps")
        }
    }

    private var notesSection: some View {
        Section("Personal Notes (Optional)") {
            TextField(
                "Tips, substitutions, or serving ideas...",
                text: $viewModel.notes,
                axis: .vertical
            )
            .lineLimit(3...6)
        }
    }

    private func stepBinding(for id: UUID) -> Binding<String> {
        Binding(
            get: {
                viewModel.cookingSteps.first(where: { $0.id == id })?.text ?? ""
            },
            set: { newValue in
                guard let index = viewModel.cookingSteps.firstIndex(where: { $0.id == id }) else {
                    return
                }
                viewModel.cookingSteps[index].text = newValue
            }
        )
    }

    private func validationLabel(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(VaultTheme.favouriteRed)
    }
}
