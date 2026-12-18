import RecipeVaultCore
import SwiftUI

/// Entry lock screen enforcing Face ID verification or validated local manual login before opening the cookbook.
public struct AuthenticationView: View {
    @Bindable private var viewModel: AuthenticationViewModel

    public init(viewModel: AuthenticationViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ZStack {
            VaultTheme.groupedBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    headerSection

                    if viewModel.biometricsAvailable {
                        biometricCard
                    }

                    if viewModel.showManualLogin || !viewModel.biometricsAvailable {
                        manualLoginCard
                    } else {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModel.showManualLogin = true
                            }
                        } label: {
                            Label("Use Manual Login Instead", systemImage: "keyboard")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(VaultTheme.accent)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 36)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
        }
        .task {
            await viewModel.performInitialAuthenticationIfNeeded()
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(VaultTheme.accentSoft)
                    .frame(width: 84, height: 84)

                Image(systemName: "fork.knife.circle.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(VaultTheme.accent)
            }

            Text("Recipe Vault")
                .font(.largeTitle.bold())

            Text("Your private personal cookbook")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var biometricCard: some View {
        VStack(spacing: 14) {
            Image(systemName: viewModel.biometricKind.systemImage)
                .font(.system(size: 38))
                .foregroundStyle(VaultTheme.accent)

            Text("Protected with \(viewModel.biometricKind.displayName)")
                .font(.headline)

            if let message = viewModel.biometricStatusMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("Verify your identity to unlock your saved recipes.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task {
                    await viewModel.authenticateWithBiometrics()
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isAuthenticatingBiometrics {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: viewModel.biometricKind.systemImage)
                    }
                    Text(viewModel.isAuthenticatingBiometrics ? "Authenticating..." : "Unlock with \(viewModel.biometricKind.displayName)")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(VaultTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(.white)
            }
            .disabled(viewModel.isAuthenticatingBiometrics)
        }
        .padding(20)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }

    private var manualLoginCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !viewModel.biometricsAvailable, let reason = viewModel.biometricStatusMessage {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(VaultTheme.gold)
                    Text(reason)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(VaultTheme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Picker("Authentication Mode", selection: Binding(
                get: { viewModel.isSetupMode },
                set: { viewModel.toggleMode(isSetup: $0) }
            )) {
                Text("Manual Sign In").tag(false)
                Text("Update Passcode").tag(true)
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 6) {
                Text("Username")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("Enter username (min 3 chars)", text: $viewModel.username)
                    .vaultNoAutocapitalization()
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(VaultTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                if let error = viewModel.validationErrors.usernameError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(VaultTheme.favouriteRed)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Passcode")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                SecureField("Enter passcode (min 4 chars)", text: $viewModel.password)
                    .padding(12)
                    .background(VaultTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                if let error = viewModel.validationErrors.passwordError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(VaultTheme.favouriteRed)
                }
            }

            if viewModel.isSetupMode {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Confirm Passcode")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    SecureField("Re-enter passcode", text: $viewModel.confirmPassword)
                        .padding(12)
                        .background(VaultTheme.groupedBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    if let error = viewModel.validationErrors.confirmPasswordError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(VaultTheme.favouriteRed)
                    }
                }
            }

            if let authError = viewModel.authErrorMessage {
                Text(authError)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(VaultTheme.favouriteRed)
            }

            Button {
                viewModel.submitManualAuthentication()
            } label: {
                Text(viewModel.isSetupMode ? "Save Passcode & Unlock" : "Unlock Cookbook")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(VaultTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(.white)
            }

            if !viewModel.isSetupMode {
                Text(viewModel.defaultHintText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .background(VaultTheme.cardBackground, in: RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VaultTheme.cardCornerRadius, style: .continuous)
                .stroke(VaultTheme.subtleBorder, lineWidth: 1)
        )
    }
}
