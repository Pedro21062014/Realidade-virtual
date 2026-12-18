import 'dart:ui';
import 'package:camera/camera.dart';

class HandTrackingResult {
  const HandTrackingResult({
    required this.detected,
    required this.normalizedPosition,
    required this.pinching,
    required this.label,
  });

  final bool detected;
  final Offset normalizedPosition;
  final bool pinching;
  final String label;
}

/// Lightweight on-device hand & pinch tracker operating directly on camera frames
/// (YUV420 on Android, BGRA8888 on iOS) with EMA smoothing.
class HandTrackerService {
  Offset _smoothedPos = const Offset(0.5, 0.5);
  double _emaAreaRatio = 0.0;
  DateTime _lastProcessed = DateTime.fromMillisecondsSinceEpoch(0);

  /// Processes a camera frame at up to ~12 Hz to keep stereo UI rendering at 60 FPS.
  HandTrackingResult? processCameraImage(CameraImage image) {
    final now = DateTime.now();
    if (now.difference(_lastProcessed).inMilliseconds < 80) {
      return null;
    }
    _lastProcessed = now;

    if (image.planes.isEmpty || image.width == 0 || image.height == 0) {
      return null;
    }

    if (image.format.group == ImageFormatGroup.yuv420 &&
        image.planes.length >= 3) {
      return _detectFromYuv420(image, now);
    }
    if (image.format.group == ImageFormatGroup.bgra8888) {
      return _detectFromBgra8888(image, now);
    }
    return null;
  }

  HandTrackingResult _detectFromYuv420(CameraImage image, DateTime now) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final uvPixelStride = uPlane.bytesPerPixel ?? 1;

    const step = 8;
    double sumX = 0;
    double sumY = 0;
    int skinCount = 0;
    int totalSamples = 0;

    for (int y = 0; y < height; y += step) {
      final yRowOffset = y * yPlane.bytesPerRow;
      final uvRowOffset = (y >> 1) * uPlane.bytesPerRow;

      for (int x = 0; x < width; x += step) {
        totalSamples++;
        final yIndex = yRowOffset + x;
        final uvIndex = uvRowOffset + (x >> 1) * uvPixelStride;

        if (yIndex >= yPlane.bytes.length ||
            uvIndex >= uPlane.bytes.length ||
            uvIndex >= vPlane.bytes.length) {
          continue;
        }

        final lum = yPlane.bytes[yIndex];
        final cb = uPlane.bytes[uvIndex];
        final cr = vPlane.bytes[uvIndex];

        // YCbCr skin-tone cluster range
        if (lum > 45 &&
            lum < 235 &&
            cb >= 77 &&
            cb <= 127 &&
            cr >= 133 &&
            cr <= 173) {
          sumX += x / width;
          sumY += y / height;
          skinCount++;
        }
      }
    }

    return _finalizeDetection(skinCount, totalSamples, sumX, sumY, now);
  }

  HandTrackingResult _detectFromBgra8888(CameraImage image, DateTime now) {
    final width = image.width;
    final height = image.height;
    final bytes = image.planes[0].bytes;
    final bytesPerRow = image.planes[0].bytesPerRow;

    const step = 8;
    double sumX = 0;
    double sumY = 0;
    int skinCount = 0;
    int totalSamples = 0;

    for (int y = 0; y < height; y += step) {
      final rowOffset = y * bytesPerRow;
      for (int x = 0; x < width; x += step) {
        totalSamples++;
        final offset = rowOffset + x * 4;
        if (offset + 2 >= bytes.length) continue;

        final b = bytes[offset];
        final g = bytes[offset + 1];
        final r = bytes[offset + 2];

        // RGB -> YCbCr skin check
        final cb = (128 - 0.168736 * r - 0.331264 * g + 0.5 * b);
        final cr = (128 + 0.5 * r - 0.418688 * g - 0.081312 * b);
        final lum = (0.299 * r + 0.587 * g + 0.114 * b);

        if (lum > 45 &&
            lum < 235 &&
            cb >= 77 &&
            cb <= 127 &&
            cr >= 133 &&
            cr <= 173) {
          sumX += x / width;
          sumY += y / height;
          skinCount++;
        }
      }
    }

    return _finalizeDetection(skinCount, totalSamples, sumX, sumY, now);
  }

  bool _isPinching = false;

  HandTrackingResult _finalizeDetection(
    int skinCount,
    int totalSamples,
    double sumX,
    double sumY,
    DateTime now,
  ) {
    if (totalSamples == 0) {
      _isPinching = false;
      return HandTrackingResult(
        detected: false,
        normalizedPosition: _smoothedPos,
        pinching: false,
        label: 'Sem sinal da câmera',
      );
    }

    final areaRatio = skinCount / totalSamples;
    // Require a reasonable foreground hand presence (between 1.6% and 48% of frame)
    if (areaRatio < 0.016 || areaRatio > 0.48) {
      _isPinching = false;
      return HandTrackingResult(
        detected: false,
        normalizedPosition: _smoothedPos,
        pinching: false,
        label: 'Mostre sua mão para a câmera',
      );
    }

    final rawPos = Offset(sumX / skinCount, sumY / skinCount);
    const alpha = 0.36;
    _smoothedPos = Offset(
      _smoothedPos.dx * (1 - alpha) + rawPos.dx * alpha,
      _smoothedPos.dy * (1 - alpha) + rawPos.dy * alpha,
    );

    // Sustained pinch-hold heuristic with hysteresis:
    // engages when hand silhouette contracts < 82% of baseline, releases above 92%.
    if (_emaAreaRatio > 0.025) {
      if (!_isPinching && areaRatio < _emaAreaRatio * 0.82) {
        _isPinching = true;
      } else if (_isPinching && areaRatio > _emaAreaRatio * 0.92) {
        _isPinching = false;
      }
    }
    if (!_isPinching) {
      _emaAreaRatio = _emaAreaRatio == 0
          ? areaRatio
          : (_emaAreaRatio * 0.85 + areaRatio * 0.15);
    }

    return HandTrackingResult(
      detected: true,
      normalizedPosition: _smoothedPos,
      pinching: _isPinching,
      label: _isPinching ? 'Pinça ativa (arraste ou solte)' : 'Mão rastreada',
    );
  }
}
