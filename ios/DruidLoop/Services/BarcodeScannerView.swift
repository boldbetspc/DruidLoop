import SwiftUI
import AVFoundation
import Vision

/// Fast native barcode scanner — Vision request on each frame, stop on first hit.
struct BarcodeScannerView: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    var onClose: () -> Void

    func makeUIViewController(context: Context) -> ScannerHostController {
        let vc = ScannerHostController()
        vc.onCode = onCode
        vc.onClose = onClose
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerHostController, context: Context) {}
}

final class ScannerHostController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    var onCode: ((String) -> Void)?
    var onClose: (() -> Void)?

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "druidloop.barcode")
    private var preview: AVCaptureVideoPreviewLayer?
    private var locked = false
    private var lastEmit = Date.distantPast

    private lazy var closeButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "xmark")
        config.baseForegroundColor = .white
        let b = UIButton(configuration: config)
        b.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        return b
    }()

    private lazy var hint: UILabel = {
        let l = UILabel()
        l.text = "Align barcode in the frame"
        l.textColor = UIColor.white.withAlphaComponent(0.85)
        l.font = .systemFont(ofSize: 15, weight: .medium)
        l.textAlignment = .center
        return l
    }()

    private let frameView: UIView = {
        let v = UIView()
        v.layer.borderColor = UIColor(red: 0.42, green: 0.86, blue: 0.62, alpha: 1).cgColor
        v.layer.borderWidth = 2
        v.layer.cornerRadius = 16
        v.backgroundColor = .clear
        return v
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
        layoutChrome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview?.frame = view.bounds
        let w = view.bounds.width * 0.78
        let h = w * 0.45
        frameView.frame = CGRect(
            x: (view.bounds.width - w) / 2,
            y: view.bounds.midY - h / 2 - 20,
            width: w,
            height: h
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        queue.async { [weak self] in
            self?.session.startRunning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        queue.async { [weak self] in
            self?.session.stopRunning()
        }
    }

    private func layoutChrome() {
        view.addSubview(frameView)
        view.addSubview(hint)
        view.addSubview(closeButton)
        hint.translatesAutoresizingMaskIntoConstraints = false
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            hint.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hint.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -36),
        ])
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        try? device.lockForConfiguration()
        if device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusMode = .continuousAutoFocus
        }
        if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
        device.unlockForConfiguration()

        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        guard session.canAddOutput(output) else {
            session.commitConfiguration()
            return
        }
        session.addOutput(output)
        if let conn = output.connection(with: .video), conn.isVideoOrientationSupported {
            conn.videoOrientation = .portrait
        }
        session.commitConfiguration()

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        preview = layer
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard !locked, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let request = VNDetectBarcodesRequest { [weak self] req, _ in
            guard let self, !self.locked else { return }
            let payloads = (req.results as? [VNBarcodeObservation])?
                .compactMap { $0.payloadStringValue?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty } ?? []
            guard let code = payloads.first else { return }
            let now = Date()
            guard now.timeIntervalSince(self.lastEmit) > 0.3 else { return }
            self.lastEmit = now
            self.locked = true
            self.queue.async { self.session.stopRunning() }
            DispatchQueue.main.async {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                self.onCode?(code)
            }
        }
        request.symbologies = [.ean13, .ean8, .upce, .code128, .qr, .itf14, .code39]
        let handler = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .right, options: [:])
        try? handler.perform([request])
    }

    @objc private func closeTapped() {
        onClose?()
    }
}
