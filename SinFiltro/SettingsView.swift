import SwiftUI

/// Settings v1: external second opinion — provider (OpenAI) + API key in the
/// Keychain. Nothing else.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var keyInput = ""
    @State private var keySavedNotice = false
    @State private var keyError: String?
    @State private var showsRemoveConfirmation = false

    var body: some View {
        Form {
            Section("settings.section.header") {
                Picker("settings.provider.label", selection: .constant(Provider.openAI)) {
                    Text("settings.provider.openai").tag(Provider.openAI)
                }
                Text("settings.provider.openai.detail")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("settings.key.section") {
                HStack(spacing: 8) {
                    Image(systemName: "key.fill")
                        .foregroundStyle(.secondary)
                    SecureField("settings.key.placeholder", text: $keyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Button("settings.key.save") {
                    do {
                        try model.saveAPIKey(keyInput)
                        keyInput = ""
                        keySavedNotice = true
                        keyError = nil
                    } catch {
                        keyError = String(localized: "settings.key.error")
                    }
                }
                .disabled(keyInput.trimmingCharacters(in: .whitespaces).isEmpty)

                if model.hasAPIKey {
                    if keySavedNotice {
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
            }

            Section {
                Link(destination: URL(string: "https://platform.openai.com/api-keys")!) {
                    Text("settings.key.howToGet")
                }
                Text("settings.privacy.line")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(Text("settings.title"))
        .alert("settings.key.remove.confirm.title", isPresented: $showsRemoveConfirmation) {
            Button("settings.key.remove.confirm.delete", role: .destructive) {
                model.removeAPIKey()
                keySavedNotice = false
            }
            Button("common.cancel", role: .cancel) {}
        }
    }

    private enum Provider {
        case openAI
    }
}
