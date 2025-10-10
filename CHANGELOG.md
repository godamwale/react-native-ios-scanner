# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Configurable modal presentation styles (fullScreen, pageSheet, formSheet, etc.)
- PresentationStyle type for TypeScript support

### Changed
- Removed debug print statements for production-ready code

## [1.0.0] - 2025-10-07

### Added
- Initial release of react-native-ios-scanner
- Native iOS barcode and QR code scanner
- Support for multiple barcode types (QR, EAN13, EAN8, Code128, Code39, Code93, PDF417, DataMatrix, UPCE, Interleaved2of5, ITF14)
- Beautiful scanner UI with animated scan line and corner markers
- Pinch-to-zoom functionality
- Haptic feedback on successful scan
- Visual success overlay animation
- Promise-based and event-based APIs
- Camera permission management
- TypeScript support with full type definitions
- Customizable scanner title and cancel button text
- Configurable supported barcode types
- Focused scanning area (70% of screen)
- Continuous autofocus for better scanning
- Error handling for camera unavailable, access denied, and configuration failures

### Features
- **openScanner()** - Promise-based scanner method
- **openScannerWithListeners()** - Event-based scanner method
- **checkCameraPermission()** - Check camera permission status
- **requestCameraPermission()** - Request camera permission
- Full TypeScript definitions
- Comprehensive documentation and examples
- Example app demonstrating all features

### Platform Support
- iOS 11.0+
- React Native 0.60+
