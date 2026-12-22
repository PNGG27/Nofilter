import SwiftUI

/// Settings 1.0: external second opinion — one row per provider (OpenAI,
/// Claude, Gemini), each with its own key in the Keychain, its honest
/// capability line (verification vs. opinion), and its own key-page link.
/// Nothing else.
struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section("settings.language.header") {
                Picker("settings.language.header", selection: Binding(
                    get: { model.appLanguage },
                    set: { model.appLanguage = $0 }
                )) {
                    Text("settings.language.system").tag(AppLanguage.system)
                    Text(verbatim: "Español").tag(AppLanguage.es)
                    Text(verbatim: "English").tag(AppLanguage.en)
                }
                Text("settings.language.footer")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if model.appLanguage != model.appliedLanguage {
                    Text("settings.language.restart")
                        .font(.footnote.weight(.semibold))
                }
            }
            ForEach(AIProvider.allCases) { provider in
                ProviderKeySection(provider: provider, model: model)
            }
            Section {
                Text("settings.privacy.line")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(Text("settings.title"))
    }
}

private struct ProviderKeySection: View {
    let provider: AIProvider
    let model: AppModel

    @State private var keyInput = ""
    @State private var savedNotice = false
    @State private var keyError: String?
    @State private var showsRemoveConfirmation = false

    private var isConfigured: Bool {
        model.configuredProviders.contains(provider)
    }

    var body: some View {
        Section {
            HStack(spacing: 8) {
                Text(verbatim: provider.displayName)
                Spacer()
                if isConfigured {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .accessibilityLabel(Text("settings.key.saved"))
                } else {
                    Text("settings.provider.noKey")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Text(providerDetail)
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Image(systemName: "key.fill")
                    .foregroundStyle(.secondary)
                SecureField("settings.key.placeholder", text: $keyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Button("settings.key.save") {
                do {
                    try model.saveAPIKey(keyInput, for: provider)
                    keyInput = ""
                    savedNotice = true
                    keyError = nil
                } catch {
                    keyError = String(localized: "settings.key.error")
                }
            }
            .disabled(keyInput.trimmingCharacters(in: .whitespaces).isEmpty)

            if isConfigured {
                if savedNotice {
                    Text("settings.key.saved")
                        .font(.footnote)
                        .foregroundStyle(.green)
                }
                Button("settings.key.remove", role: .destructive) {
                    showsRemoveConfirmation = true
                }
            }
            if let keyError {
                Text(keyError)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            Link(destination: provider.keyPageURL) {
                Text("settings.key.howToGet")
            }
        }
        .alert("settings.key.remove.confirm.title", isPresented: $showsRemoveConfirmation) {
            Button("settings.key.remove.confirm.delete", role: .destructive) {
                model.removeAPIKey(for: provider)
                savedNotice = false
            }
            Button("common.cancel", role: .cancel) {}
        }
    }

    private var providerDetail: String {
        switch provider {
        case .openai: String(localized: "settings.provider.openai.detail")
        case .anthropic: String(localized: "settings.provider.claude.detail")
        case .google: String(localized: "settings.provider.google.detail")
        }
    }
}
