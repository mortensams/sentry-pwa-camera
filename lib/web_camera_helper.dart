import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Helper class for capturing frames from video streams on web platform
class WebCameraHelper {
  /// Captures a frame from a MediaStreamTrack and returns it as a Uint8List
  /// [track] - The video track to capture from
  /// [zoom] - The zoom level to apply (1.0 = no zoom, 2.0 = 2x zoom, etc.)
  static Future<Uint8List?> captureFrame(MediaStreamTrack track, {double zoom = 1.0}) async {
    try {
      // Get all video elements on the page
      final videos = web.document.querySelectorAll('video');

      web.HTMLVideoElement? videoElement;

      // Find the video element that's playing our stream
      for (var i = 0; i < videos.length; i++) {
        final video = videos.item(i) as web.HTMLVideoElement?;
        if (video != null && video.readyState >= 2) {
          videoElement = video;
          break;
        }
      }

      if (videoElement == null) {
        return null;
      }

      final videoWidth = videoElement.videoWidth;
      final videoHeight = videoElement.videoHeight;

      // Create a canvas to capture the frame
      final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
      canvas.width = videoWidth;
      canvas.height = videoHeight;

      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;

      if (zoom > 1.0) {
        // Apply zoom by capturing a cropped center portion and scaling it up
        // Calculate the source dimensions (smaller area from center)
        final sourceWidth = videoWidth / zoom;
        final sourceHeight = videoHeight / zoom;
        final sourceX = (videoWidth - sourceWidth) / 2;
        final sourceY = (videoHeight - sourceHeight) / 2;

        // Draw the zoomed portion: source rect -> full canvas
        // Using 9-parameter drawImage: (source, sx, sy, sw, sh, dx, dy, dw, dh)
        ctx.drawImage(
          videoElement,
          sourceX,
          sourceY,
          sourceWidth,
          sourceHeight,
          0,
          0,
          videoWidth,
          videoHeight,
        );
      } else {
        // No zoom, capture full frame
        ctx.drawImage(videoElement, 0, 0);
      }

      // Convert canvas to blob
      final completer = Completer<web.Blob?>();
      canvas.toBlob(
        ((web.Blob? blob) {
          completer.complete(blob);
        }).toJS,
        'image/png',
      );

      final blob = await completer.future;
      if (blob == null) {
        return null;
      }

      // Convert blob to Uint8List
      final arrayBufferPromise = blob.arrayBuffer();
      final arrayBuffer = await arrayBufferPromise.toDart;
      return arrayBuffer.toDart.asUint8List();
    } catch (e) {
      // Silent error handling for production
      return null;
    }
  }
}
