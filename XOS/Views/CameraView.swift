import SwiftUI
import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

enum XOSCameraFilter: String, CaseIterable, Identifiable {
    case normal = "Normal"
    case vivid = "Vif"
    case mono = "Mono"
    case noir = "Noir"
    case cool = "Froid"
    case warm = "Chaud"
    var id: String { rawValue }
}

enum XOSFlashMode: String, CaseIterable, Identifiable {
    case off, auto, on
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .off: return "bolt.slash.fill"
        case .auto: return "bolt.badge.a.fill"
        case .on: return "bolt.fill"
        }
    }
    var avMode: AVCaptureDevice.FlashMode {
        switch self {
        case .off: return .off
        case .auto: return .auto
        case .on: return .on
        }
    }
}

/// Application Caméra réelle de XOS (AVFoundation sécurisée)
/// - Flash Auto / Activé / Désactivé
/// - Minuteur 0 s / 3 s / 10 s avec compte à rebours
/// - Zoom 1x / 2x / 3x + pincement
/// - Grille règle des tiers, caméra avant/arrière, filtres (dont Vif), miniature vers Photos
struct CameraView: View {
    @EnvironmentObject var s: XOSState
    @StateObject private var model = XOSCameraModel()

    var onClose: () -> Void
    var showCloseButton: Bool = true
    var onOpenPhotos: (() -> Void)? = nil

    @State private var showGrid = false
    @State private var flashMode: XOSFlashMode = .off
    @State private var timerSeconds: Int = 0
    @State private var countdown: Int = 0
    @State private var timerWork: DispatchWorkItem? = nil
    @State private var zoomFactor: CGFloat = 1.0
    @State private var baseZoomFactor: CGFloat = 1.0
    @State private var selectedFilter: XOSCameraFilter = .normal
    @State private var shutterFlash = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Aperçu réel ou écran d'état
            if model.authorized {
                CameraPreviewLayer(session: model.session)
                    .ignoresSafeArea()
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                let target = max(1.0, min(5.0, baseZoomFactor * value))
                                zoomFactor = target
                                model.setZoom(target)
                            }
                            .onEnded { _ in
                                baseZoomFactor = zoomFactor
                            }
                    )
            } else if model.checkedPermission {
                VStack(spacing: 14) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 42, weight: .light))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(model.errorMessage ?? s.t("Accès caméra requis", "Camera access required"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Button {
                            UIApplication.shared.open(url)
                        } label: {
                            Text(s.t("Ouvrir les réglages", "Open settings"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(s.accentColor, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Grille règle des tiers
            if showGrid {
                CameraGridOverlay()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Compte à rebours minuteur
            if countdown > 0 {
                Text("\(countdown)")
                    .font(.system(size: 88, weight: .thin, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.55), radius: 14)
                    .transition(.scale.combined(with: .opacity))
            }

            // Flash blanc à la capture
            if shutterFlash {
                Color.white
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            // Commandes superposées
            VStack(spacing: 0) {
                // Barre supérieure
                HStack(spacing: 10) {
                    if showCloseButton {
                        Button(action: onClose) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.black.opacity(0.45), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    // Flash Auto / On / Off
                    Button {
                        switch flashMode {
                        case .off: flashMode = .auto
                        case .auto: flashMode = .on
                        case .on: flashMode = .off
                        }
                    } label: {
                        Image(systemName: flashMode.icon)
                            .font(.system(size: 16))
                            .foregroundStyle(flashMode == .off ? .white : .yellow)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)

                    // Minuteur 0 / 3 / 10 s
                    Button {
                        cancelTimer()
                        if timerSeconds == 0 { timerSeconds = 3 }
                        else if timerSeconds == 3 { timerSeconds = 10 }
                        else { timerSeconds = 0 }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "timer")
                                .font(.system(size: 14))
                            if timerSeconds > 0 {
                                Text("\(timerSeconds)s")
                                    .font(.caption2.weight(.bold))
                            }
                        }
                        .foregroundStyle(timerSeconds > 0 ? s.accentColor : .white)
                        .padding(.horizontal, timerSeconds > 0 ? 10 : 0)
                        .frame(minWidth: 40, minHeight: 40)
                        .background(Color.black.opacity(0.45), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    // Grille règle des tiers
                    Button {
                        showGrid.toggle()
                    } label: {
                        Image(systemName: "grid")
                            .font(.system(size: 16))
                            .foregroundStyle(showGrid ? s.accentColor : .white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)

                Spacer()

                // Boutons Zoom 1× / 2× / 3×
                if !model.isFront && model.authorized {
                    HStack(spacing: 8) {
                        ForEach([1.0, 2.0, 3.0], id: \.self) { z in
                            let selected = abs(zoomFactor - CGFloat(z)) < 0.25
                            Button {
                                zoomFactor = CGFloat(z)
                                baseZoomFactor = CGFloat(z)
                                model.setZoom(CGFloat(z))
                            } label: {
                                Text("\(Int(z))×")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(selected ? .black : .white)
                                    .frame(width: 34, height: 34)
                                    .background(selected ? Color.yellow : Color.black.opacity(0.45), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 12)
                }

                // Sélecteur de filtres
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(XOSCameraFilter.allCases) { f in
                            Button {
                                selectedFilter = f
                            } label: {
                                Text(f.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(selectedFilter == f ? .black : .white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        selectedFilter == f ? Color.white : Color.black.opacity(0.45),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.bottom, 18)

                // Barre inférieure : Miniature / Déclencheur / Switch caméra
                HStack {
                    if let onOpenPhotos {
                        Button(action: onOpenPhotos) {
                            Group {
                                if let latest = s.photos.first, let img = s.loadPhotoImage(latest.filename) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Image(systemName: "photo.on.rectangle")
                                        .font(.system(size: 20))
                                        .foregroundStyle(.white.opacity(0.85))
                                }
                            }
                            .frame(width: 52, height: 52)
                            .background(Color.black.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: s.iconShape.radius(for: 52), style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: s.iconShape.radius(for: 52), style: .continuous)
                                    .stroke(Color.white.opacity(0.4), lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 52, height: 52)
                    }

                    Spacer()

                    Button {
                        if countdown > 0 {
                            cancelTimer()
                        } else if timerSeconds > 0 {
                            startCountdown(timerSeconds)
                        } else {
                            capture()
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .stroke(countdown > 0 ? s.accentColor : Color.white, lineWidth: 4)
                                .frame(width: 74, height: 74)
                            Circle()
                                .fill(countdown > 0 ? s.accentColor : Color.white)
                                .frame(width: 60, height: 60)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        zoomFactor = 1.0
                        baseZoomFactor = 1.0
                        model.flipCamera()
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(Color.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 34)
            }
        }
        .onAppear {
            model.checkPermissionAndStart()
        }
        .onDisappear {
            cancelTimer()
            model.stop()
        }
    }

    private func startCountdown(_ seconds: Int) {
        countdown = seconds
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        tickCountdown()
    }

    private func tickCountdown() {
        let work = DispatchWorkItem {
            guard countdown > 0 else { return }
            countdown -= 1
            if countdown > 0 {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                tickCountdown()
            } else {
                capture()
            }
        }
        timerWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    private func cancelTimer() {
        timerWork?.cancel()
        timerWork = nil
        countdown = 0
    }

    private func capture() {
        withAnimation(.easeOut(duration: 0.08)) { shutterFlash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.easeIn(duration: 0.16)) { shutterFlash = false }
        }

        model.capturePhoto(flashMode: flashMode.avMode) { img in
            guard let img else { return }
            let filtered = applyFilter(selectedFilter, to: img)
            DispatchQueue.main.async {
                s.saveCapturedPhoto(
                    filtered,
                    front: model.isFront,
                    flash: flashMode != .off,
                    filter: selectedFilter.rawValue
                )
            }
        }
    }

    private static let sharedCIContext = CIContext()

    private func applyFilter(_ filter: XOSCameraFilter, to image: UIImage) -> UIImage {
        guard filter != .normal, let ciInput = CIImage(image: image) else { return image }
        let context = Self.sharedCIContext
        var output: CIImage = ciInput

        switch filter {
        case .normal:
            return image
        case .vivid:
            let f = CIFilter.colorControls()
            f.inputImage = ciInput
            f.saturation = 1.35
            f.contrast = 1.12
            output = f.outputImage ?? ciInput
        case .mono:
            let f = CIFilter.photoEffectMono()
            f.inputImage = ciInput
            output = f.outputImage ?? ciInput
        case .noir:
            let f = CIFilter.photoEffectNoir()
            f.inputImage = ciInput
            output = f.outputImage ?? ciInput
        case .cool:
            let f = CIFilter.temperatureAndTint()
            f.inputImage = ciInput
            f.neutral = CIVector(x: 6500, y: 0)
            f.targetNeutral = CIVector(x: 4800, y: 0)
            output = f.outputImage ?? ciInput
        case .warm:
            let f = CIFilter.temperatureAndTint()
            f.inputImage = ciInput
            f.neutral = CIVector(x: 6500, y: 0)
            f.targetNeutral = CIVector(x: 8200, y: 0)
            output = f.outputImage ?? ciInput
        }

        guard let cg = context.createCGImage(output, from: output.extent) else { return image }
        return UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
    }
}

private struct CameraGridOverlay: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { p in
                p.move(to: CGPoint(x: w / 3, y: 0)); p.addLine(to: CGPoint(x: w / 3, y: h))
                p.move(to: CGPoint(x: 2 * w / 3, y: 0)); p.addLine(to: CGPoint(x: 2 * w / 3, y: h))
                p.move(to: CGPoint(x: 0, y: h / 3)); p.addLine(to: CGPoint(x: w, y: h / 3))
                p.move(to: CGPoint(x: 0, y: 2 * h / 3)); p.addLine(to: CGPoint(x: w, y: 2 * h / 3))
            }
            .stroke(Color.white.opacity(0.32), lineWidth: 0.7)
        }
    }
}

private struct CameraPreviewLayer: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

final class XOSCameraModel: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    @Published var authorized = false
    @Published var checkedPermission = false
    @Published var isFront = false
    @Published var errorMessage: String? = nil

    private let output = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "xos.camera.session")
    private var configured = false
    private var pendingCapture: ((UIImage?) -> Void)? = nil

    func checkPermissionAndStart() {
        // Sécurité anti-crash TCC : ne jamais appeler AVFoundation sans NSCameraUsageDescription
        guard let desc = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String,
              !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            DispatchQueue.main.async {
                self.authorized = false
                self.checkedPermission = true
                self.errorMessage = "Clé NSCameraUsageDescription manquante. Recompile la dernière version de XOS."
            }
            return
        }

        // Vérifier qu'une caméra physique existe sur l'appareil
        guard cameraDevice(front: false) != nil || cameraDevice(front: true) != nil else {
            DispatchQueue.main.async {
                self.authorized = false
                self.checkedPermission = true
                self.errorMessage = "Aucune caméra détectée sur cet appareil."
            }
            return
        }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            DispatchQueue.main.async {
                self.errorMessage = nil
                self.authorized = true
                self.checkedPermission = true
            }
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.authorized = granted
                    self.checkedPermission = true
                    self.errorMessage = granted ? nil : "Accès caméra refusé."
                    if granted { self.configureAndStart() }
                }
            }
        default:
            DispatchQueue.main.async {
                self.authorized = false
                self.checkedPermission = true
                self.errorMessage = "Accès caméra désactivé dans les réglages iOS."
            }
        }
    }

    private func configureAndStart() {
        queue.async { [weak self] in
            guard let self else { return }
            if !self.configured {
                self.session.beginConfiguration()
                if self.session.canSetSessionPreset(.photo) {
                    self.session.sessionPreset = .photo
                }
                if let device = self.cameraDevice(front: self.isFront) ?? self.cameraDevice(front: !self.isFront),
                   let input = try? AVCaptureDeviceInput(device: device),
                   self.session.canAddInput(input) {
                    self.session.addInput(input)
                }
                if self.session.canAddOutput(self.output) {
                    self.session.addOutput(self.output)
                }
                self.session.commitConfiguration()
                self.configured = true
            }
            if !self.session.inputs.isEmpty && !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func flipCamera() {
        let wantFront = !isFront
        DispatchQueue.main.async { self.isFront = wantFront }
        queue.async { [weak self] in
            guard let self, self.configured else { return }
            self.session.beginConfiguration()
            for input in self.session.inputs {
                self.session.removeInput(input)
            }
            if let device = self.cameraDevice(front: wantFront),
               let input = try? AVCaptureDeviceInput(device: device),
               self.session.canAddInput(input) {
                self.session.addInput(input)
            }
            self.session.commitConfiguration()
        }
    }

    func setZoom(_ factor: CGFloat) {
        queue.async { [weak self] in
            guard let self,
                  let input = self.session.inputs.first as? AVCaptureDeviceInput else { return }
            let device = input.device
            let clamped = max(1.0, min(factor, device.activeFormat.videoMaxZoomFactor))
            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = clamped
                device.unlockForConfiguration()
            } catch {
                // ignore zoom lock error safely
            }
        }
    }

    private func cameraDevice(front: Bool) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: front ? .front : .back)
    }

    func capturePhoto(flashMode: AVCaptureDevice.FlashMode, completion: @escaping (UIImage?) -> Void) {
        queue.async { [weak self] in
            guard let self,
                  self.configured,
                  self.session.isRunning,
                  let conn = self.output.connection(with: .video),
                  conn.isEnabled,
                  conn.isActive else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            let settings = AVCapturePhotoSettings()
            if self.output.supportedFlashModes.contains(flashMode) {
                settings.flashMode = flashMode
            } else if self.output.supportedFlashModes.contains(.off) {
                settings.flashMode = .off
            }

            self.pendingCapture = completion
            self.output.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let cb = pendingCapture
        pendingCapture = nil
        guard error == nil, let data = photo.fileDataRepresentation(), let img = UIImage(data: data) else {
            DispatchQueue.main.async { cb?(nil) }
            return
        }
        DispatchQueue.main.async { cb?(img) }
    }
}
