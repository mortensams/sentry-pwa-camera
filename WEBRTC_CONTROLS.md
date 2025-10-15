# WebRTC Camera Controls - Available API Features

## Overview

The WebRTC `MediaStreamTrack` API provides extensive camera controls through the `applyConstraints()` method. Here's a comprehensive list of what's available.

## Video Constraints & Controls

### 📐 Basic Video Properties

```javascript
{
  width: { ideal: 1920, min: 640, max: 3840 },
  height: { ideal: 1080, min: 480, max: 2160 },
  aspectRatio: { ideal: 16/9 },
  frameRate: { ideal: 30, min: 15, max: 60 },
  resizeMode: 'none' | 'crop-and-scale',
  facingMode: 'user' | 'environment' | 'left' | 'right'
}
```

### 🔍 Zoom & Focus Controls

**Zoom:**
```javascript
{
  zoom: 2.0  // Optical zoom level (device-dependent)
}
```
- Usually ranges from 1.0 to 3.0+ on mobile devices
- Better quality than digital zoom (what we're using)

**Focus:**
```javascript
{
  focusMode: 'none' | 'manual' | 'single-shot' | 'continuous',
  focusDistance: 0.5,  // 0 (near) to 1 (far)
  pointsOfInterest: [{x: 0.5, y: 0.5}]  // Tap-to-focus coordinates
}
```

### 💡 Exposure Controls

```javascript
{
  exposureMode: 'none' | 'manual' | 'single-shot' | 'continuous',
  exposureCompensation: 0,  // EV adjustment (-3 to +3 typically)
  exposureTime: 100,  // Shutter speed in 100μs units
  iso: 400  // ISO sensitivity (100, 200, 400, 800, 1600, etc.)
}
```

### 🌡️ White Balance

```javascript
{
  whiteBalanceMode: 'none' | 'manual' | 'single-shot' | 'continuous',
  colorTemperature: 5500  // Kelvin (2500-8000 typically)
}
```

### 🎨 Image Enhancement

```javascript
{
  brightness: 0,      // -1.0 to +1.0
  contrast: 0,        // -1.0 to +1.0
  saturation: 0,      // -1.0 to +1.0
  sharpness: 0,       // -1.0 to +1.0
  hue: 0             // -180 to +180 degrees
}
```

### 🔦 Flash/Torch

```javascript
{
  torch: true | false  // Flashlight on/off (rear cameras)
}
```

### 📹 Advanced Camera Controls

**Pan/Tilt (PTZ cameras):**
```javascript
{
  pan: 0,   // -180 to +180 degrees
  tilt: 0   // -90 to +90 degrees
}
```

**Noise Reduction:**
```javascript
{
  noiseSuppression: true | false
}
```

## How to Use

### 1. Check Capabilities

```dart
Future<Map<String, dynamic>> getCameraCapabilities() async {
  final videoTrack = localStream!.getVideoTracks().first;

  // Note: getCapabilities() might not be available in flutter_webrtc
  // You'll need to use web interop
  final capabilities = await videoTrack.getCapabilities();

  return {
    'zoom': capabilities['zoom'],
    'torch': capabilities['torch'],
    'focusMode': capabilities['focusMode'],
    'exposureMode': capabilities['exposureMode'],
    // etc.
  };
}
```

### 2. Apply Constraints

```dart
Future<void> applyControl(String control, dynamic value) async {
  final videoTrack = localStream!.getVideoTracks().first;

  try {
    await videoTrack.applyConstraints({
      'advanced': [
        {control: value}
      ]
    });
  } catch (e) {
    print('$control not supported: $e');
  }
}
```

### 3. Example Implementations

#### Exposure Compensation
```dart
double _exposureCompensation = 0.0;

Future<void> _setExposure(double value) async {
  await applyControl('exposureCompensation', value);
  setState(() => _exposureCompensation = value);
}

// UI: Slider from -2.0 to +2.0
```

#### White Balance
```dart
String _whiteBalanceMode = 'continuous';
double _colorTemperature = 5500;

Future<void> _setWhiteBalance(String mode, [double? temp]) async {
  await applyControl('whiteBalanceMode', mode);
  if (mode == 'manual' && temp != null) {
    await applyControl('colorTemperature', temp);
  }
}

// UI: Dropdown for mode + slider for temperature
```

#### Focus Control
```dart
Future<void> _setFocusMode(String mode) async {
  await applyControl('focusMode', mode);
}

Future<void> _tapToFocus(double x, double y) async {
  await videoTrack.applyConstraints({
    'advanced': [{
      'focusMode': 'single-shot',
      'pointsOfInterest': [{'x': x, 'y': y}]
    }]
  });
}
```

#### Brightness/Contrast
```dart
double _brightness = 0.0;
double _contrast = 0.0;

Future<void> _adjustImageSettings(double brightness, double contrast) async {
  await videoTrack.applyConstraints({
    'advanced': [{
      'brightness': brightness,
      'contrast': contrast
    }]
  });
}
```

## Browser Support

| Feature | Chrome | Firefox | Safari | Edge |
|---------|--------|---------|--------|------|
| **Basic (width/height/frameRate)** | ✅ | ✅ | ✅ | ✅ |
| **facingMode** | ✅ | ✅ | ✅ | ✅ |
| **zoom (optical)** | ✅ Mobile | ❌ | ⚠️ | ✅ Mobile |
| **torch** | ✅ Mobile | ⚠️ | ⚠️ | ✅ Mobile |
| **exposureMode/Compensation** | ✅ Mobile | ❌ | ⚠️ | ✅ Mobile |
| **focusMode/Distance** | ✅ Mobile | ❌ | ⚠️ | ✅ Mobile |
| **whiteBalanceMode** | ✅ Mobile | ❌ | ⚠️ | ✅ Mobile |
| **iso** | ✅ Mobile | ❌ | ❌ | ✅ Mobile |
| **brightness/contrast** | ✅ Mobile | ❌ | ❌ | ✅ Mobile |
| **pan/tilt** | ✅ PTZ only | ❌ | ❌ | ✅ PTZ only |

✅ = Full support
⚠️ = Partial/experimental
❌ = Not supported

**Note:** Most advanced features work best on:
- Chrome/Edge on Android
- Chrome on Chrome OS
- Limited support on iOS Safari
- Desktop browsers have limited support (no physical camera controls)

## Implementation Notes

### Flutter WebRTC Limitations

The `flutter_webrtc` package doesn't expose all native WebRTC features. For advanced controls, you may need to:

1. **Use dart:js_interop** to call native JavaScript WebRTC APIs
2. **Create platform channels** for native iOS/Android camera APIs
3. **Use the `web` package** for web-specific implementations

### Example: Using Web Interop for getCapabilities()

```dart
import 'dart:js_interop';
import 'package:web/web.dart' as web;

@JS()
@staticInterop
class MediaStreamTrackJS {}

extension MediaStreamTrackJSExtension on MediaStreamTrackJS {
  external JSPromise getCapabilities();
}

Future<Map<String, dynamic>> getTrackCapabilities(MediaStreamTrack track) async {
  final jsTrack = track as MediaStreamTrackJS;
  final capabilities = await jsTrack.getCapabilities().toDart;
  // Convert JSObject to Map
  return capabilities.toDart as Map<String, dynamic>;
}
```

## Recommended Controls to Implement

### High Priority (Good Device Support)
1. ✅ **Zoom** - Already implemented
2. ✅ **Torch** - Already implemented
3. 🔲 **Exposure Compensation** - Easy slider, good for lighting
4. 🔲 **Focus Mode** - Auto/Manual toggle + tap-to-focus
5. 🔲 **White Balance** - Presets (Auto/Sunny/Cloudy/Indoor)

### Medium Priority (Mobile-Focused)
6. 🔲 **Brightness/Contrast** - Image quality sliders
7. 🔲 **ISO** - Low-light control
8. 🔲 **Frame Rate** - Video quality vs. performance

### Low Priority (Limited Support)
9. 🔲 **Saturation/Sharpness** - Advanced image tuning
10. 🔲 **Pan/Tilt** - Only for PTZ cameras

## Next Steps

To add these controls to your Camera PWA:

1. **Create a settings panel** with sliders/toggles
2. **Test capabilities** on device initialization
3. **Show/hide controls** based on device support
4. **Persist settings** in localStorage
5. **Add presets** (Auto, Portrait, Landscape, Night, etc.)

Would you like me to implement any of these controls?
