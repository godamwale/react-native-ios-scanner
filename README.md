# react-native-ios-scanner

A powerful, production-ready barcode and QR code scanner for React Native iOS applications. This package provides a native iOS scanner with a beautiful UI, pinch-to-zoom functionality, and support for multiple barcode formats.

## Features

- ✅ **iOS Only** - Optimized specifically for iOS devices
- 📷 **Multiple Barcode Types** - Supports QR, EAN13, EAN8, Code128, Code39, Code93, PDF417, DataMatrix, UPCE, Interleaved2of5, and ITF14
- 🎨 **Beautiful UI** - Modern scanner interface with animated scan line and corner markers
- 🔍 **Pinch to Zoom** - Smooth zoom functionality for scanning small or distant codes
- ⚡ **High Performance** - Native implementation for optimal scanning speed
- 🎯 **Focused Scanning Area** - Only scans codes within the designated area
- 🔊 **Haptic Feedback** - Success vibration on successful scan
- 🎭 **Visual Feedback** - Success overlay animation
- 🛡️ **TypeScript Support** - Full TypeScript definitions included
- 🔐 **Permission Handling** - Built-in camera permission management

## Installation

```bash
npm install react-native-ios-scanner
# or
yarn add react-native-ios-scanner
```

### iOS Setup

1. Install pods:

```bash
cd ios && pod install
```

2. Add camera permission to your `Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>We need camera access to scan barcodes and QR codes</string>
```

## Usage

### Basic Usage (Promise-based)

```typescript
import { openScanner, ScanResult } from 'react-native-ios-scanner';

const handleScan = async () => {
  try {
    const result: ScanResult = await openScanner();
    console.log('Scanned code:', result.code);
    console.log('Code type:', result.type);
  } catch (error) {
    console.log('Scan cancelled or failed:', error);
  }
};
```

### Event-based Usage

```typescript
import { openScannerWithListeners, BarcodeType } from 'react-native-ios-scanner';

const handleScanWithEvents = () => {
  openScannerWithListeners(
    {
      title: 'Scan QR Code',
      cancelButtonText: 'Close',
      supportedCodeTypes: [BarcodeType.QR],
    },
    {
      onScan: (result) => {
        console.log('Scanned:', result.code);
      },
      onCancel: () => {
        console.log('User cancelled');
      },
      onError: (error) => {
        console.log('Error:', error.message);
      },
    }
  );
};
```

### Custom Configuration

```typescript
import { openScanner, BarcodeType } from 'react-native-ios-scanner';

const handleCustomScan = async () => {
  try {
    const result = await openScanner({
      title: 'Scan Product Barcode',
      cancelButtonText: 'Cancel',
      presentationStyle: 'pageSheet', // or 'fullScreen', 'formSheet', etc.
      supportedCodeTypes: [
        BarcodeType.EAN13,
        BarcodeType.EAN8,
        BarcodeType.UPCE,
      ],
    });
    console.log('Product code:', result.code);
  } catch (error) {
    console.log('Error:', error);
  }
};
```

### Permission Management

```typescript
import { checkCameraPermission, requestCameraPermission } from 'react-native-ios-scanner';

const checkPermissions = async () => {
  const hasPermission = await checkCameraPermission();
  
  if (!hasPermission) {
    const granted = await requestCameraPermission();
    if (!granted) {
      console.log('Camera permission denied');
      return;
    }
  }
  
  // Open scanner
  const result = await openScanner();
};
```

## API Reference

### `openScanner(config?: ScannerConfig): Promise<ScanResult>`

Opens the scanner and returns a promise that resolves with the scanned result.

**Parameters:**
- `config` (optional): Scanner configuration object

**Returns:** Promise<ScanResult>

**Throws:** Error if user cancels or scanning fails

### `openScannerWithListeners(config?: ScannerConfig, listeners?: ScannerEventListeners): void`

Opens the scanner with event listeners for handling scan results, cancellation, and errors.

**Parameters:**
- `config` (optional): Scanner configuration object
- `listeners` (optional): Event listeners object

### `checkCameraPermission(): Promise<boolean>`

Checks if camera permission is granted.

**Returns:** Promise<boolean> - true if permission is granted

### `requestCameraPermission(): Promise<boolean>`

Requests camera permission from the user.

**Returns:** Promise<boolean> - true if permission is granted

## Types

### `ScannerConfig`

```typescript
interface ScannerConfig {
  supportedCodeTypes?: BarcodeType[];  // Default: All types
  title?: string;                       // Default: "Scanner"
  cancelButtonText?: string;            // Default: "Cancel"
  presentationStyle?: PresentationStyle; // Default: "fullScreen"
}
```

### `PresentationStyle`

```typescript
type PresentationStyle =
  | 'fullScreen'        // Full screen presentation (default)
  | 'pageSheet'         // Page sheet presentation (iOS 13+ default)
  | 'formSheet'         // Form sheet presentation
  | 'overFullScreen'    // Full screen overlay
  | 'overCurrentContext' // Overlay on current context
  | 'popover'           // Popover presentation
  | 'automatic';        // Automatic style (iOS 13+)
```

### `ScanResult`

```typescript
interface ScanResult {
  code: string;      // The scanned code string
  type: string;      // The barcode type
}
```

### `ScannerEventListeners`

```typescript
interface ScannerEventListeners {
  onScan?: (result: ScanResult) => void;
  onCancel?: () => void;
  onError?: (error: { code: ScannerError; message: string }) => void;
}
```

### `BarcodeType`

```typescript
enum BarcodeType {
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
```

### `ScannerError`

```typescript
enum ScannerError {
  CAMERA_UNAVAILABLE = 'cameraUnavailable',
  CAMERA_ACCESS_DENIED = 'cameraAccessDenied',
  CAMERA_CONFIGURATION_FAILED = 'cameraConfigurationFailed',
  CAPTURE_SESSION_SETUP_FAILED = 'captureSessionSetupFailed',
  USER_CANCELLED = 'userCancelled',
  PLATFORM_NOT_SUPPORTED = 'platformNotSupported',
}
```

## Complete Example

```typescript
import React, { useState } from 'react';
import { View, Text, Button, StyleSheet, Alert } from 'react-native';
import {
  openScanner,
  checkCameraPermission,
  requestCameraPermission,
  BarcodeType,
  ScanResult,
} from 'react-native-ios-scanner';

const App = () => {
  const [scannedCode, setScannedCode] = useState<string>('');
  const [codeType, setCodeType] = useState<string>('');

  const handleScan = async () => {
    // Check permission first
    const hasPermission = await checkCameraPermission();
    
    if (!hasPermission) {
      const granted = await requestCameraPermission();
      if (!granted) {
        Alert.alert(
          'Permission Required',
          'Camera permission is required to scan codes'
        );
        return;
      }
    }

    try {
      const result: ScanResult = await openScanner({
        title: 'Scan Code',
        cancelButtonText: 'Cancel',
        supportedCodeTypes: [
          BarcodeType.QR,
          BarcodeType.EAN13,
          BarcodeType.CODE128,
        ],
      });

      setScannedCode(result.code);
      setCodeType(result.type);
      
      Alert.alert('Success', `Scanned: ${result.code}`);
    } catch (error: any) {
      if (error.code !== 'USER_CANCELLED') {
        Alert.alert('Error', error.message || 'Failed to scan code');
      }
    }
  };

  return (
    <View style={styles.container}>
      <Text style={styles.title}>React Native iOS Scanner</Text>
      
      <Button title="Open Scanner" onPress={handleScan} />
      
      {scannedCode ? (
        <View style={styles.resultContainer}>
          <Text style={styles.label}>Scanned Code:</Text>
          <Text style={styles.code}>{scannedCode}</Text>
          <Text style={styles.label}>Type:</Text>
          <Text style={styles.type}>{codeType}</Text>
        </View>
      ) : null}
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    padding: 20,
  },
  title: {
    fontSize: 24,
    fontWeight: 'bold',
    marginBottom: 30,
  },
  resultContainer: {
    marginTop: 30,
    padding: 20,
    backgroundColor: '#f0f0f0',
    borderRadius: 10,
    width: '100%',
  },
  label: {
    fontSize: 14,
    color: '#666',
    marginTop: 10,
  },
  code: {
    fontSize: 18,
    fontWeight: 'bold',
    marginTop: 5,
  },
  type: {
    fontSize: 16,
    marginTop: 5,
  },
});

export default App;
```

## Platform Support

- ✅ iOS 11.0+
- ❌ Android (Not supported - iOS only package)

## Requirements

- React Native >= 0.60
- iOS >= 11.0
- Xcode >= 12.0

## Troubleshooting

### Scanner not opening

1. Make sure you've run `pod install` in the ios directory
2. Rebuild your app after installing the package
3. Check that camera permission is added to Info.plist

### Camera permission issues

Make sure you've added the `NSCameraUsageDescription` key to your `Info.plist` file.

### Build errors

If you encounter build errors:
1. Clean your build folder: `cd ios && xcodebuild clean`
2. Remove Pods and reinstall: `cd ios && rm -rf Pods && pod install`
3. Clear React Native cache: `npx react-native start --reset-cache`

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT

## Credits

Based on the iOS scanner implementation from [iOSScanner](https://github.com/pt-nakul-sharma/iOSScanner).

## Author

Nakul Sharma

## Support

For issues and feature requests, please visit [GitHub Issues](https://github.com/godamwale/react-native-ios-scanner/issues).
