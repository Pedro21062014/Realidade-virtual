import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import '../models/spatial_state.dart';
import 'spatial_windows.dart';

/// Renders one complete eye viewport (Left or Right) with:
/// 1. Camera passthrough background (or simulated MR room backdrop in preview)
/// 2. 3 curved floating spatial windows with stereo IPD + gyroscope parallax
/// 3. Floating bottom Quest-style dock
/// 4. Synchronized hand-tracking cursor & pinch/dwell ring
/// 5. VR headset lens vignette
class PassthroughEyeView extends StatelessWidget {
  const PassthroughEyeView({
    super.key,
    required this.state,
    required this.isLeftEye,
    required this.cameraController,
    required this.enableLiveWebView,
  });

  final SpatialState state;
  final bool isLeftEye;
  final CameraController? cameraController;
  final bool enableLiveWebView;

  @override
  Widget build(BuildContext context) {
    final eyeParallaxX =
        state.isStereoMode ? (isLeftEye ? -state.ipdOffset : state.ipdOffset) : 0.0;
    final headShiftX = state.headOffset.dx * 16.0;
    final headShiftY = state.headOffset.dy * 12.0;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: Camera passthrough background
          _buildPassthroughBackground(),

          // Layer 2: Subtle spatial floor grid tint for MR depth perception
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.95,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: state.isStereoMode ? 0.55 : 0.28),
                  ],
                ),
              ),
            ),
          ),

          // Layer 3: 3 curved floating spatial windows + bottom dock
          Transform.translate(
            offset: Offset(eyeParallaxX + headShiftX, headShiftY),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                state.isStereoMode ? 10 : 22,
                state.isStereoMode ? 12 : 18,
                state.isStereoMode ? 10 : 22,
                state.isStereoMode ? 10 : 16,
              ),
              child: Column(
                children: [
                  // Top HUD status pill
                  _buildTopHud(),
                  const SizedBox(height: 8),
                  // The 3 floating spatial windows arranged in a curved Meta Quest arc
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Window (Games) angled slightly inward
                        Expanded(
                          flex: 10,
                          child: Transform(
                            alignment: Alignment.centerRight,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(0.16),
                            child: GamesSpatialWindow(state: state),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Center Window (Web Browser) flat & prominent
                        Expanded(
                          flex: 12,
                          child: BrowserSpatialWindow(
                            state: state,
                            enableLiveWebView: enableLiveWebView,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Right Window (Control Hub) angled slightly inward
                        Expanded(
                          flex: 10,
                          child: Transform(
                            alignment: Alignment.centerLeft,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0014)
                              ..rotateY(-0.16),
                            child: ControlHubWindow(state: state),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Floating spatial dock
                  _buildBottomDock(),
                ],
              ),
            ),
          ),

          // Layer 4: Hand-tracking spatial cursor synchronized across both eyes
          if (state.handTrackingEnabled)
            IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cursorX =
                      (state.handPosition.dx * constraints.maxWidth) +
                          (eyeParallaxX * 0.6);
                  final cursorY = state.handPosition.dy * constraints.maxHeight;
                  return Stack(
                    children: [
                      Positioned(
                        left: cursorX - 18,
                        top: cursorY - 18,
                        child: _HandCursorReticle(
                          detected: state.isHandDetected,
                          pinching: state.isPinching,
                          dwellProgress: state.dwellProgress,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

          // Layer 5: Binocular VR lens frame vignette
          if (state.isStereoMode)
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.72),
                    width: 6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPassthroughBackground() {
    if (cameraController != null && cameraController!.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: cameraController!.value.previewSize?.height ?? 640,
          height: cameraController!.value.previewSize?.width ?? 480,
          child: CameraPreview(cameraController!),
        ),
      );
    }

    // Realistic simulated room passthrough backdrop (used in preview/test or before camera ready)
    return CustomPaint(
      painter: _SimulatedPassthroughPainter(),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildTopHud() {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1C).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: state.isHandDetected
                  ? const Color(0xFF00E676)
                  : const Color(0xFF00E5FF),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            state.isStereoMode
                ? (isLeftEye ? 'MR OS • OLHO ESQ' : 'MR OS • OLHO DIR')
                : 'MR OS • MODO PRÉVIA',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.videocam_rounded,
            size: 11,
            color: cameraController?.value.isInitialized == true
                ? const Color(0xFF00E676)
                : const Color(0xFFFFD740),
          ),
          const SizedBox(width: 4),
          Text(
            cameraController?.value.isInitialized == true
                ? 'Passthrough'
                : 'Câmera Simulada',
            style: const TextStyle(color: Colors.white70, fontSize: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomDock() {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1C).withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DockButton(
            icon: Icons.sports_esports_rounded,
            label: 'Jogos',
            active: state.activeWindowIndex == 0,
            color: const Color(0xFF00E676),
            onTap: () => state.focusWindow(0),
          ),
          const SizedBox(width: 6),
          _DockButton(
            icon: Icons.public_rounded,
            label: 'Sites',
            active: state.activeWindowIndex == 1,
            color: const Color(0xFF00E5FF),
            onTap: () => state.focusWindow(1),
          ),
          const SizedBox(width: 6),
          _DockButton(
            icon: Icons.tune_rounded,
            label: 'Central',
            active: state.activeWindowIndex == 2,
            color: const Color(0xFFB388FF),
            onTap: () => state.focusWindow(2),
          ),
          Container(
            width: 1,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: Colors.white.withValues(alpha: 0.18),
          ),
          _DockButton(
            icon: Icons.vrpano_rounded,
            label: state.isStereoMode ? 'VR 2x' : '1x',
            active: state.isStereoMode,
            color: const Color(0xFFFFD740),
            onTap: state.toggleStereoMode,
          ),
        ],
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.22) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.7) : Colors.transparent,
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: active ? color : Colors.white70),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : Colors.white70,
                fontSize: 8,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HandCursorReticle extends StatelessWidget {
  const _HandCursorReticle({
    required this.detected,
    required this.pinching,
    required this.dwellProgress,
  });

  final bool detected;
  final bool pinching;
  final double dwellProgress;

  @override
  Widget build(BuildContext context) {
    final color = pinching
        ? const Color(0xFF00E676)
        : (detected ? const Color(0xFF00E5FF) : Colors.white54);
    return SizedBox(
      width: 36,
      height: 36,
      child: CustomPaint(
        painter: _ReticlePainter(
          color: color,
          pinching: pinching,
          dwellProgress: dwellProgress,
        ),
      ),
    );
  }
}

class _ReticlePainter extends CustomPainter {
  const _ReticlePainter({
    required this.color,
    required this.pinching,
    required this.dwellProgress,
  });

  final Color color;
  final bool pinching;
  final double dwellProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Outer glow ring
    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = pinching ? 2.6 : 1.6;
    canvas.drawCircle(center, pinching ? 9 : 12, ringPaint);

    // Dwell progress arc
    if (dwellProgress > 0.02) {
      final arcPaint = Paint()
        ..color = const Color(0xFF00E676)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 15),
        -math.pi / 2,
        2 * math.pi * dwellProgress,
        false,
        arcPaint,
      );
    }

    // Center holographic dot
    final dotPaint = Paint()..color = pinching ? Colors.white : color;
    canvas.drawCircle(center, pinching ? 4.5 : 3.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.pinching != pinching ||
        oldDelegate.dwellProgress != dwellProgress;
  }
}

class _SimulatedPassthroughPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Ambient living-room passthrough simulation with subtle perspective grid
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1A2438),
          Color(0xFF22304A),
          Color(0xFF172030),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle soft room lights
    final light1 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF4FC3F7).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.25, size.height * 0.2),
          radius: size.width * 0.4,
        ),
      );
    canvas.drawRect(Offset.zero & size, light1);

    final light2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFB388FF).withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.78, size.height * 0.3),
          radius: size.width * 0.38,
        ),
      );
    canvas.drawRect(Offset.zero & size, light2);

    // Subtle MR spatial mesh floor lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 0.8;
    final horizonY = size.height * 0.62;
    for (var i = 0; i <= 8; i++) {
      final t = i / 8;
      final y = horizonY + (size.height - horizonY) * (t * t);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = -4; i <= 4; i++) {
      final startX = size.width * 0.5 + i * (size.width * 0.07);
      final endX = size.width * 0.5 + i * (size.width * 0.24);
      canvas.drawLine(
        Offset(startX, horizonY),
        Offset(endX, size.height),
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
