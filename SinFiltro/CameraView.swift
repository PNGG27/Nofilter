import SwiftUI
import AVFoundation
import PhotosUI

/// Camera capture as a full-screen cover (§7). In the Simulator, where no
/// camera device exists, it degrades to the access-needed state with the
/// library fallback — the same path a denied permission takes on device.
struct CameraView: View {
    var onCapture: (Data) -> Void
    var onLibraryPick: (Data) -> Void
    var onClose: () -> Void

    @State private var authorization: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var pickedItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) == nil {
                // No camera hardware (e.g. Simulator): the library path
                // stays fully functional, same as a denied permission.
                accessDenied
            } else {
                switch authorization {
                case .authorized:
                    CameraPreviewView { data in
                        onCapture(data)
                    }
                    .ignoresSafeArea()
                    caption
                    controls
                case .notDetermined:
                    Color.clear.onAppear { requestAccess() }
                default:
                    accessDenied
                }
            }
        }
    }

    private var caption: some View {
        VStack {
            Text("camera.caption")
                .font(.subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(.top, 12)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var controls: some View {
        VStack {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .accessibilityLabel(Text("camera.close"))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 44)
            Spacer()
            HStack {
                Spacer()
                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .accessibilityLabel(Text("home.pickFromLibrary"))
                Spacer()
                Button {
                    NotificationCenter.default.post(name: .sinfiltroShutter, object: nil)
                } label: {
                    ZStack {
                        Circle().stroke(.white, lineWidth: 4).frame(width: 72, height: 72)
                        Circle().fill(.white).frame(width: 60, height: 60)
                    }
                }
                .accessibilityLabel(Text("camera.shutter"))
                Spacer()
                Color.clear.frame(width: 44, height: 44)
                Spacer()
            }
            .padding(.bottom, 24)
        }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    onLibraryPick(data)
                }
                pickedItem = nil
            }
        }
    }

    // MARK: - §7.1 Access needed

    private var accessDenied: some View {
        VStack(spacing: 12) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .accessibilityLabel(Text("camera.close"))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 44)
            Spacer()
            Image(systemName: "video.slash.fill")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            Text("camera.denied.headline")
                .font(.headline)
                .foregroundStyle(.white)
            Text("camera.denied.body")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            HStack(spacing: 12) {
                Button("camera.denied.openSettings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)
                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Text("camera.denied.chooseLibrary")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.top, 8)
            Spacer()
        }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    onLibraryPick(data)
                }
                pickedItem = nil
            }
        }
    }

    private func requestAccess() {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            Task { @MainActor in
                authorization = AVCaptureDevice.authorizationStatus(for: .video)
            }
        }
    }
}

extension Notification.Name {
    static let sinfiltroShutter = Notification.Name("sinfiltro.shutter")
}

/// AVCaptureSession preview with a capture action bridged by notification
/// (the representable owns the session; SwiftUI owns the shutter button).
private struct CameraPreviewView: UIViewRepresentable {
    let onCapture: (Data) -> Void

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.onCapture = onCapture
        view.startSession()
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView, AVCapturePhotoCaptureDelegate {
        var onCapture: ((Data) -> Void)?
        nonisolated(unsafe) private let session = AVCaptureSession()
        private let output = AVCapturePhotoOutput()
        private var previewLayer: AVCaptureVideoPreviewLayer?
        nonisolated(unsafe) private var token: NSObjectProtocol?

        override init(frame: CGRect) {
            super.init(frame: frame)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            previewLayer?.frame = bounds
            CATransaction.commit()
        }

        func startSession() {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input)
            else { return }
            session.beginConfiguration()
            session.sessionPreset = .photo
            session.addInput(input)
            if session.canAddOutput(output) { session.addOutput(output) }
            session.commitConfiguration()
            let preview = AVCaptureVideoPreviewLayer(session: session)
            preview.videoGravity = .resizeAspectFill
            preview.frame = bounds
            layer.addSublayer(preview)
            previewLayer = preview
            Task.detached { [session] in session.startRunning() }
            token = NotificationCenter.default.addObserver(
                forName: .sinfiltroShutter, object: nil, queue: .main
            ) { [weak self] _ in
                self?.capture()
            }
        }

        private func capture() {
            output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }

        nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
            guard error == nil, let data = photo.fileDataRepresentation() else { return }
            Task { @MainActor [weak self] in
                self?.onCapture?(data)
            }
        }

        deinit {
            if let token { NotificationCenter.default.removeObserver(token) }
            session.stopRunning()
        }
    }
}
