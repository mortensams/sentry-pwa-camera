# Camera PWA

A Flutter web Progressive Web App (PWA) that provides camera access with capture and preview functionality using flutter_webrtc.

## Features

- 📸 Camera preview with live video feed
- 🔄 Switch between front and rear cameras
- 📷 Capture high-quality photos from the camera stream
- 🔍 **Zoom Controls**:
  - Pinch-to-zoom gesture support (1x - 3x)
  - Vertical zoom slider (double-tap to show/hide)
  - Real-time zoom level indicator
  - Smooth zoom transitions
  - **Zoom applies to captured photos!** What you see is what you get
- 💡 **Flash/Torch Control** (on supported devices)
- ⚙️ **Advanced Camera Controls**:
  - **Exposure Compensation** (-2.0 to +2.0) - Brighten or darken images
  - **White Balance** - Auto, Manual, Sunny modes with color temperature control
  - **Focus Mode** - Auto, Manual, or Lock focus
  - **Brightness Adjustment** (-1.0 to +1.0)
  - Auto-detection of device capabilities
  - Reset to defaults button
- 🖼️ View captured photos in a gallery
- 🔎 Zoom and pan captured images in full-screen viewer
- 📱 Full PWA support for mobile and desktop browsers
- 🎨 Dark theme optimized UI
- ⚡ Responsive gesture controls

## Requirements

- Flutter SDK (3.8.1 or higher)
- A web browser with WebRTC support (Chrome, Firefox, Safari, Edge)
- HTTPS connection (required for camera access)

## Installation

1. Navigate to the project directory:
```bash
cd camera_pwa
```

2. Install dependencies:
```bash
flutter pub get
```

## Running the App

### Development Mode

Run the app in development mode with hot reload:

```bash
flutter run -d chrome
```

Or for a specific browser:
```bash
flutter run -d chrome --web-port=8080
flutter run -d edge
```

### Production Build

Build the PWA for production:

```bash
flutter build web --release
```

The built files will be in the `build/web` directory. You can serve them using any web server.

### Serving with a Local Server

You can use Python's built-in HTTP server:

```bash
cd build/web
python3 -m http.server 8000
```

Then open your browser to `http://localhost:8000`

**Note:** Camera access requires HTTPS in production. For local testing, browsers allow HTTP on localhost.

## Using the App

### Basic Controls

1. **Grant Camera Permission**: When prompted, allow camera access
2. **Capture Photos**: Tap the large circular button at the bottom
3. **Switch Camera**: Tap the flip camera icon to switch between front/back cameras
4. **View Gallery**: Tap the gallery icon or scroll through thumbnails at the bottom
5. **View Full Image**: Tap any thumbnail to view it full screen with zoom capability
6. **Delete Photos**: Tap the X button on any thumbnail to remove it

### Advanced Camera Controls

- **Pinch-to-Zoom**: Use two fingers to pinch in/out on the camera preview to zoom (1x - 3x)
- **Zoom Slider**:
  - Double-tap the camera preview to show/hide the zoom slider
  - Click the zoom button (bottom controls) to toggle the slider
  - Drag the vertical slider on the right side to adjust zoom level
- **Zoom Indicator**: The current zoom level (e.g., "1.5x") appears at the top when zoomed
- **Flash/Torch**:
  - Tap the flash icon to toggle flash/torch on supported devices
  - Icon turns yellow when torch is active
  - Grayed out if not supported by the camera

### Camera Settings Panel

- **Settings Button**: Tap the settings icon (⚙️) in the control bar
- **Exposure Compensation**: Adjust brightness with slider (-2 to +2)
- **White Balance**:
  - Choose Auto, Manual, or Sunny modes
  - Manual mode shows color temperature slider (2500K - 8000K)
- **Focus Mode**: Switch between Auto, Manual, or Lock
- **Brightness**: Fine-tune image brightness (-1.0 to +1.0)
- **Reset Button**: Return all settings to default values

**Note:** Available controls depend on your device's camera capabilities. The app automatically detects and shows only supported features.

## Project Structure

```
camera_pwa/
├── lib/
│   ├── main.dart              # Main app and camera screen
│   └── web_camera_helper.dart # Web-specific camera capture logic
├── web/
│   ├── manifest.json          # PWA manifest
│   └── index.html             # Web entry point
└── pubspec.yaml               # Dependencies
```

## Key Dependencies

- `flutter_webrtc: ^0.11.7` - WebRTC support for camera access
- `web: ^1.1.0` - Web platform APIs for image capture

## Browser Compatibility

- ✅ Chrome/Chromium (Recommended)
- ✅ Firefox
- ✅ Safari (iOS 14.3+)
- ✅ Edge

## Troubleshooting

### Camera Not Working

1. Ensure you're using HTTPS (or localhost for testing)
2. Check browser permissions for camera access
3. Try a different browser
4. Make sure no other application is using the camera

### Build Issues

If you encounter build issues, try:
```bash
flutter clean
flutter pub get
flutter build web --release
```

## License

This project is created as a demonstration app.
# sentry-pwa-camera
