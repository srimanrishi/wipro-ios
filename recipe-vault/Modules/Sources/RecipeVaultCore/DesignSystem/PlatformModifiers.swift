import SwiftUI

public enum VaultTitleDisplayMode: Sendable {
    case automatic
    case inline
    case large
}

public extension View {
    /// Applies navigation bar title display mode on iOS while keeping cross-platform builds warning-free.
    @ViewBuilder
    func vaultNavigationTitleDisplayMode(_ mode: VaultTitleDisplayMode) -> some View {
        #if os(iOS)
        switch mode {
        case .automatic:
            self.navigationBarTitleDisplayMode(.automatic)
        case .inline:
            self.navigationBarTitleDisplayMode(.inline)
        case .large:
            self.navigationBarTitleDisplayMode(.large)
        }
        #else
        self
        #endif
    }

    /// Disables automatic word capitalization for credential or search inputs on iOS.
    @ViewBuilder
    func vaultNoAutocapitalization() -> some View {
        #if os(iOS)
        self.textInputAutocapitalization(.never)
        #else
        self
        #endif
    }

    /// Applies numeric keyboard on iOS for minute inputs.
    @ViewBuilder
    func vaultNumberKeyboard() -> some View {
        #if os(iOS)
        self.keyboardType(.numberPad)
        #else
        self
        #endif
    }

    /// Applies a grouped list style on iOS and inset list style elsewhere.
    @ViewBuilder
    func vaultInsetGroupedListStyle() -> some View {
        #if os(iOS)
        self.listStyle(.insetGrouped)
        #else
        self.listStyle(.inset)
        #endif
    }
}
