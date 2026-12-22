import SwiftUI

/// Copy helpers mapping verdicts, confidence, and visual observations to the
/// final strings from @naming (via the String Catalog).
enum VerdictCopy {
    static func symbol(for verdict: Verdict?) -> String {
        switch verdict {
        case .provenanceFound: return "checkmark.seal.fill"
        case .strongAISignals: return "sparkles"
        case .someAISignals: return "sparkle"
        case .noAISignals: return "magnifyingglass"
        case nil: return "clock"
        }
    }

    static func color(for verdict: Verdict?) -> Color {
        switch verdict {
        case .provenanceFound: return Palette.accent
        case .strongAISignals: return Color.red
        case .someAISignals: return Color.orange
        case .noAISignals: return Color.secondary
        case nil: return Color.secondary
        }
    }

    static func headline(for verdict: Verdict?) -> String {
        switch verdict {
        case let .provenanceFound(tool):
            return String(localized: "verdict.provenance.headline \(tool)")
        case .strongAISignals:
            return String(localized: "verdict.strong.headline")
        case .someAISignals:
            return String(localized: "verdict.some.headline")
        case .noAISignals:
            return String(localized: "verdict.none.headline")
        case nil:
            return String(localized: "verdict.analyzing.headline")
        }
    }

    static func subtitle(for verdict: Verdict?) -> String {
        switch verdict {
        case let .provenanceFound(tool):
            return String(localized: "verdict.provenance.subtitle \(tool)")
        case .strongAISignals:
            return String(localized: "verdict.strong.subtitle")
        case .someAISignals:
            return String(localized: "verdict.some.subtitle")
        case .noAISignals:
            return String(localized: "verdict.none.subtitle")
        case nil:
            return String(localized: "verdict.analyzing.subtitle")
        }
    }

    static func visualSummary(for visual: VisualSignal) -> String {
        if visual.observations.contains(VisualAnalyzer.VisualObservation.unusuallySmooth.rawValue) {
            return String(localized: "visual.summary.smooth")
        }
        if visual.observations.contains(VisualAnalyzer.VisualObservation.veryUniformTexture.rawValue) {
            return String(localized: "visual.summary.uniform")
        }
        if visual.observations.contains(VisualAnalyzer.VisualObservation.naturalTexture.rawValue) {
            return String(localized: "visual.summary.natural")
        }
        return String(localized: "visual.summary.neutral")
    }

    static func visualDetail(for visual: VisualSignal) -> String {
        var lines: [String] = []
        for raw in visual.observations {
            lines.append(String(localized: String.LocalizationValue(raw)))
        }
        if lines.isEmpty {
            lines.append(String(localized: "visual.detail.none"))
        }
        return lines.joined(separator: "\n")
    }
}

enum ConfidenceCopy {
    static func level(for report: ScanReport?) -> ConfidenceLevel {
        guard let report else { return .low }
        return AnalysisEngine.combinedVerdict(
            origin: report.origin, visual: report.visual,
            externals: [report.external].compactMap { $0 } + report.externalResults
        ).confidence
    }

    static func word(_ level: ConfidenceLevel) -> String {
        String(localized: String.LocalizationValue("confidence.\(level.rawValue)"))
    }
}

// MARK: - Components (§10)

/// Gallery badge: 24pt circle, verdict color, verdict symbol, white halo.
struct VerdictBadge: View {
    let verdict: Verdict?

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 30, height: 30)
            Circle()
                .fill(VerdictCopy.color(for: verdict))
                .frame(width: 24, height: 24)
            Image(systemName: VerdictCopy.symbol(for: verdict))
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Color.white)
        }
        .accessibilityLabel(Text(VerdictCopy.headline(for: verdict)))
    }
}

/// Three-segment wordless meter (§10.2): filled count = confidence level.
struct ConfidenceMeter: View {
    let level: ConfidenceLevel
    var color: Color = Palette.accent

    private var filled: Int {
        switch level {
        case .low: return 1
        case .medium: return 2
        case .high: return 3
        }
    }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { index in
                RoundedRectangle(cornerRadius: 3)
                    .fill(index < filled ? color : Color(.systemFill))
                    .frame(width: 28, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

/// §8.2 analyzing-state scan line: 2pt accent line sweeping top-to-bottom.
struct ScanLineOverlay: View {
    @State private var progress: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                Color.black.opacity(0.2)
                RoundedRectangle(cornerRadius: 1)
                    .fill(Palette.accent)
                    .frame(height: 2)
                    .frame(width: proxy.size.width)
                    .offset(y: proxy.size.height * progress)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onAppear {
            withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) {
                progress = 1
            }
        }
        .accessibilityHidden(true)
    }
}

/// §10.2 explainer for the confidence meter.
struct ConfidenceExplainerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("report.confidence.explain.title")
                .font(.headline)
            Text("report.confidence.explain.body")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button("common.done") { dismiss() }
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
    }
}

/// §9.2 consent sheet: shows the exact photo, per scan, every time. When
/// more than one provider has a key, it gains a plain provider choice; the
/// chosen provider is always named in the headline and body.
struct ConsentSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage
    let providers: [AIProvider]
    let onSend: (AIProvider) -> Void
    @State private var selection: AIProvider

    init(image: UIImage, providers: [AIProvider], onSend: @escaping (AIProvider) -> Void) {
        self.image = image
        self.providers = providers
        self.onSend = onSend
        _selection = State(initialValue: providers.first ?? .openai)
    }

    private var providerPicker: some View {
        Picker("settings.provider.label", selection: $selection) {
            ForEach(providers) { provider in
                Text(verbatim: provider.displayName).tag(provider)
            }
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxHeight: 220)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)
            if providers.count > 1 {
                // Segments get unreadable past three names.
                if providers.count <= 3 {
                    providerPicker.pickerStyle(.segmented)
                } else {
                    providerPicker.pickerStyle(.menu)
                }
            }
            Text("consent.headline \(selection.displayName)")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(selection.supportsOfficialProvenance
                 ? String(localized: "consent.body.openai")
                 : String(localized: "consent.body.vision \(selection.displayName)"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
            Button {
                dismiss()
                onSend(selection)
            } label: {
                Text("consent.send")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            Button("common.cancel") { dismiss() }
        }
        .padding(20)
    }
}

/// §8.1 share: renders image + verdict + signals text into one image.
enum ReportImageRenderer {
    static func render(scan: ScanRecord?, photo: UIImage?) -> UIImage {
        var lines: [String] = []
        let verdict = scan?.report?.verdict
        lines.append(VerdictCopy.headline(for: verdict))
        lines.append(VerdictCopy.subtitle(for: verdict))
        if verdict?.usesConfidenceMeter == true {
            lines.append("\(String(localized: "report.confidence.label")) \(ConfidenceCopy.word(ConfidenceCopy.level(for: scan?.report)))")
        }
        if let visual = scan?.report?.visual {
            lines.append(VerdictCopy.visualSummary(for: visual))
        }

        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = UIScreen.main.scale
        let width: CGFloat = 900
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: 1400), format: rendererFormat)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: 1400))
            var y: CGFloat = 40
            if let photo {
                let aspect = photo.size.height / max(photo.size.width, 1)
                let imageHeight = min(aspect * (width - 80), 900)
                photo.draw(in: CGRect(x: 40, y: y, width: width - 80, height: imageHeight))
                y += imageHeight + 40
            }
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byWordWrapping
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 30),
                .paragraphStyle: paragraph,
            ]
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 22),
                .foregroundColor: UIColor.darkGray,
                .paragraphStyle: paragraph,
            ]
            for (index, line) in lines.enumerated() where !line.isEmpty {
                let attrs = index == 0 ? attributes : bodyAttributes
                (line as NSString).draw(
                    in: CGRect(x: 40, y: y, width: width - 80, height: 400),
                    withAttributes: attrs
                )
                let size = (line as NSString).boundingRect(
                    with: CGSize(width: width - 80, height: 400),
                    options: [.usesLineFragmentOrigin],
                    attributes: attrs,
                    context: nil
                )
                y += size.height + 16
            }
            let footnote = String(localized: "report.honesty.footnote")
            (footnote as NSString).draw(
                in: CGRect(x: 40, y: 1300, width: width - 80, height: 80),
                withAttributes: [.font: UIFont.systemFont(ofSize: 16), .foregroundColor: UIColor.gray]
            )
        }
    }
}
