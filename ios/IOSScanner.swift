import Foundation
import AVFoundation
import React

@objc(IOSScanner)
class IOSScanner: RCTEventEmitter {
    
    private var currentResolve: RCTPromiseResolveBlock?
    private var currentReject: RCTPromiseRejectBlock?
    private var useEvents: Bool = false
    
    override static func requiresMainQueueSetup() -> Bool {
        return true
    }
    
    override func supportedEvents() -> [String]! {
        return ["onScanSuccess", "onScanCancel", "onScanError", "onScannerDismissed"]
    }
    
    @objc
    func openScanner(_ config: NSDictionary, resolver resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        DispatchQueue.main.async { [weak self] in
            self?.useEvents = false
            self?.currentResolve = resolve
            self?.currentReject = reject
            self?.presentScanner(config: config)
        }
    }
    
    @objc
    func openScannerWithEvents(_ config: NSDictionary) {
        DispatchQueue.main.async { [weak self] in
            self?.useEvents = true
            self?.currentResolve = nil
            self?.currentReject = nil
            self?.presentScanner(config: config)
        }
    }
    
    @objc
    func checkCameraPermission(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        resolve(status == .authorized)
    }
    
    @objc
    func requestCameraPermission(_ resolve: @escaping RCTPromiseResolveBlock, rejecter reject: @escaping RCTPromiseRejectBlock) {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            resolve(granted)
        }
    }
    
    private func presentScanner(config: NSDictionary) {
        guard let rootViewController = topMostViewController() else {
            if let reject = currentReject {
                reject("NO_ROOT_VC", "Could not find root view controller to present scanner", nil)
                currentResolve = nil
                currentReject = nil
            }
            return
        }
        
        let scanner = IOSScannerViewController()
        scanner.delegate = self
        
        // Configure presentation style
        if let presentationStyle = config["presentationStyle"] as? String {
            scanner.modalPresentationStyle = modalPresentationStyle(from: presentationStyle)
        } else {
            scanner.modalPresentationStyle = .fullScreen
        }
        
        // Configure supported code types
        if let codeTypesArray = config["supportedCodeTypes"] as? [String] {
            var supportedTypes: [AVMetadataObject.ObjectType] = []
            
            for typeString in codeTypesArray {
                if let type = metadataObjectType(from: typeString) {
                    supportedTypes.append(type)
                }
            }
            
            if !supportedTypes.isEmpty {
                scanner.supportedCodeTypes = supportedTypes
            }
        }
        
        // Configure title
        if let title = config["title"] as? String {
            scanner.scannerTitle = title
        }
        
        // Configure cancel button text
        if let cancelButtonText = config["cancelButtonText"] as? String {
            scanner.cancelButtonText = cancelButtonText
        }
        
        rootViewController.present(scanner, animated: true)
    }
    
    private func metadataObjectType(from typeString: String) -> AVMetadataObject.ObjectType? {
        let typeMap: [String: AVMetadataObject.ObjectType] = [
            "org.iso.QRCode": .qr,
            "org.gs1.EAN-13": .ean13,
            "org.gs1.EAN-8": .ean8,
            "org.iso.Code128": .code128,
            "org.iso.Code39": .code39,
            "org.iso.Code93": .code93,
            "org.iso.PDF417": .pdf417,
            "org.iso.DataMatrix": .dataMatrix,
            "org.gs1.UPC-E": .upce,
            "org.iso.Interleaved2of5": .interleaved2of5,
            "org.gs1.ITF14": .itf14
        ]
        
        return typeMap[typeString]
    }
    
    private func modalPresentationStyle(from styleString: String) -> UIModalPresentationStyle {
        switch styleString.lowercased() {
        case "fullscreen":
            return .fullScreen
        case "pagesheet":
            return .pageSheet
        case "formsheet":
            return .formSheet
        case "overfullscreen":
            return .overFullScreen
        case "overcurrentcontext":
            return .overCurrentContext
        case "popover":
            return .popover
        case "automatic":
            if #available(iOS 13.0, *) {
                return .automatic
            } else {
                return .fullScreen
            }
        default:
            return .fullScreen
        }
    }
    
    private func topMostViewController() -> UIViewController? {
        var topController: UIViewController?
        
        // Try to get the key window from scenes (iOS 13+)
        if #available(iOS 13.0, *) {
            let connectedScenes = UIApplication.shared.connectedScenes
            for scene in connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    for window in windowScene.windows {
                        if window.isKeyWindow {
                            topController = window.rootViewController
                            break
                        }
                    }
                    if topController != nil { break }
                }
            }
        }
        
        // Fallback to deprecated method for older iOS versions
        if topController == nil {
            if let keyWindow = UIApplication.shared.keyWindow {
                topController = keyWindow.rootViewController
            } else if let window = UIApplication.shared.windows.first {
                topController = window.rootViewController
            }
        }
        
        // Traverse to find the topmost presented view controller
        while let presentedViewController = topController?.presentedViewController {
            topController = presentedViewController
        }
        
        // Handle navigation controller
        if let navigationController = topController as? UINavigationController {
            topController = navigationController.visibleViewController
        }
        
        // Handle tab bar controller
        if let tabBarController = topController as? UITabBarController {
            topController = tabBarController.selectedViewController
            
            // Check if the selected view controller is a navigation controller
            if let navigationController = topController as? UINavigationController {
                topController = navigationController.visibleViewController
            }
        }
        
        return topController
    }
}

// MARK: - IOSScannerDelegate
extension IOSScanner: IOSScannerDelegate {
    func scannerDidScannedCode(_ scanner: IOSScannerViewController, code: String, type: AVMetadataObject.ObjectType) {
        let result: [String: Any] = [
            "code": code,
            "type": type.rawValue
        ]
        
        if useEvents {
            sendEvent(withName: "onScanSuccess", body: result)
            sendEvent(withName: "onScannerDismissed", body: [:])
        } else if let resolve = currentResolve {
            resolve(result)
            currentResolve = nil
            currentReject = nil
        }
    }
    
    func scannerDidCancel(_ scanner: IOSScannerViewController) {
        if useEvents {
            sendEvent(withName: "onScanCancel", body: [:])
            sendEvent(withName: "onScannerDismissed", body: [:])
        } else if let reject = currentReject {
            reject("userCancelled", "User cancelled the scanner", nil)
            currentResolve = nil
            currentReject = nil
        }
    }
    
    func scannerDidFail(_ scanner: IOSScannerViewController, error: IOSScannerError) {
        let errorCode: String
        let errorMessage: String
        
        switch error {
        case .cameraUnavailable:
            errorCode = "cameraUnavailable"
            errorMessage = "Camera is not available on this device"
        case .cameraAccessDenied:
            errorCode = "cameraAccessDenied"
            errorMessage = "Camera access denied. Please enable camera access in Settings."
        case .cameraConfigurationFailed:
            errorCode = "cameraConfigurationFailed"
            errorMessage = "Failed to configure camera for scanning"
        case .captureSessionSetupFailed:
            errorCode = "captureSessionSetupFailed"
            errorMessage = "Failed to setup camera capture session"
        }
        
        if useEvents {
            sendEvent(withName: "onScanError", body: ["code": errorCode, "message": errorMessage])
            sendEvent(withName: "onScannerDismissed", body: [:])
        } else if let reject = currentReject {
            reject(errorCode, errorMessage, nil)
            currentResolve = nil
            currentReject = nil
        }
    }
}
