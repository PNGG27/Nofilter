import SwiftUI

/// Settings 1.0: external second opinion — one row per provider,
/// each opening its own page with the key (Keychain), the model, an honest
/// capability line (verification vs. opinion) and the key-page link.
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
            Section("settings.section.header") {
                ForEach(AIProvider.allCases) { provider in
                    NavigationLink {
                        ProviderSettingsView(provider: provider, model: model)
                    } label: {
                        ProviderRow(
                            provider: provider,
                            isConfigured: model.configuredProviders.contains(provider)
                        )
                    }
                }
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

private struct ProviderRow: View {
    let provider: AIProvider
    let isConfigured: Bool

    var body: some View {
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
    }
}

private struct ProviderSettingsView: View {
    let provider: AIProvider
    let model: AppModel

    @State private var keyInput = ""
    @State private var modelInput: String
    @State private var addressInput: String
    @State private var savedNotice = false
    @State private var errorText: String?
    @State private var showsRemoveConfirmation = false

    init(provider: AIProvider, model: AppModel) {
        self.provider = provider
        self.model = model
        _modelInput = State(initialValue: ProviderPreferences.modelOverride(for: provider) ?? "")
        _addressInput = State(initialValue: provider == .custom
            ? ProviderPreferences.customBaseURL()?.absoluteString ?? "" : "")
    }

    private var isConfigured: Bool {
        model.configuredProviders.contains(provider)
    }

    var body: some View {
        Form {
            Section {
                Text(providerDetail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if provider == .custom {
                Section("settings.custom.address") {
                    TextField(text: $addressInput) {
                        Text(verbatim: "https://api.example.com/v1")
                    }
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                }
            }
            Section("settings.key.section") {
                HStack(spacing: 8) {
                    Image(systemName: "key.fill")
                        .foregroundStyle(.secondary)
                    SecureField("settings.key.placeholder", text: $keyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                if let keyPageURL = provider.keyPageURL {
                    Link(destination: keyPageURL) {
                        Text("settings.key.howToGet")
                    }
                }
            }
            Section {
                TextField(text: $modelInput) {
                    Text(verbatim: provider.defaultVisionModel ?? "model-name")
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            } header: {
                Text("settings.model.header")
            } footer: {
                if provider == .custom {
                    Text("settings.model.footer.custom")
                } else {
                    Text("settings.model.footer")
                }
            }
            Section {
                Button("settings.key.save", action: save)
                if savedNotice {
                    Text("settings.saved")
                        .font(.footnote)
                        .foregroundStyle(.green)
                }
                if let errorText {
                    Text(errorText)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                if isConfigured {
                    Button("settings.key.remove", role: .destructive) {
                        showsRemoveConfirmation = true
                    }
                }
            }
        }
        .navigationTitle(Text(verbatim: provider.displayName))
        .navigationBarTitleDisplayMode(.inline)
        .alert("settings.key.remove.confirm.title", isPresented: $showsRemoveConfirmation) {
            Button("settings.key.remove.confirm.delete", role: .destructive) {
                model.removeAPIKey(for: provider)
                savedNotice = false
            }
            Button("common.cancel", role: .cancel) {}
        }
    }

    private func save() {
        savedNotice = false
        errorText = nil
        if provider == .custom {
            guard let url = ProviderPreferences.normalizedBaseURL(addressInput) else {
                errorText = String(localized: "settings.custom.address.error")
                return
            }
            guard !modelInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                errorText = String(localized: "settings.model.missing")
                return
            }
            model.saveCustomBaseURL(url)
            addressInput = url.absoluteString
        }
        model.saveModel(modelInput, for: provider)
        do {
            if !keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                try model.saveAPIKey(keyInput, for: provider)
                keyInput = ""
            }
        } catch {
            errorText = String(localized: "settings.key.error")
            return
        }
        if isConfigured {
            savedNotice = true
        } else {
            errorText = String(localized: "settings.key.missing")
        }
    }

    private var providerDetail: String {
        switch provider {
        case .openai: String(localized: "settings.provider.openai.detail")
        case .custom: String(localized: "settings.provider.custom.detail")
        case .anthropic, .google, .xai, .mistral, .openrouter:
            String(localized: "settings.provider.vision.detail")
        }
    }
}
