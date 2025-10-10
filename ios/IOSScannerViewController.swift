import UIKit
import AVFoundation

enum IOSScannerError: Int {
    case cameraUnavailable = 0
    case cameraAccessDenied = 1
    case cameraConfigurationFailed = 2
    case captureSessionSetupFailed = 3
}

protocol IOSScannerDelegate: AnyObject {
    func scannerDidScannedCode(_ scanner: IOSScannerViewController, code: String, type: AVMetadataObject.ObjectType)
    func scannerDidCancel(_ scanner: IOSScannerViewController)
    func scannerDidFail(_ scanner: IOSScannerViewController, error: IOSScannerError)
}

class IOSScannerViewController: UIViewController {

    // MARK: - Properties
    weak var delegate: IOSScannerDelegate?
    var isScanning: Bool = true
    var currentZoomFactor: CGFloat = 1.0
    var supportedCodeTypes: [AVMetadataObject.ObjectType] = [
        .qr,
        .ean13,
        .ean8,
        .code128,
        .code39,
        .code93,
        .pdf417,
        .dataMatrix,
        .upce,
        .interleaved2of5,
        .itf14
    ]
    var scannerTitle: String = "Scanner"
    var cancelButtonText: String = "Cancel"

    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var scanningAreaRect: CGRect = .zero
    private var overlayView: UIView?
    private var scanLineView: UIView?
    private var videoCaptureDevice: AVCaptureDevice?
    private var maxZoomFactor: CGFloat = 5.0

    private lazy var cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(cancelButtonText, for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 16)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)
        return button
    }()

    private lazy var zoomLabel: UILabel = {
        let label = UILabel()
        label.text = "1.0x"
        label.textColor = .white
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        label.textAlignment = .center
        label.layer.cornerRadius = 8
        label.clipsToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        label.alpha = 0
        return label
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.text = scannerTitle
        label.textColor = .white
        label.font = .boldSystemFont(ofSize: 18)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        print("[IOSScannerViewController] viewDidLoad called")
        view.backgroundColor = .black
        print("[IOSScannerViewController] Checking camera permissions")
        checkCameraPermissions()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        startScanning()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopScanning()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.layer.bounds

        // Update scanning area after preview layer frame is set
        updateScanningArea()
        updateOverlayAndScanLine()
    }

    // MARK: - Setup Methods
    private func checkCameraPermissions() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        print("[IOSScannerViewController] Camera permission status: \(status.rawValue)")

        switch status {
        case .authorized:
            print("[IOSScannerViewController] Camera authorized, setting up capture session")
            setupCaptureSession()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.setupCaptureSession()
                    } else {
                        self?.handleError(.cameraAccessDenied)
                    }
                }
            }

        case .denied, .restricted:
            handleError(.cameraAccessDenied)

        @unknown default:
            handleError(.cameraAccessDenied)
        }
    }

    private func setupCaptureSession() {
        guard let device = AVCaptureDevice.default(for: .video) else {
            handleError(.cameraUnavailable)
            return
        }

        videoCaptureDevice = device
        maxZoomFactor = min(device.activeFormat.videoMaxZoomFactor, 10.0)

        let captureSession = AVCaptureSession()

        do {
            let videoInput = try AVCaptureDeviceInput(device: device)

            guard captureSession.canAddInput(videoInput) else {
                handleError(.captureSessionSetupFailed)
                return
            }

            captureSession.addInput(videoInput)

            // Configure camera for better barcode scanning
            try device.lockForConfiguration()
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isAutoFocusRangeRestrictionSupported {
                device.autoFocusRangeRestriction = .near
            }
            device.unlockForConfiguration()

            // Configure metadata output
            let metadataOutput = AVCaptureMetadataOutput()

            guard captureSession.canAddOutput(metadataOutput) else {
                handleError(.captureSessionSetupFailed)
                return
            }

            captureSession.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            metadataOutput.metadataObjectTypes = supportedCodeTypes

            self.captureSession = captureSession

            // Setup preview layer
            let previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
            previewLayer.frame = view.layer.bounds
            previewLayer.videoGravity = .resizeAspectFill
            view.layer.addSublayer(previewLayer)
            self.previewLayer = previewLayer

            // Setup UI elements
            setupUI()

            // Setup pinch gesture for zoom
            setupPinchGesture()

            // Update scanning area
            DispatchQueue.main.async { [weak self] in
                self?.updateScanningArea()
            }

        } catch {
            handleError(.captureSessionSetupFailed)
        }
    }

    private func setupUI() {
        // Add title label
        view.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])

        // Add cancel button
        view.addSubview(cancelButton)
        NSLayoutConstraint.activate([
            cancelButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            cancelButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            cancelButton.widthAnchor.constraint(equalToConstant: 80),
            cancelButton.heightAnchor.constraint(equalToConstant: 36)
        ])

        // Add zoom label
        view.addSubview(zoomLabel)
        NSLayoutConstraint.activate([
            zoomLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            zoomLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            zoomLabel.widthAnchor.constraint(equalToConstant: 60),
            zoomLabel.heightAnchor.constraint(equalToConstant: 32)
        ])

        // Create overlay with cutout
        createOverlayView()

        // Create scanning line
        createScanLineView()
    }

    private func createOverlayView() {
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        overlay.isUserInteractionEnabled = false
        view.addSubview(overlay)
        overlayView = overlay
    }

    private func createScanLineView() {
        let scanLine = UIView()
        scanLine.backgroundColor = UIColor.blue.withAlphaComponent(0.5)
        scanLine.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scanLine)
        scanLineView = scanLine
    }

    private func updateOverlayAndScanLine() {
        guard let overlayView = overlayView else { return }

        // Remove existing sublayers
        overlayView.layer.sublayers?.forEach { $0.removeFromSuperlayer() }

        // Calculate cutout rect (70% of screen)
        let rectSize = view.bounds.width * 0.7
        let cutoutRect = CGRect(
            x: (view.bounds.width - rectSize) / 2,
            y: (view.bounds.height - rectSize) / 2,
            width: rectSize,
            height: rectSize
        )

        // Create overlay with cutout
        let overlayPath = UIBezierPath(rect: view.bounds)
        let cutoutPath = UIBezierPath(rect: cutoutRect)
        overlayPath.append(cutoutPath)
        overlayPath.usesEvenOddFillRule = true

        let overlayLayer = CAShapeLayer()
        overlayLayer.path = overlayPath.cgPath
        overlayLayer.fillRule = .evenOdd
        overlayLayer.fillColor = UIColor.black.withAlphaComponent(0.5).cgColor
        overlayView.layer.addSublayer(overlayLayer)

        // Add corner markers
        addCornerMarkers(to: overlayView, cutoutRect: cutoutRect)

        // Update scan line
        updateScanLineAnimation(in: cutoutRect)
    }

    private func addCornerMarkers(to view: UIView, cutoutRect: CGRect) {
        let cornerLength: CGFloat = 30
        let cornerWidth: CGFloat = 3
        let cornerColor = UIColor.blue

        let corners: [(CGFloat, CGFloat, String)] = [
            (cutoutRect.minX, cutoutRect.minY, "topLeft"),
            (cutoutRect.maxX, cutoutRect.minY, "topRight"),
            (cutoutRect.minX, cutoutRect.maxY, "bottomLeft"),
            (cutoutRect.maxX, cutoutRect.maxY, "bottomRight")
        ]

        for (x, y, position) in corners {
            // Horizontal line
            let hLine = UIBezierPath()
            hLine.move(to: CGPoint(x: x, y: y))
            if position.contains("Left") {
                hLine.addLine(to: CGPoint(x: x + cornerLength, y: y))
            } else {
                hLine.addLine(to: CGPoint(x: x - cornerLength, y: y))
            }

            let hLineLayer = CAShapeLayer()
            hLineLayer.path = hLine.cgPath
            hLineLayer.strokeColor = cornerColor.cgColor
            hLineLayer.lineWidth = cornerWidth
            hLineLayer.lineCap = .round
            view.layer.addSublayer(hLineLayer)

            // Vertical line
            let vLine = UIBezierPath()
            vLine.move(to: CGPoint(x: x, y: y))
            if position.contains("top") {
                vLine.addLine(to: CGPoint(x: x, y: y + cornerLength))
            } else {
                vLine.addLine(to: CGPoint(x: x, y: y - cornerLength))
            }

            let vLineLayer = CAShapeLayer()
            vLineLayer.path = vLine.cgPath
            vLineLayer.strokeColor = cornerColor.cgColor
            vLineLayer.lineWidth = cornerWidth
            vLineLayer.lineCap = .round
            view.layer.addSublayer(vLineLayer)
        }
    }

    private func updateScanLineAnimation(in rect: CGRect) {
        guard let scanLineView = scanLineView else { return }

        // Stop existing animation
        scanLineView.layer.removeAllAnimations()

        // Update scan line size and position
        scanLineView.frame = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 2)

        // Create animation
        let animation = CABasicAnimation(keyPath: "position.y")
        animation.fromValue = rect.minY
        animation.toValue = rect.maxY
        animation.duration = 2.0
        animation.repeatCount = .infinity
        animation.autoreverses = true
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)

        scanLineView.layer.add(animation, forKey: "scanLineAnimation")
    }

    private func updateScanningArea() {
        guard let captureSession = captureSession,
              let previewLayer = previewLayer else {
            print("[IOSScannerViewController] ⚠️ updateScanningArea: captureSession or previewLayer is nil")
            return
        }

        guard let output = captureSession.outputs.first(where: { $0 is AVCaptureMetadataOutput }) as? AVCaptureMetadataOutput else {
            print("[IOSScannerViewController] ⚠️ updateScanningArea: No metadata output found")
            return
        }

        NSLog("[IOSScannerViewController] Preview layer frame: %@", NSCoder.string(for: previewLayer.frame))
        NSLog("[IOSScannerViewController] View bounds: %@", NSCoder.string(for: view.bounds))
        NSLog("[IOSScannerViewController] Screen bounds: %@", NSCoder.string(for: UIScreen.main.bounds))

        // Set scanning area (70% of screen) - MUST use normalized coordinates (0.0-1.0)
        // rectOfInterest uses Vision coordinates: (0,0) is bottom-left
        let scanRect = CGRect(x: 0.15, y: 0.15, width: 0.7, height: 0.7)
        output.rectOfInterest = scanRect

        NSLog("[IOSScannerViewController] scanRect (normalized 0-1): %@", NSCoder.string(for: scanRect))

        // Convert from normalized coordinates to layer coordinates (absolute pixels)
        // This matches the coordinate system of barcodeBounds from transformedMetadataObject
        scanningAreaRect = previewLayer.layerRectConverted(fromMetadataOutputRect: scanRect)

        NSLog("[IOSScannerViewController] ✅ scanningAreaRect (layer pixels): %@", NSCoder.string(for: scanningAreaRect))
        NSLog("[IOSScannerViewController] scanningAreaRect size: width=%.2f, height=%.2f", scanningAreaRect.width, scanningAreaRect.height)
    }

    // MARK: - Scanning Control
    private func startScanning() {
        DispatchQueue.global(qos: .background).async { [weak self] in
            self?.captureSession?.startRunning()
        }
    }

    private func stopScanning() {
        captureSession?.stopRunning()
    }

    // MARK: - Actions
    @objc private func cancelButtonTapped() {
        delegate?.scannerDidCancel(self)
        dismiss(animated: true, completion: nil)
    }

    // MARK: - Zoom Control
    private func setupPinchGesture() {
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinchGesture(_:)))
        view.addGestureRecognizer(pinchGesture)
    }

    @objc private func handlePinchGesture(_ gesture: UIPinchGestureRecognizer) {
        guard let device = videoCaptureDevice else { return }

        switch gesture.state {
        case .began:
            currentZoomFactor = device.videoZoomFactor
            showZoomLabel()

        case .changed:
            var newZoomFactor = currentZoomFactor * gesture.scale
            newZoomFactor = max(1.0, min(newZoomFactor, maxZoomFactor))

            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = newZoomFactor
                device.unlockForConfiguration()
                updateZoomLabel(with: newZoomFactor)
            } catch {
                print("Error adjusting zoom: \(error)")
            }

        case .ended, .cancelled:
            currentZoomFactor = device.videoZoomFactor
            hideZoomLabel()

        default:
            break
        }
    }

    private func showZoomLabel() {
        UIView.animate(withDuration: 0.2) {
            self.zoomLabel.alpha = 1.0
        }
    }

    private func hideZoomLabel() {
        UIView.animate(withDuration: 0.3, delay: 0.5, options: [], animations: {
            self.zoomLabel.alpha = 0
        }, completion: nil)
    }

    private func updateZoomLabel(with zoomFactor: CGFloat) {
        zoomLabel.text = String(format: "%.1fx", zoomFactor)
    }

    // MARK: - Error Handling
    private func handleError(_ error: IOSScannerError) {
        stopScanning()

        let errorMessage: String
        switch error {
        case .cameraUnavailable:
            errorMessage = "Camera is not available on this device"
        case .cameraAccessDenied:
            errorMessage = "Camera access denied. Please enable camera access in Settings."
        case .cameraConfigurationFailed:
            errorMessage = "Failed to configure camera for scanning"
        case .captureSessionSetupFailed:
            errorMessage = "Failed to setup camera capture session"
        }

        let errorLabel = UILabel()
        errorLabel.text = errorMessage
        errorLabel.textAlignment = .center
        errorLabel.textColor = .white
        errorLabel.font = .systemFont(ofSize: 16)
        errorLabel.numberOfLines = 0
        errorLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(errorLabel)
        NSLayoutConstraint.activate([
            errorLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            errorLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            errorLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])

        delegate?.scannerDidFail(self, error: error)
    }

    private func handleSuccessfulScan(code: String, type: AVMetadataObject.ObjectType) {
        stopScanning()
        isScanning = false

        // Show success overlay
        let successOverlay = UIView(frame: view.bounds)
        successOverlay.backgroundColor = UIColor.blue.withAlphaComponent(0.3)
        successOverlay.alpha = 0
        view.addSubview(successOverlay)

        UIView.animate(withDuration: 0.3, animations: {
            successOverlay.alpha = 1
        }) { _ in
            UIView.animate(withDuration: 0.3, delay: 0.2, options: [], animations: {
                successOverlay.alpha = 0
            }) { _ in
                successOverlay.removeFromSuperview()
            }
        }

        // Provide haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        // Notify delegate FIRST
        print("[IOSScannerViewController] Calling delegate with code: \(code), type: \(type.rawValue)")
        delegate?.scannerDidScannedCode(self, code: code, type: type)

        // Dismiss scanner after a delay to ensure React Native bridge has time to process
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            print("[IOSScannerViewController] Dismissing scanner")
            self?.dismiss(animated: true, completion: nil)
        }
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate
extension IOSScannerViewController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard isScanning else { return }

        for metadataObject in metadataObjects {
            guard let readableObject = metadataObject as? AVMetadataMachineReadableCodeObject,
                  let stringValue = readableObject.stringValue,
                  let barcodeObject = previewLayer?.transformedMetadataObject(for: readableObject) else {
                continue
            }

            let barcodeBounds = barcodeObject.bounds

            NSLog("[IOSScannerViewController] 📱 Barcode detected: %@", stringValue)
            NSLog("[IOSScannerViewController] 📐 scanningAreaRect: origin=(%.2f, %.2f), size=(%.2f x %.2f)", 
                  scanningAreaRect.origin.x, scanningAreaRect.origin.y, 
                  scanningAreaRect.size.width, scanningAreaRect.size.height)
            NSLog("[IOSScannerViewController] 📦 barcodeBounds: origin=(%.2f, %.2f), size=(%.2f x %.2f)", 
                  barcodeBounds.origin.x, barcodeBounds.origin.y, 
                  barcodeBounds.size.width, barcodeBounds.size.height)

            // Check if barcode intersects with the scanning area
            if scanningAreaRect.intersects(barcodeBounds) {
                NSLog("[IOSScannerViewController] ✅ INTERSECTS! Scanning code: %@", stringValue)
                handleSuccessfulScan(code: stringValue, type: readableObject.type)
                return
            } else {
                NSLog("[IOSScannerViewController] ❌ No intersection - barcode outside scanning area")
                // Calculate distance between centers for debugging
                let scanCenter = CGPoint(x: scanningAreaRect.midX, y: scanningAreaRect.midY)
                let barcodeCenter = CGPoint(x: barcodeBounds.midX, y: barcodeBounds.midY)
                let distance = sqrt(pow(scanCenter.x - barcodeCenter.x, 2) + pow(scanCenter.y - barcodeCenter.y, 2))
                NSLog("[IOSScannerViewController] 📏 Distance between centers: %.2f pixels", distance)
            }
        }
    }
}
