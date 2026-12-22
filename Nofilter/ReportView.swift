import SwiftUI
import UIKit

/// Report: one view for the fresh result and the history detail (§8).
struct ReportView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let scanID: UUID

    @State private var showsDeleteConfirmation = false
    @State private var showsConsentSheet = false
    @State private var showsConfidenceExplainer = false

    private var scan: ScanRecord? {
        model.scans.first { $0.id == scanID }
    }

    var body: some View {
        Group {
            if let scan {
                content(for: scan)
            } else {
                // Deleted from another surface; nothing to show.
                Color(.systemBackground)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .foregroundStyle(Color.red)
                .accessibilityLabel(Text("report.delete"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: Image(uiImage: renderedReportImage), preview: SharePreview("report.share.preview"))
                    .foregroundStyle(.tint)
                    .disabled(scan == nil)
                    .accessibilityLabel(Text("report.share"))
            }
        }
        .alert("report.delete.confirm.title", isPresented: $showsDeleteConfirmation) {
            Button("report.delete.confirm.delete", role: .destructive) {
                if let scan { model.delete(scan) }
                dismiss()
            }
            Button("common.cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showsConsentSheet) {
            if let scan, let image = model.photo(for: scan) {
                ConsentSheetView(image: image, providers: model.configuredProviders) { provider in
                    Task { await model.runExternalCheck(for: scan, provider: provider) }
                }
                .presentationDetents([.medium, .large])
            }
        }
        .sheet(isPresented: $showsConfidenceExplainer) {
            ConfidenceExplainerView()
                .presentationDetents([.medium])
        }
    }

    // MARK: - Content (§8.1)

    @ViewBuilder
    private func content(for scan: ScanRecord) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                imagePreview(scan)
                verdictBlock(scan)
                signalsList(scan)
                Text("report.honesty.footnote")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
            }
        }
        .background(Color(.systemGroupedBackground))
    }

    private func imagePreview(_ scan: ScanRecord) -> some View {
        Group {
            if let image = model.photo(for: scan) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: UIScreen.main.bounds.height * 0.4)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        if scan.report == nil {
                            ScanLineOverlay()
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color(.separator), lineWidth: 0.5)
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
            }
        }
    }

    // MARK: - Verdict block (§8.2, §8.3)

    @ViewBuilder
    private func verdictBlock(_ scan: ScanRecord) -> some View {
        let verdict = scan.report?.verdict
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: VerdictCopy.symbol(for: verdict))
                    .font(.system(size: 32))
                    .foregroundStyle(VerdictCopy.color(for: verdict))
                    .accessibilityHidden(true)
                Text(VerdictCopy.headline(for: verdict))
                    .font(.title2.bold())
                    .foregroundStyle(VerdictCopy.color(for: verdict))
                Spacer(minLength: 0)
            }
            Text(VerdictCopy.subtitle(for: verdict))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if verdict?.usesConfidenceMeter == true {
                HStack(spacing: 8) {
                    ConfidenceMeter(level: ConfidenceCopy.level(for: scan.report), color: VerdictCopy.color(for: verdict))
                    Text("report.confidence.label")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(VerdictCopy.color(for: verdict))
                    Button {
                        showsConfidenceExplainer = true
                    } label: {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel(Text("report.confidence.explain"))
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 20)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Signals list (§8.4)

    @ViewBuilder
    private func signalsList(_ scan: ScanRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("report.signals.header")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            VStack(spacing: 0) {
                OriginRow(origin: scan.report?.origin, isAnalyzing: scan.report == nil)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                Divider().padding(.leading, 12)
                VisualRow(visual: scan.report?.visual, isAnalyzing: scan.report == nil)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                if !model.configuredProviders.isEmpty {
                    Divider().padding(.leading, 12)
                    ExternalRow(
                        live: scan.report?.external,
                        results: scan.report?.externalResults ?? [],
                        buttonProvider: model.configuredProviders.count == 1 ? model.configuredProviders[0] : nil,
                        onAsk: { _ in
                            showsConsentSheet = true
                        }
                    )
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Share (§8.1)

    private var renderedReportImage: UIImage {
        ReportImageRenderer.render(scan: scan, photo: scan.flatMap { model.photo(for: $0) })
    }
}

// MARK: - Signal rows

private struct OriginRow: View {
    let origin: OriginSignal?
    let isAnalyzing: Bool

    var body: some View {
        if isAnalyzing || origin == nil {
            HStack(spacing: 8) {
                Image(systemName: "clock").foregroundStyle(.secondary)
                Text("report.signals.analyzing").foregroundStyle(.secondary)
            }
        } else if let origin {
            VStack(alignment: .leading, spacing: 4) {
                Text("report.origin.rowName")
                    .font(.subheadline.weight(.semibold))
                switch origin.kind {
                case .cameraCapture:
                    Text("report.origin.cameraCapture")
                        .font(.body)
                case .contentCredentials:
                    Text("report.origin.credentialsFound \(origin.toolName ?? "")")
                        .font(.body)
                    Text("report.origin.readOffline")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ForEach(origin.metadataHints, id: \.self) { hint in
                        Text("report.origin.metadataHint \(hint)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                case .noCredentials:
                    Text("report.origin.noCredentials")
                        .font(.body)
                        .foregroundStyle(.secondary)
                    ForEach(origin.metadataHints, id: \.self) { hint in
                        Text("report.origin.metadataHint \(hint)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

private struct VisualRow: View {
    let visual: VisualSignal?
    let isAnalyzing: Bool
    @State private var showsDetail = false

    var body: some View {
        if isAnalyzing || visual == nil {
            HStack(spacing: 8) {
                Image(systemName: "clock").foregroundStyle(.secondary)
                Text("report.signals.analyzing").foregroundStyle(.secondary)
            }
        } else if let visual {
            VStack(alignment: .leading, spacing: 4) {
                Text("report.visual.rowName")
                    .font(.subheadline.weight(.semibold))
                DisclosureGroup(isExpanded: $showsDetail) {
                    Text(VerdictCopy.visualDetail(for: visual))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.secondary)
                        Text(VerdictCopy.visualSummary(for: visual))
                            .font(.body)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                    }
                }
                .tint(Color(.label))
            }
        }
    }
}

private struct ExternalRow: View {
    /// Live state of the latest attempt (running/failed), nil when idle.
    let live: ExternalSignal?
    /// Completed per-provider answers, each its own sub-entry.
    let results: [ExternalSignal]
    /// Set when exactly one provider has a key: the button names it.
    let buttonProvider: AIProvider?
    let onAsk: (AIProvider) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("report.external.rowName")
                .font(.subheadline.weight(.semibold))
            ForEach(Array(results.enumerated()), id: \.offset) { _, result in
                resultEntry(result)
            }
            stateArea
        }
    }

    @ViewBuilder private var stateArea: some View {
        switch live?.status {
        case .running:
            HStack(spacing: 8) {
                ProgressView()
                Text("report.external.runningProvider \(live?.provider?.displayName ?? String())")
                    .foregroundStyle(.secondary)
            }
        case .failed:
            VStack(alignment: .leading, spacing: 8) {
                // errorText holds a string-catalog key such as
                // "externalError.badKey", or an already localized sentence.
                Text(LocalizedStringKey(live?.errorText ?? "report.external.error"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    Button("report.external.retry") {
                        onAsk(live?.provider ?? .openai)
                    }
                    .buttonStyle(.bordered)
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Text("report.external.checkKey")
                    }
                    .buttonStyle(.bordered)
                }
            }
        default:
            askButton
        }
    }

    @ViewBuilder private var askButton: some View {
        Button {
            onAsk(buttonProvider ?? .openai)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                if let buttonProvider {
                    Text("report.external.askProvider \(buttonProvider.displayName)")
                        .font(.body)
                        .foregroundStyle(.primary)
                } else {
                    Text("report.external.ask")
                        .font(.body)
                        .foregroundStyle(.primary)
                }
                Text("report.external.ask.subline")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }

    private func resultEntry(_ result: ExternalSignal) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: result.provider?.displayName ?? String(localized: "report.external.rowName"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(result.summary ?? "")
                .font(.body)
            if let word = result.confidenceWord {
                Text("report.external.providerConfidence \(word)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("report.external.notOracle")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
