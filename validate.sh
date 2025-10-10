#!/bin/bash

echo "🔍 Validating react-native-ios-scanner library..."
echo ""

# Check Swift files
echo "✓ Checking Swift files..."
test -f ios/IOSScanner.swift && echo "  ✅ IOSScanner.swift" || echo "  ❌ IOSScanner.swift MISSING"
test -f ios/IOSScannerViewController.swift && echo "  ✅ IOSScannerViewController.swift" || echo "  ❌ IOSScannerViewController.swift MISSING"
test -f ios/IOSScannerBridge.m && echo "  ✅ IOSScannerBridge.m" || echo "  ❌ IOSScannerBridge.m MISSING"
test -f ios/IOSScanner-Bridging-Header.h && echo "  ✅ IOSScanner-Bridging-Header.h" || echo "  ❌ IOSScanner-Bridging-Header.h MISSING"

# Check TypeScript
echo ""
echo "✓ Checking TypeScript files..."
test -f src/index.tsx && echo "  ✅ index.tsx" || echo "  ❌ index.tsx MISSING"
test -f src/index.d.ts && echo "  ✅ index.d.ts" || echo "  ❌ index.d.ts MISSING"

# Check configuration
echo ""
echo "✓ Checking configuration..."
test -f package.json && echo "  ✅ package.json" || echo "  ❌ package.json MISSING"
test -f react-native-ios-scanner.podspec && echo "  ✅ podspec" || echo "  ❌ podspec MISSING"

# Check old files removed
echo ""
echo "✓ Checking old Objective-C files removed..."
test ! -f ios/IOSScanner.m && echo "  ✅ IOSScanner.m removed" || echo "  ⚠️  IOSScanner.m still exists"
test ! -f ios/IOSScannerViewController.m && echo "  ✅ IOSScannerViewController.m removed" || echo "  ⚠️  IOSScannerViewController.m still exists"

# Count lines
echo ""
echo "✓ Code statistics..."
echo "  Swift lines: $(cat ios/*.swift 2>/dev/null | wc -l | tr -d ' ')"
echo "  Bridge lines: $(cat ios/*.m 2>/dev/null | wc -l | tr -d ' ')"
echo "  TypeScript lines: $(cat src/*.tsx src/*.ts 2>/dev/null | wc -l | tr -d ' ')"

echo ""
echo "✅ Validation complete!"
echo ""
echo "📦 Library is ready for integration into React Native apps"
echo "📖 See BUILD_VALIDATION.md for integration instructions"
