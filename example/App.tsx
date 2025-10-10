import React, { useState } from 'react';
import {
  SafeAreaView,
  ScrollView,
  View,
  Text,
  TouchableOpacity,
  StyleSheet,
  Alert,
  Platform,
} from 'react-native';
import {
  openScanner,
  openScannerWithListeners,
  checkCameraPermission,
  requestCameraPermission,
  BarcodeType,
  ScanResult,
} from 'react-native-ios-scanner';

const App = () => {
  const [scannedCode, setScannedCode] = useState<string>('');
  const [codeType, setCodeType] = useState<string>('');
  const [scanHistory, setScanHistory] = useState<ScanResult[]>([]);

  const handleBasicScan = async () => {
    if (Platform.OS !== 'ios') {
      Alert.alert('Not Supported', 'This scanner only works on iOS');
      return;
    }

    // Check permission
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
      const result: ScanResult = await openScanner();
      setScannedCode(result.code);
      setCodeType(result.type);
      setScanHistory((prev) => [result, ...prev].slice(0, 10));
      Alert.alert('Success', `Scanned: ${result.code}`);
    } catch (error: any) {
      if (error.code !== 'USER_CANCELLED') {
        Alert.alert('Error', error.message || 'Failed to scan code');
      }
    }
  };

  const handleQROnlyScan = async () => {
    if (Platform.OS !== 'ios') {
      Alert.alert('Not Supported', 'This scanner only works on iOS');
      return;
    }

    try {
      const result = await openScanner({
        title: 'Scan QR Code',
        cancelButtonText: 'Close',
        supportedCodeTypes: [BarcodeType.QR],
      });
      setScannedCode(result.code);
      setCodeType(result.type);
      setScanHistory((prev) => [result, ...prev].slice(0, 10));
      Alert.alert('QR Code Scanned', result.code);
    } catch (error: any) {
      if (error.code !== 'USER_CANCELLED') {
        Alert.alert('Error', error.message || 'Failed to scan QR code');
      }
    }
  };

  const handleBarcodeScan = async () => {
    if (Platform.OS !== 'ios') {
      Alert.alert('Not Supported', 'This scanner only works on iOS');
      return;
    }

    try {
      const result = await openScanner({
        title: 'Scan Product Barcode',
        cancelButtonText: 'Cancel',
        supportedCodeTypes: [
          BarcodeType.EAN13,
          BarcodeType.EAN8,
          BarcodeType.UPCE,
          BarcodeType.CODE128,
        ],
      });
      setScannedCode(result.code);
      setCodeType(result.type);
      setScanHistory((prev) => [result, ...prev].slice(0, 10));
      Alert.alert('Barcode Scanned', `Product: ${result.code}`);
    } catch (error: any) {
      if (error.code !== 'USER_CANCELLED') {
        Alert.alert('Error', error.message || 'Failed to scan barcode');
      }
    }
  };

  const handleEventBasedScan = () => {
    if (Platform.OS !== 'ios') {
      Alert.alert('Not Supported', 'This scanner only works on iOS');
      return;
    }

    openScannerWithListeners(
      {
        title: 'Event-based Scanner',
        cancelButtonText: 'Close',
      },
      {
        onScan: (result) => {
          setScannedCode(result.code);
          setCodeType(result.type);
          setScanHistory((prev) => [result, ...prev].slice(0, 10));
          Alert.alert('Scanned!', `Code: ${result.code}\nType: ${result.type}`);
        },
        onCancel: () => {
          console.log('User cancelled the scan');
        },
        onError: (error) => {
          Alert.alert('Scanner Error', error.message);
        },
      }
    );
  };

  const clearHistory = () => {
    setScanHistory([]);
    setScannedCode('');
    setCodeType('');
  };

  return (
    <SafeAreaView style={styles.container}>
      <ScrollView contentContainerStyle={styles.scrollContent}>
        <Text style={styles.title}>React Native iOS Scanner</Text>
        <Text style={styles.subtitle}>Example App</Text>

        <View style={styles.buttonContainer}>
          <TouchableOpacity style={styles.button} onPress={handleBasicScan}>
            <Text style={styles.buttonText}>Basic Scan (All Types)</Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={[styles.button, styles.buttonSecondary]}
            onPress={handleQROnlyScan}
          >
            <Text style={styles.buttonText}>Scan QR Code Only</Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={[styles.button, styles.buttonSecondary]}
            onPress={handleBarcodeScan}
          >
            <Text style={styles.buttonText}>Scan Product Barcode</Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={[styles.button, styles.buttonTertiary]}
            onPress={handleEventBasedScan}
          >
            <Text style={styles.buttonText}>Event-based Scan</Text>
          </TouchableOpacity>
        </View>

        {scannedCode ? (
          <View style={styles.resultContainer}>
            <Text style={styles.resultTitle}>Last Scanned Code:</Text>
            <View style={styles.resultBox}>
              <Text style={styles.label}>Code:</Text>
              <Text style={styles.code}>{scannedCode}</Text>
              <Text style={styles.label}>Type:</Text>
              <Text style={styles.type}>{codeType}</Text>
            </View>
          </View>
        ) : null}

        {scanHistory.length > 0 ? (
          <View style={styles.historyContainer}>
            <View style={styles.historyHeader}>
              <Text style={styles.historyTitle}>Scan History</Text>
              <TouchableOpacity onPress={clearHistory}>
                <Text style={styles.clearButton}>Clear</Text>
              </TouchableOpacity>
            </View>
            {scanHistory.map((item, index) => (
              <View key={index} style={styles.historyItem}>
                <Text style={styles.historyCode} numberOfLines={1}>
                  {item.code}
                </Text>
                <Text style={styles.historyType}>{item.type}</Text>
              </View>
            ))}
          </View>
        ) : null}

        <View style={styles.infoContainer}>
          <Text style={styles.infoTitle}>Features:</Text>
          <Text style={styles.infoText}>• Pinch to zoom</Text>
          <Text style={styles.infoText}>• Haptic feedback on success</Text>
          <Text style={styles.infoText}>• Beautiful animated UI</Text>
          <Text style={styles.infoText}>• Multiple barcode types</Text>
          <Text style={styles.infoText}>• iOS only support</Text>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#f5f5f5',
  },
  scrollContent: {
    padding: 20,
  },
  title: {
    fontSize: 28,
    fontWeight: 'bold',
    textAlign: 'center',
    marginBottom: 5,
    color: '#333',
  },
  subtitle: {
    fontSize: 16,
    textAlign: 'center',
    marginBottom: 30,
    color: '#666',
  },
  buttonContainer: {
    marginBottom: 20,
  },
  button: {
    backgroundColor: '#007AFF',
    padding: 16,
    borderRadius: 12,
    marginBottom: 12,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.1,
    shadowRadius: 4,
    elevation: 3,
  },
  buttonSecondary: {
    backgroundColor: '#5856D6',
  },
  buttonTertiary: {
    backgroundColor: '#34C759',
  },
  buttonText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  resultContainer: {
    marginBottom: 20,
  },
  resultTitle: {
    fontSize: 18,
    fontWeight: '600',
    marginBottom: 10,
    color: '#333',
  },
  resultBox: {
    backgroundColor: '#fff',
    padding: 16,
    borderRadius: 12,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.1,
    shadowRadius: 2,
    elevation: 2,
  },
  label: {
    fontSize: 12,
    color: '#666',
    marginTop: 8,
    marginBottom: 2,
  },
  code: {
    fontSize: 16,
    fontWeight: '600',
    color: '#333',
  },
  type: {
    fontSize: 14,
    color: '#007AFF',
  },
  historyContainer: {
    marginBottom: 20,
  },
  historyHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 10,
  },
  historyTitle: {
    fontSize: 18,
    fontWeight: '600',
    color: '#333',
  },
  clearButton: {
    color: '#FF3B30',
    fontSize: 14,
    fontWeight: '600',
  },
  historyItem: {
    backgroundColor: '#fff',
    padding: 12,
    borderRadius: 8,
    marginBottom: 8,
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  historyCode: {
    fontSize: 14,
    color: '#333',
    flex: 1,
    marginRight: 10,
  },
  historyType: {
    fontSize: 12,
    color: '#666',
  },
  infoContainer: {
    backgroundColor: '#E8F4FD',
    padding: 16,
    borderRadius: 12,
    marginTop: 10,
  },
  infoTitle: {
    fontSize: 16,
    fontWeight: '600',
    marginBottom: 8,
    color: '#007AFF',
  },
  infoText: {
    fontSize: 14,
    color: '#333',
    marginBottom: 4,
  },
});

export default App;
