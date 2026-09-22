import SwiftUI
import PhotosUI

/// Scan home: camera-first + button, library circle, gallery grid.
struct ScanHomeView: View {
    @Environment(AppModel.self) private var model
    @State private var path: [ScanRecord] = []
    @State private var showsCamera = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var importError = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if model.scans.isEmpty {
                    emptyState
                } else {
                    gallery
                }
            }
            .navigationDestination(for: ScanRecord.self) { scan in
                ReportView(scanID: scan.id)
            }
            .navigationTitle("SinFiltro")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(Text("settings.title"))
                }
            }
            .fullScreenCover(isPresented: $showsCamera) {
                CameraView(
                    onCapture: { data in
                        showsCamera = false
                        importData(data, source: .cameraCapture)
                    },
                    onLibraryPick: { data in
                        showsCamera = false
                        importData(data, source: .library)
                    },
                    onClose: { showsCamera = false }
                )
            }
            .onChange(of: pickedItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        importData(data, source: .library)
                    } else {
                        importError = true
                    }
                    pickedItem = nil
                }
            }
            .alert("home.importFailed.title", isPresented: $importError) {
                Button("common.ok", role: .cancel) {}
            }
        }
    }

    // MARK: - Empty state (§6.1)

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("home.empty.headline")
                .font(.headline)
            Text("home.empty.body")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) { captureButtons }
        #if DEBUG
        .overlay(alignment: .bottom) { debugSampleButton }
        #endif
    }

    // MARK: - Gallery (§6.2)

    private var gallery: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                ForEach(model.scans) { scan in
                    NavigationLink(value: scan) {
                        GalleryCellView(scan: scan)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 150)
        }
        .safeAreaInset(edge: .bottom) { captureButtons }
    }

    // MARK: - Capture buttons (§3)

    private var captureButtons: some View {
        HStack(spacing: 16) {
            Spacer()
            Button {
                showsCamera = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(Color(.label))
                    .frame(width: 76, height: 76)
                    .background(Color(.systemGray5), in: Circle())
            }
            .accessibilityLabel(Text("home.scanWithCamera"))

            PhotosPicker(selection: $pickedItem, matching: .images) {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .background(Color(.systemGray5), in: Circle())
            }
            .accessibilityLabel(Text("home.pickFromLibrary"))
            Spacer()
        }
        .padding(.bottom, 24)
    }

    #if DEBUG
    /// DEBUG-only: runs a real C2PA-signed sample through the real pipeline,
    /// so the provenance verdict is verifiable in the simulator (which has no
    /// photo-library media and no camera). Ships no fake data.
    private var debugSampleButton: some View {
        Button {
            if let url = Bundle.main.url(forResource: "c2pa-sample", withExtension: "jpg"),
               let data = try? Data(contentsOf: url) {
                importData(data, source: .bundledSample)
            }
        } label: {
            Text("DEBUG: sample C2PA photo")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.bottom, 4)
    }
    #endif

    private func importData(_ data: Data, source: ScanSource) {
        do {
            let record = try model.importPhoto(data: data, source: source)
            path = [record]
        } catch {
            importError = true
        }
    }
}

/// One gallery thumbnail: 3:4 center-cropped image + verdict badge.
struct GalleryCellView: View {
    @Environment(AppModel.self) private var model
    let scan: ScanRecord

    var body: some View {
        Color.clear
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay {
                if let image = model.photo(for: scan) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color(.systemGray5)
                }
            }
            .clipped()
            .overlay(alignment: .topTrailing) {
                VerdictBadge(verdict: scan.report?.verdict)
                    .padding(6)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(VerdictCopy.headline(for: scan.report?.verdict)))
    }
}
