import Foundation
import Observation
import UIKit

/// App-wide state: the gallery, the analysis pipeline, and settings state.
/// Everything stays on-device except the consented external check.
@MainActor
@Observable
final class AppModel {
    private let store: ScanStore

    private(set) var scans: [ScanRecord] = []
    /// Providers with a key saved. The choice of whom to ask happens in the
    /// consent sheet, never in Settings.
    private(set) var configuredProviders: [AIProvider] = []

    /// In-app language choice (§11-quater). Persisted locally and applied
    /// on next launch together with the system per-app language override —
    /// never a half-applied state.
    let appliedLanguage: AppLanguage
    var appLanguage: AppLanguage = LanguageSetting.stored {
        didSet { LanguageSetting.save(appLanguage) }
    }

    init(store: ScanStore = ScanStore()) {
        self.store = store
        scans = store.loadAll()
        appliedLanguage = LanguageSetting.markApplied()
        refreshConfiguredProviders()
    }

    private func refreshConfiguredProviders() {
        configuredProviders = AIProvider.allCases.filter {
            KeychainStore.read(account: $0.keychainAccount) != nil
                && ProviderPreferences.model(for: $0) != nil
                && ($0 != .custom || ProviderPreferences.customBaseURL() != nil)
        }
    }

    // MARK: - Importing

    /// Imports a photo, extracts provenance from the original data, saves the
    /// scan, and starts the on-device analysis. Returns the created record.
    @discardableResult
    func importPhoto(data: Data, source: ScanSource) throws -> ScanRecord {
        guard let image = UIImage(data: data) else { throw ScanStoreError.couldNotEncodeImage }
        let record = try store.createScan(image: image, source: source)

        // Provenance must be read from the ORIGINAL data: re-encoding for
        // storage would strip the very signal we look for.
        let toolName = Self.readToolName(fromOriginalData: data)
        let hints = MetadataHints.read(fileData: data)

        scans.insert(record, at: 0)
        Task { [weak self] in
            await self?.runLocalAnalysis(recordID: record.id, toolName: toolName, hints: hints)
        }
        return record
    }

    private static func readToolName(fromOriginalData data: Data) -> String? {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("nofilter-import-\(UUID().uuidString).bin")
        guard (try? data.write(to: tempURL, options: .atomic)) != nil else { return nil }
        defer { try? FileManager.default.removeItem(at: tempURL) }
        guard let json = ContentCredentialsReader.manifestJSON(at: tempURL) else { return nil }
        return ContentCredentialsReader.toolName(inManifestStoreJSON: json)
    }

    // MARK: - Local analysis

    private func runLocalAnalysis(recordID: UUID, toolName: String?, hints: [String]) async {
        guard var record = scans.first(where: { $0.id == recordID }) else { return }
        let photo = store.loadPhoto(for: record)
        let report = AnalysisEngine.analyze(
            record: record,
            storedPhoto: photo ?? UIImage(),
            importedToolName: toolName,
            importedMetadataHints: hints
        )
        record.report = report
        upsert(record)
        try? store.persist(record)

        let announcement = String(localized: "accessibility.analysisComplete \(VerdictCopy.headline(for: report.verdict)) \(ConfidenceCopy.word(ConfidenceCopy.level(for: report)))")
        UIAccessibility.post(notification: .announcement, argument: announcement)
    }

    private func upsert(_ record: ScanRecord) {
        if let index = scans.firstIndex(where: { $0.id == record.id }) {
            scans[index] = record
        } else {
            scans.insert(record, at: 0)
        }
    }

    func photo(for record: ScanRecord) -> UIImage? {
        store.loadPhoto(for: record)
    }

    // MARK: - Deleting

    func delete(_ record: ScanRecord) {
        store.delete(record)
        scans.removeAll { $0.id == record.id }
    }

    // MARK: - External second opinion

    func saveAPIKey(_ key: String, for provider: AIProvider) throws {
        try KeychainStore.save(
            key.trimmingCharacters(in: .whitespacesAndNewlines), account: provider.keychainAccount)
        refreshConfiguredProviders()
    }

    func saveModel(_ name: String, for provider: AIProvider) {
        ProviderPreferences.setModel(name, for: provider)
        refreshConfiguredProviders()
    }

    /// A key belongs to the service it was typed for: pointing the custom
    /// provider at another host forgets the old key instead of sending it
    /// there.
    func saveCustomBaseURL(_ url: URL) {
        if ProviderPreferences.customBaseURL()?.host() != url.host() {
            KeychainStore.delete(account: AIProvider.custom.keychainAccount)
        }
        ProviderPreferences.setCustomBaseURL(url)
        refreshConfiguredProviders()
    }

    func removeAPIKey(for provider: AIProvider) {
        KeychainStore.delete(account: provider.keychainAccount)
        refreshConfiguredProviders()
    }

    /// Runs the consented external check for one scan, against the provider
    /// named in the consent sheet. OpenAI additionally runs the official
    /// provenance verification; the others give a vision-model read.
    /// Requests go straight from the phone to the provider.
    func runExternalCheck(for record: ScanRecord, provider: AIProvider) async {
        guard let apiKey = KeychainStore.read(account: provider.keychainAccount),
              var current = scans.first(where: { $0.id == record.id }),
              var report = current.report
        else { return }

        var running = ExternalSignal(status: .running, provider: provider)
        running.providerName = provider.displayName
        report.external = running
        current.report = report
        upsert(current)

        guard let photoData = try? Data(contentsOf: store.photoURL(for: current)) else {
            finishExternal(current.id, signal: ExternalSignal(
                status: .failed,
                provider: provider,
                errorText: String(localized: "externalError.network")
            ))
            return
        }

        // §15 privacy rule: what leaves the phone carries no location or
        // editing metadata. Re-encoding drops every EXIF/GPS tag; if the
        // photo cannot be re-encoded, the check fails closed instead of
        // sending original bytes.
        guard let uploadData = ExternalAIClient.metadataStrippedJPEG(from: photoData) else {
            finishExternal(current.id, signal: ExternalSignal(
                status: .failed,
                provider: provider,
                errorText: String(localized: "externalError.network")
            ))
            return
        }

        let replyLanguageName = Locale.preferredLanguages.first.map { language in
            Locale.current.localizedString(forLanguageCode: Locale(identifier: language).language.languageCode?.identifier ?? "en") ?? "English"
        } ?? "English"

        // Vision-only providers: one call, one opinion, never a verdict.
        guard provider.supportsOfficialProvenance else {
            do {
                let line = try await ExternalAIClient.visionAnalysis(
                    provider: provider,
                    imageData: uploadData,
                    apiKey: apiKey,
                    replyLanguageName: replyLanguageName
                )
                finishExternal(current.id, signal: ExternalSignal(
                    status: .completed,
                    provider: provider,
                    summary: line,
                    confidenceWord: Self.confidenceWord(fromVisionLine: line)
                ))
            } catch let error as ExternalAIClient.ExternalError {
                finishExternal(current.id, signal: ExternalSignal(
                    status: .failed,
                    provider: provider,
                    errorText: error.localizedDescription
                ))
            } catch {
                finishExternal(current.id, signal: ExternalSignal(
                    status: .failed,
                    provider: provider,
                    errorText: ExternalAIClient.ExternalError.network(error.localizedDescription).localizedDescription
                ))
            }
            return
        }

        var finding: ExternalAIClient.ProvenanceFinding?
        var visionLine: String?
        var failure: ExternalAIClient.ExternalError?

        do {
            finding = try await ExternalAIClient.provenanceCheck(imageData: uploadData, apiKey: apiKey)
        } catch let error as ExternalAIClient.ExternalError {
            failure = error
        } catch {
            failure = .network(error.localizedDescription)
        }

        // The vision read is best-effort; its failure alone doesn't fail the
        // whole row when the official check already answered.
        if failure == nil || finding != nil {
            do {
                visionLine = try await ExternalAIClient.visionAnalysis(
                    provider: provider,
                    imageData: uploadData,
                    apiKey: apiKey,
                    replyLanguageName: replyLanguageName
                )
            } catch let error as ExternalAIClient.ExternalError where finding == nil {
                failure = error
            } catch {
                if finding == nil { failure = .network(error.localizedDescription) }
            }
        }

        if let finding, let visionLine {
            finishExternal(current.id, signal: ExternalSignal(
                status: .completed,
                provider: provider,
                summary: visionLine,
                confidenceWord: Self.confidenceWord(fromVisionLine: visionLine),
                officialC2PADetected: finding.c2paDetected,
                officialC2PAModel: finding.c2paModel,
                officialSynthIDDetection: finding.synthIDDetection
            ))
        } else if let finding {
            let synthID = finding.synthIDDetection
            let summaryKey = synthID == true
                ? "external.officialDetectedSynthID"
                : (finding.c2paDetected ? "external.officialDetectedC2PA" : "external.officialNotDetected")
            finishExternal(current.id, signal: ExternalSignal(
                status: .completed,
                provider: provider,
                summary: String(localized: String.LocalizationValue(summaryKey)),
                officialC2PADetected: finding.c2paDetected,
                officialC2PAModel: finding.c2paModel,
                officialSynthIDDetection: synthID
            ))
        } else {
            finishExternal(current.id, signal: ExternalSignal(
                status: .failed,
                provider: provider,
                errorText: failure?.localizedDescription
            ))
        }
    }

    private func finishExternal(_ recordID: UUID, signal: ExternalSignal) {
        guard var record = scans.first(where: { $0.id == recordID }),
              var report = record.report
        else { return }
        var signal = signal
        signal.providerName = report.external?.providerName
        if signal.status == .completed {
            // Completed answers accumulate as per-provider sub-entries.
            report.externalResults.append(signal)
            report.external = nil
            let merged = AnalysisEngine.combinedVerdict(
                origin: report.origin, visual: report.visual, externals: report.externalResults
            )
            report.verdict = merged.verdict
        } else {
            // Running or failed: live state of the latest attempt.
            report.external = signal
        }
        record.report = report
        upsert(record)
        try? store.persist(record)
    }

    private static func confidenceWord(fromVisionLine line: String) -> String? {
        for level in ["high", "medium", "low"] {
            if line.lowercased().contains("confidence: \(level)") {
                return String(localized: String.LocalizationValue("confidence.\(level)"))
            }
        }
        return nil
    }
}
