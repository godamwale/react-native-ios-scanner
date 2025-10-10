import { NativeModules, NativeEventEmitter, Platform } from 'react-native';

const LINKING_ERROR =
  "The package 'react-native-ios-scanner' doesn't seem to be linked. Make sure: \n\n" +
  Platform.select({
    ios: "- Run 'pod install' in the ios directory\n",
    default: '',
  }) +
  '- You rebuilt the app after installing the package\n' +
  '- You are running on iOS (this package is iOS-only)\n';

const IOSScanner = NativeModules.IOSScanner
  ? NativeModules.IOSScanner
  : new Proxy(
      {},
      {
        get() {
          throw new Error(LINKING_ERROR);
        },
      }
    );

const eventEmitter = new NativeEventEmitter(IOSScanner);

/**
 * Supported barcode types
 */
export enum BarcodeType {
  QR = 'org.iso.QRCode',
  EAN13 = 'org.gs1.EAN-13',
  EAN8 = 'org.gs1.EAN-8',
  CODE128 = 'org.iso.Code128',
  CODE39 = 'org.iso.Code39',
  CODE93 = 'org.iso.Code93',
  PDF417 = 'org.iso.PDF417',
  DataMatrix = 'org.iso.DataMatrix',
  UPCE = 'org.gs1.UPC-E',
  Interleaved2of5 = 'org.iso.Interleaved2of5',
  ITF14 = 'org.gs1.ITF14',
}

/**
 * Modal presentation styles
 */
export type PresentationStyle =
  | 'fullScreen'
  | 'pageSheet'
  | 'formSheet'
  | 'overFullScreen'
  | 'overCurrentContext'
  | 'popover'
  | 'automatic';

/**
 * Scanner configuration options
 */
export interface ScannerConfig {
  /**
   * Array of supported barcode types to scan
   * Default: All types
   */
  supportedCodeTypes?: BarcodeType[];

  /**
   * Title text displayed at the top of the scanner
   * Default: "Scanner"
   */
  title?: string;

  /**
   * Cancel button text
   * Default: "Cancel"
   */
  cancelButtonText?: string;

  /**
   * Modal presentation style
   * Default: "fullScreen"
   */
  presentationStyle?: PresentationStyle;
}

/**
 * Scanned code result
 */
export interface ScanResult {
  /**
   * The scanned code string
   */
  code: string;

  /**
   * The type of barcode that was scanned
   */
  type: string;
}

/**
 * Scanner error types
 */
export enum ScannerError {
  CAMERA_UNAVAILABLE = 'cameraUnavailable',
  CAMERA_ACCESS_DENIED = 'cameraAccessDenied',
  CAMERA_CONFIGURATION_FAILED = 'cameraConfigurationFailed',
  CAPTURE_SESSION_SETUP_FAILED = 'captureSessionSetupFailed',
  USER_CANCELLED = 'userCancelled',
  PLATFORM_NOT_SUPPORTED = 'platformNotSupported',
}

/**
 * Scanner event listeners
 */
export interface ScannerEventListeners {
  /**
   * Called when a code is successfully scanned
   */
  onScan?: (result: ScanResult) => void;

  /**
   * Called when the user cancels the scanner
   */
  onCancel?: () => void;

  /**
   * Called when an error occurs
   */
  onError?: (error: { code: ScannerError; message: string }) => void;
}

/**
 * Opens the iOS scanner
 * @param config Scanner configuration options
 * @returns Promise that resolves with the scanned result or rejects with an error
 */
export function openScanner(config?: ScannerConfig): Promise<ScanResult> {
  if (Platform.OS !== 'ios') {
    return Promise.reject({
      code: ScannerError.PLATFORM_NOT_SUPPORTED,
      message: 'This scanner is only supported on iOS',
    });
  }

  return IOSScanner.openScanner(config || {});
}

/**
 * Opens the iOS scanner with event listeners
 * @param config Scanner configuration options
 * @param listeners Event listeners for scanner events
 */
export function openScannerWithListeners(
  config?: ScannerConfig,
  listeners?: ScannerEventListeners
): void {
  if (Platform.OS !== 'ios') {
    listeners?.onError?.({
      code: ScannerError.PLATFORM_NOT_SUPPORTED,
      message: 'This scanner is only supported on iOS',
    });
    return;
  }

  // Set up event listeners
  const subscriptions: any[] = [];

  if (listeners?.onScan) {
    const subscription = eventEmitter.addListener(
      'onScanSuccess',
      listeners.onScan
    );
    subscriptions.push(subscription);
  }

  if (listeners?.onCancel) {
    const subscription = eventEmitter.addListener(
      'onScanCancel',
      listeners.onCancel
    );
    subscriptions.push(subscription);
  }

  if (listeners?.onError) {
    const subscription = eventEmitter.addListener(
      'onScanError',
      listeners.onError
    );
    subscriptions.push(subscription);
  }

  // Clean up listeners when scanner closes
  const cleanupSubscription = eventEmitter.addListener(
    'onScannerDismissed',
    () => {
      subscriptions.forEach((sub) => sub.remove());
      cleanupSubscription.remove();
    }
  );

  // Open the scanner
  IOSScanner.openScannerWithEvents(config || {});
}

/**
 * Check if camera permission is granted
 * @returns Promise that resolves with true if permission is granted, false otherwise
 */
export function checkCameraPermission(): Promise<boolean> {
  if (Platform.OS !== 'ios') {
    return Promise.resolve(false);
  }
  return IOSScanner.checkCameraPermission();
}

/**
 * Request camera permission
 * @returns Promise that resolves with true if permission is granted, false otherwise
 */
export function requestCameraPermission(): Promise<boolean> {
  if (Platform.OS !== 'ios') {
    return Promise.resolve(false);
  }
  return IOSScanner.requestCameraPermission();
}

export default {
  openScanner,
  openScannerWithListeners,
  checkCameraPermission,
  requestCameraPermission,
  BarcodeType,
  ScannerError,
};
