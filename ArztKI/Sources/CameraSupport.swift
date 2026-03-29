import SwiftUI
import AVFoundation
import UIKit

final class CameraManager: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()

    @Published var permissionDenied = false
    @Published var capturedImage: UIImage?

    private let output = AVCapturePhotoOutput()
    private var videoInput: AVCaptureDeviceInput?
    private let queue = DispatchQueue(label: "arztki.camera.queue")
    private var currentPosition: AVCaptureDevice.Position = .back

    override init() {
        super.init()
        configureAuthorizationAndSession()
    }

    func start() {
        queue.async {
            guard !self.session.isRunning, !self.permissionDenied else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        queue.async {
            guard self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    func switchCamera() {
        currentPosition = currentPosition == .back ? .front : .back
        queue.async {
            self.reconfigureInput(position: self.currentPosition)
        }
    }

    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .off
        output.capturePhoto(with: settings, delegate: self)
    }

    func retake() {
        capturedImage = nil
        start()
    }

    func retakes() {
        retake()
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            return
        }

        DispatchQueue.main.async {
            self.capturedImage = image
            Experience.capture()
        }
        stop()
    }

    private func configureAuthorizationAndSession() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            queue.async { self.configureSession() }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.permissionDenied = !granted
                }
                if granted {
                    self.queue.async { self.configureSession() }
                }
            }
        default:
            permissionDenied = true
        }
    }

    private func configureSession() {
        guard videoInput == nil else { return }

        session.beginConfiguration()
        session.sessionPreset = .photo

        defer {
            session.commitConfiguration()
        }

        guard let device = bestDevice(for: currentPosition),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            DispatchQueue.main.async { self.permissionDenied = true }
            return
        }

        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        session.addInput(input)
        videoInput = input
    }

    private func reconfigureInput(position: AVCaptureDevice.Position) {
        guard let currentInput = videoInput else {
            configureSession()
            return
        }

        session.beginConfiguration()
        session.removeInput(currentInput)

        defer {
            session.commitConfiguration()
        }

        guard let device = bestDevice(for: position),
              let newInput = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(newInput) else {
            if session.canAddInput(currentInput) {
                session.addInput(currentInput)
            }
            return
        }

        session.addInput(newInput)
        videoInput = newInput
    }

    private func bestDevice(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }
}

final class PreviewUIView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        uiView.previewLayer.session = session
    }
}
