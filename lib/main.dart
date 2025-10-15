import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'web_camera_helper.dart';

void main() {
  runApp(const CameraApp());
}

class CameraApp extends StatelessWidget {
  const CameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Camera PWA',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const CameraScreen(),
    );
  }
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  bool _isInitialized = false;
  bool _isFrontCamera = true;
  List<CapturedImage> _capturedImages = [];
  String? _errorMessage;

  // Zoom controls
  double _currentZoom = 1.0;
  double _minZoom = 1.0;
  double _maxZoom = 3.0;
  bool _showZoomSlider = false;

  // Flash/torch control
  bool _isTorchOn = false;
  bool _torchSupported = false;

  // Advanced camera controls
  double _exposureCompensation = 0.0;
  bool _exposureSupported = false;

  String _whiteBalanceMode = 'continuous';
  double _colorTemperature = 5500;
  bool _whiteBalanceSupported = false;

  String _focusMode = 'continuous';
  bool _focusSupported = false;

  double _brightness = 0.0;
  bool _brightnessSupported = false;

  // Settings panel visibility
  bool _showSettings = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      await _localRenderer.initialize();
      await _startCamera();
      setState(() {
        _isInitialized = true;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to initialize camera: $e';
      });
    }
  }

  Future<void> _startCamera() async {
    try {
      final Map<String, dynamic> mediaConstraints = {
        'audio': false,
        'video': {
          'facingMode': _isFrontCamera ? 'user' : 'environment',
          'width': {'ideal': 1920},
          'height': {'ideal': 1080},
        }
      };

      final stream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      _localStream = stream;
      _localRenderer.srcObject = stream;

      // Check feature support
      _checkTorchSupport();
      _checkAdvancedFeatures();

      setState(() {
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to access camera: $e';
      });
    }
  }

  Future<void> _switchCamera() async {
    setState(() {
      _isFrontCamera = !_isFrontCamera;
      _currentZoom = 1.0; // Reset zoom when switching cameras
    });

    // Stop current stream
    await _localStream?.dispose();
    _localRenderer.srcObject = null;

    // Start new stream with switched camera
    await _startCamera();
  }

  void _setZoom(double zoom) {
    // Update zoom level - will be applied via Transform widget
    setState(() {
      _currentZoom = zoom;
    });
  }

  Future<void> _toggleTorch() async {
    if (_localStream == null || !_torchSupported) return;

    try {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isEmpty) return;

      final videoTrack = videoTracks.first;

      await videoTrack.applyConstraints({
        'advanced': [
          {'torch': !_isTorchOn}
        ]
      });

      setState(() {
        _isTorchOn = !_isTorchOn;
      });
    } catch (e) {
      debugPrint('Torch toggle failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Flash not available on this device'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _checkTorchSupport() async {
    if (_localStream == null) return;

    try {
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isEmpty) return;

      final videoTrack = videoTracks.first;

      // Try to apply torch constraint to test support
      await videoTrack.applyConstraints({
        'advanced': [
          {'torch': false}
        ]
      });

      // If no error, torch is supported
      setState(() {
        _torchSupported = true;
      });
    } catch (e) {
      // Torch not supported
      setState(() {
        _torchSupported = false;
      });
      debugPrint('Torch not supported: $e');
    }
  }

  void _checkAdvancedFeatures() async {
    if (_localStream == null) return;

    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isEmpty) return;

    final videoTrack = videoTracks.first;

    // Test exposure compensation support
    try {
      await videoTrack.applyConstraints({
        'advanced': [
          {'exposureCompensation': 0}
        ]
      });
      setState(() => _exposureSupported = true);
    } catch (e) {
      debugPrint('Exposure not supported: $e');
    }

    // Test white balance support
    try {
      await videoTrack.applyConstraints({
        'advanced': [
          {'whiteBalanceMode': 'continuous'}
        ]
      });
      setState(() => _whiteBalanceSupported = true);
    } catch (e) {
      debugPrint('White balance not supported: $e');
    }

    // Test focus support
    try {
      await videoTrack.applyConstraints({
        'advanced': [
          {'focusMode': 'continuous'}
        ]
      });
      setState(() => _focusSupported = true);
    } catch (e) {
      debugPrint('Focus not supported: $e');
    }

    // Test brightness support
    try {
      await videoTrack.applyConstraints({
        'advanced': [
          {'brightness': 0}
        ]
      });
      setState(() => _brightnessSupported = true);
    } catch (e) {
      debugPrint('Brightness not supported: $e');
    }
  }

  Future<void> _setExposure(double value) async {
    if (_localStream == null || !_exposureSupported) return;

    try {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'advanced': [
          {'exposureCompensation': value}
        ]
      });
      setState(() => _exposureCompensation = value);
    } catch (e) {
      debugPrint('Failed to set exposure: $e');
    }
  }

  Future<void> _setWhiteBalance(String mode) async {
    if (_localStream == null || !_whiteBalanceSupported) return;

    try {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'advanced': [
          {'whiteBalanceMode': mode}
        ]
      });
      setState(() => _whiteBalanceMode = mode);

      // If manual, also set color temperature
      if (mode == 'manual') {
        await _setColorTemperature(_colorTemperature);
      }
    } catch (e) {
      debugPrint('Failed to set white balance: $e');
    }
  }

  Future<void> _setColorTemperature(double temp) async {
    if (_localStream == null || !_whiteBalanceSupported) return;

    try {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'advanced': [
          {'colorTemperature': temp}
        ]
      });
      setState(() => _colorTemperature = temp);
    } catch (e) {
      debugPrint('Failed to set color temperature: $e');
    }
  }

  Future<void> _setFocusMode(String mode) async {
    if (_localStream == null || !_focusSupported) return;

    try {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'advanced': [
          {'focusMode': mode}
        ]
      });
      setState(() => _focusMode = mode);
    } catch (e) {
      debugPrint('Failed to set focus mode: $e');
    }
  }

  Future<void> _setBrightness(double value) async {
    if (_localStream == null || !_brightnessSupported) return;

    try {
      final videoTrack = _localStream!.getVideoTracks().first;
      await videoTrack.applyConstraints({
        'advanced': [
          {'brightness': value}
        ]
      });
      setState(() => _brightness = value);
    } catch (e) {
      debugPrint('Failed to set brightness: $e');
    }
  }

  Future<void> _captureImage() async {
    if (_localStream == null) return;

    try {
      // Get the video track
      final videoTracks = _localStream!.getVideoTracks();
      if (videoTracks.isEmpty) return;

      final videoTrack = videoTracks.first;

      // Capture frame using WebCameraHelper with current zoom level
      final uint8List = await WebCameraHelper.captureFrame(
        videoTrack,
        zoom: _currentZoom,
      );
      if (uint8List == null) {
        throw Exception('Failed to capture frame');
      }

      setState(() {
        _capturedImages.insert(
          0,
          CapturedImage(
            data: uint8List,
            timestamp: DateTime.now(),
          ),
        );
      });

      // Show success feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo captured!'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to capture: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _deleteImage(int index) {
    setState(() {
      _capturedImages.removeAt(index);
    });
  }

  void _viewImage(BuildContext context, CapturedImage image) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ImageViewScreen(image: image),
      ),
    );
  }

  @override
  void dispose() {
    _localStream?.dispose();
    _localRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _initializeCamera,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : OrientationBuilder(
              builder: (context, orientation) {
                final isPortrait = orientation == Orientation.portrait;
                return Stack(
                  children: [
                    // Fullscreen Camera Preview
                    Positioned.fill(
                      child: _isInitialized
                          ? GestureDetector(
                              onScaleStart: (details) {
                                setState(() {
                                  _showZoomSlider = false;
                                });
                              },
                              onScaleUpdate: (details) {
                                final newZoom = (_currentZoom * details.scale)
                                    .clamp(_minZoom, _maxZoom);
                                _setZoom(newZoom);
                              },
                              onDoubleTap: () {
                                setState(() {
                                  _showZoomSlider = !_showZoomSlider;
                                });
                              },
                              child: Container(
                                color: Colors.black,
                                width: double.infinity,
                                height: double.infinity,
                                child: Transform.scale(
                                  scale: _currentZoom,
                                  child: SizedBox.expand(
                                    child: RTCVideoView(
                                      _localRenderer,
                                      mirror: _isFrontCamera,
                                      objectFit: RTCVideoViewObjectFit
                                          .RTCVideoViewObjectFitCover,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const Center(
                              child: CircularProgressIndicator(),
                            ),
                    ),

                    // Overlay: Top Bar with title and photo count
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.7),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        padding: EdgeInsets.only(
                          top: MediaQuery.of(context).padding.top,
                          left: 16,
                          right: 16,
                          bottom: 16,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Camera PWA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_capturedImages.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_capturedImages.length} photos',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Zoom Slider
                    if (_showZoomSlider)
                      Positioned(
                        right: 16,
                        top: 100 + MediaQuery.of(context).padding.top,
                        bottom: isPortrait ? 180 : 100,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 4),
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: Slider(
                              value: _currentZoom,
                              min: _minZoom,
                              max: _maxZoom,
                              divisions: 20,
                              activeColor: Colors.white,
                              inactiveColor: Colors.white38,
                              onChanged: (value) {
                                _setZoom(value);
                              },
                            ),
                          ),
                        ),
                      ),

                    // Zoom Level Indicator
                    Positioned(
                      top: 80 + MediaQuery.of(context).padding.top,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: AnimatedOpacity(
                          opacity: _currentZoom > 1.0 ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_currentZoom.toStringAsFixed(1)}x',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom Controls
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.8),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).padding.bottom + 20,
                          top: 20,
                          left: 16,
                          right: 16,
                        ),
                        child: isPortrait
                            ? _buildPortraitControls()
                            : _buildLandscapeControls(),
                      ),
                    ),

                    // Captured Images Preview (Overlay)
                    if (_capturedImages.isNotEmpty)
                      Positioned(
                        bottom: MediaQuery.of(context).padding.bottom + 100,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            itemCount: _capturedImages.length,
                            itemBuilder: (context, index) {
                              final image = _capturedImages[index];
                              return Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: GestureDetector(
                                  onTap: () => _viewImage(context, image),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Image.memory(
                                            image.data,
                                            width: 90,
                                            height: 90,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: GestureDetector(
                                          onTap: () => _deleteImage(index),
                                          child: Container(
                                            decoration: const BoxDecoration(
                                              color: Colors.black87,
                                              shape: BoxShape.circle,
                                            ),
                                            padding: const EdgeInsets.all(4),
                                            child: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildPortraitControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Flash/Torch Button
        _buildControlButton(
          onPressed: _isInitialized && _torchSupported ? _toggleTorch : null,
          icon: _isTorchOn ? Icons.flash_on : Icons.flash_off,
          size: 32,
          color: _torchSupported
              ? (_isTorchOn ? Colors.yellow : Colors.white)
              : Colors.white38,
        ),

        // Switch Camera Button
        _buildControlButton(
          onPressed: _isInitialized ? _switchCamera : null,
          icon: Icons.flip_camera_ios,
          size: 40,
          color: Colors.white,
        ),

        // Capture Button
        GestureDetector(
          onTap: _isInitialized ? _captureImage : null,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 4,
              ),
            ),
            child: Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),

        // Settings Button
        _buildControlButton(
          onPressed: _isInitialized
              ? () {
                  setState(() {
                    _showSettings = true;
                  });
                  _showSettingsPanel();
                }
              : null,
          icon: Icons.settings,
          size: 32,
          color: Colors.white,
        ),

        // Gallery Button
        _buildControlButton(
          onPressed: _capturedImages.isEmpty
              ? null
              : () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.black87,
                    builder: (context) => _buildGallerySheet(),
                  );
                },
          icon: Icons.photo_library,
          size: 40,
          color: Colors.white,
          badge: _capturedImages.isNotEmpty ? _capturedImages.length : null,
        ),
      ],
    );
  }

  Widget _buildLandscapeControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Flash/Torch Button
            _buildControlButton(
              onPressed: _isInitialized && _torchSupported ? _toggleTorch : null,
              icon: _isTorchOn ? Icons.flash_on : Icons.flash_off,
              size: 28,
              color: _torchSupported
                  ? (_isTorchOn ? Colors.yellow : Colors.white)
                  : Colors.white38,
            ),

            // Switch Camera Button
            _buildControlButton(
              onPressed: _isInitialized ? _switchCamera : null,
              icon: Icons.flip_camera_ios,
              size: 32,
              color: Colors.white,
            ),

            // Capture Button
            GestureDetector(
              onTap: _isInitialized ? _captureImage : null,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 4,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),

            // Settings Button
            _buildControlButton(
              onPressed: _isInitialized
                  ? () {
                      setState(() {
                        _showSettings = true;
                      });
                      _showSettingsPanel();
                    }
                  : null,
              icon: Icons.settings,
              size: 28,
              color: Colors.white,
            ),

            // Gallery Button
            _buildControlButton(
              onPressed: _capturedImages.isEmpty
                  ? null
                  : () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.black87,
                        builder: (context) => _buildGallerySheet(),
                      );
                    },
              icon: Icons.photo_library,
              size: 32,
              color: Colors.white,
              badge: _capturedImages.isNotEmpty ? _capturedImages.length : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required double size,
    required Color color,
    int? badge,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Stack(
        children: [
          Icon(icon, size: size, color: color),
          if (badge != null)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGallerySheet() {
    return SizedBox(
      height: 400,
      child: Column(
        children: [
          AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('Gallery'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _capturedImages.length,
              itemBuilder: (context, index) {
                final image = _capturedImages[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _viewImage(context, image);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      image.data,
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSettingsPanel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      isScrollControlled: true,
      builder: (context) => _buildSettingsPanel(),
    ).then((_) {
      setState(() {
        _showSettings = false;
      });
    });
  }

  Widget _buildSettingsPanel() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Camera Controls',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
          const SizedBox(height: 8),

          // Scrollable settings
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Exposure Compensation
                  if (_exposureSupported) ...[
                    _buildSectionTitle('Exposure Compensation'),
                    Row(
                      children: [
                        const Icon(Icons.brightness_6, color: Colors.white70, size: 20),
                        Expanded(
                          child: Slider(
                            value: _exposureCompensation,
                            min: -2.0,
                            max: 2.0,
                            divisions: 40,
                            label: _exposureCompensation.toStringAsFixed(1),
                            activeColor: Colors.blue,
                            onChanged: (value) {
                              _setExposure(value);
                            },
                          ),
                        ),
                        SizedBox(
                          width: 45,
                          child: Text(
                            _exposureCompensation.toStringAsFixed(1),
                            style: const TextStyle(color: Colors.white),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 2. White Balance
                  if (_whiteBalanceSupported) ...[
                    _buildSectionTitle('White Balance'),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildModeChip('Auto', 'continuous', _whiteBalanceMode),
                        _buildModeChip('Manual', 'manual', _whiteBalanceMode),
                        _buildModeChip('Sunny', 'single-shot', _whiteBalanceMode),
                      ],
                    ),
                    if (_whiteBalanceMode == 'manual') ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.thermostat, color: Colors.white70, size: 20),
                          Expanded(
                            child: Slider(
                              value: _colorTemperature,
                              min: 2500,
                              max: 8000,
                              divisions: 55,
                              label: '${_colorTemperature.toInt()}K',
                              activeColor: Colors.orange,
                              onChanged: (value) {
                                _setColorTemperature(value);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 60,
                            child: Text(
                              '${_colorTemperature.toInt()}K',
                              style: const TextStyle(color: Colors.white),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],

                  // 3. Focus Mode
                  if (_focusSupported) ...[
                    _buildSectionTitle('Focus Mode'),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildModeChip('Auto', 'continuous', _focusMode),
                        _buildModeChip('Manual', 'manual', _focusMode),
                        _buildModeChip('Lock', 'single-shot', _focusMode),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 4. Brightness
                  if (_brightnessSupported) ...[
                    _buildSectionTitle('Brightness'),
                    Row(
                      children: [
                        const Icon(Icons.brightness_5, color: Colors.white70, size: 20),
                        Expanded(
                          child: Slider(
                            value: _brightness,
                            min: -1.0,
                            max: 1.0,
                            divisions: 20,
                            label: _brightness.toStringAsFixed(1),
                            activeColor: Colors.yellow,
                            onChanged: (value) {
                              _setBrightness(value);
                            },
                          ),
                        ),
                        SizedBox(
                          width: 45,
                          child: Text(
                            _brightness.toStringAsFixed(1),
                            style: const TextStyle(color: Colors.white),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Reset button
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _setExposure(0.0);
                        _setWhiteBalance('continuous');
                        _setFocusMode('continuous');
                        _setBrightness(0.0);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset to Defaults'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                      ),
                    ),
                  ),

                  // Info message if no controls supported
                  if (!_exposureSupported &&
                      !_whiteBalanceSupported &&
                      !_focusSupported &&
                      !_brightnessSupported)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text(
                          'Advanced camera controls are not supported on this device',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildModeChip(String label, String value, String currentValue) {
    final isSelected = value == currentValue;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (label == 'Auto' || label == 'Manual' || label == 'Lock') {
          _setFocusMode(value);
        } else {
          _setWhiteBalance(value);
        }
      },
      selectedColor: Colors.blue,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.white70,
      ),
      backgroundColor: Colors.black54,
    );
  }
}

class ImageViewScreen extends StatelessWidget {
  final CapturedImage image;

  const ImageViewScreen({super.key, required this.image});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        title: Text(
          'Captured ${_formatDateTime(image.timestamp)}',
          style: const TextStyle(fontSize: 14),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.memory(image.data),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}';
  }
}

class CapturedImage {
  final Uint8List data;
  final DateTime timestamp;

  CapturedImage({
    required this.data,
    required this.timestamp,
  });
}
