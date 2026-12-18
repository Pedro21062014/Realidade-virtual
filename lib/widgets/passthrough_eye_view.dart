import 'dart:math' as math;
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import '../models/spatial_state.dart';
import 'spatial_windows.dart';

/// Renders one complete eye viewport (Left or Right) in a minimalist
/// visionOS / Horizon OS frosted-glass spatial aesthetic.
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
    final eyeParallaxX = state.isStereoMode
        ? (isLeftEye ? -state.ipdOffset : state.ipdOffset)
        : 0.0;
    final headShiftX = state.headOffset.dx * 16.0;
    final headShiftY = (state.headOffset.dy * 12.0) + state.stageScrollY;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: Live camera passthrough (or neutral architectural studio in preview)
          _buildPassthroughBackground(),

          // Layer 2: Soft lens depth vignette
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.0,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(
                      alpha: state.isStereoMode ? 0.42 : 0.2,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Layer 3: 3 curved frosted-glass spatial windows + minimal dock
          Transform.translate(
            offset: Offset(eyeParallaxX + headShiftX, headShiftY),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                state.isStereoMode ? 12 : 26,
                state.isStereoMode ? 14 : 20,
                state.isStereoMode ? 12 : 26,
                state.isStereoMode ? 12 : 18,
              ),
              child: Column(
                children: [
                  _buildTopPill(),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _buildWindowStage(),
                  ),
                  const SizedBox(height: 8),
                  _buildBottomDock(),
                ],
              ),
            ),
          ),

          // Layer 4: Minimalist white spatial hand-tracking reticle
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
                        left: cursorX - 16,
                        top: cursorY - 16,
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

          // Layer 5: Subtle binocular lens frame in stereo VR mode
          if (state.isStereoMode)
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.78),
                    width: 6,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWindowStage() {
    final expanded = state.expandedWindowIndex;
    if (expanded == 0) {
      return GamesSpatialWindow(state: state);
    }
    if (expanded == 1) {
      return BrowserSpatialWindow(
        state: state,
        enableLiveWebView: enableLiveWebView,
      );
    }
    if (expanded == 2) {
      return ControlHubWindow(state: state);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left Window (Games) subtly angled inward
        Expanded(
          flex: 10,
          child: Transform(
            alignment: Alignment.centerRight,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(0.14),
            child: GamesSpatialWindow(state: state),
          ),
        ),
        const SizedBox(width: 8),
        // Center Window (Browser) flat & primary focus
        Expanded(
          flex: 12,
          child: BrowserSpatialWindow(
            state: state,
            enableLiveWebView: enableLiveWebView,
          ),
        ),
        const SizedBox(width: 8),
        // Right Window (Settings) subtly angled inward
        Expanded(
          flex: 10,
          child: Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(-0.14),
            child: ControlHubWindow(state: state),
          ),
        ),
      ],
    );
  }

  Widget _buildPassthroughBackground() {
    if (cameraController != null && cameraController!.value.isInitialized) {
      final previewSize = cameraController!.value.previewSize;
      // Camera plugin reports previewSize in landscape orientation (width > height).
      // Since this VR app is locked to landscape, preserve width/height directly.
      final camW = previewSize?.width ?? 1280;
      final camH = previewSize?.height ?? 720;
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: camW,
            height: camH,
            child: CameraPreview(cameraController!),
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _MinimalRoomBackdropPainter(),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildTopPill() {
    final eyeTag =
        state.isStereoMode ? (isLeftEye ? 'OLHO ESQ' : 'OLHO DIR') : 'PRÉVIA';
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF141820).withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 0.7,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(
                    alpha: state.isHandDetected ? 0.95 : 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                eyeTag,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                ),
              ),
              Container(
                width: 1,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 7),
                color: Colors.white.withValues(alpha: 0.18),
              ),
              Text(
                cameraController?.value.isInitialized == true
                    ? 'Câmera ativa'
                    : 'Passthrough',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomDock() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF141820).withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 0.75,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DockItem(
                icon: Icons.games_outlined,
                label: 'Jogos',
                active: state.activeWindowIndex == 0,
                onTap: () => state.focusWindow(0),
              ),
              const SizedBox(width: 4),
              _DockItem(
                icon: Icons.language_rounded,
                label: 'Navegador',
                active: state.activeWindowIndex == 1,
                onTap: () => state.focusWindow(1),
              ),
              const SizedBox(width: 4),
              _DockItem(
                icon: Icons.tune_rounded,
                label: 'Ajustes',
                active: state.activeWindowIndex == 2,
                onTap: () => state.focusWindow(2),
              ),
              Container(
                width: 0.8,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: Colors.white.withValues(alpha: 0.16),
              ),
              _DockItem(
                icon: Icons.vrpano_outlined,
                label: state.isStereoMode ? '2 Olhos' : '1 Tela',
                active: state.isStereoMode,
                onTap: state.toggleStereoMode,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 11.5,
              color: Colors.white.withValues(alpha: active ? 0.96 : 0.58),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: active ? 0.96 : 0.58),
                fontSize: 7.8,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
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
    return SizedBox(
      width: 32,
      height: 32,
      child: CustomPaint(
        painter: _MinimalReticlePainter(
          detected: detected,
          pinching: pinching,
          dwellProgress: dwellProgress,
        ),
      ),
    );
  }
}

class _MinimalReticlePainter extends CustomPainter {
  const _MinimalReticlePainter({
    required this.detected,
    required this.pinching,
    required this.dwellProgress,
  });

  final bool detected;
  final bool pinching;
  final double dwellProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Subtle frosted outer ring
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: detected ? 0.45 : 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, pinching ? 7.5 : 10, ringPaint);

    // Clean white dwell progress arc
    if (dwellProgress > 0.02) {
      final arcPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 10),
        -math.pi / 2,
        2 * math.pi * dwellProgress,
        false,
        arcPaint,
      );
    }

    // Precision center point
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: detected ? 0.95 : 0.45);
    canvas.drawCircle(center, pinching ? 3.5 : 2.2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _MinimalReticlePainter oldDelegate) {
    return oldDelegate.detected != detected ||
        oldDelegate.pinching != pinching ||
        oldDelegate.dwellProgress != dwellProgress;
  }
}

/// Soft, realistic neutral studio environment representing live camera passthrough
/// when rendering previews without a physical camera.
class _MinimalRoomBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF2B2F36),
          Color(0xFF393E46),
          Color(0xFF23272D),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    // Soft daylight bloom from upper left (architectural window glow)
    final daylight = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFEAECEF).withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.22, size.height * 0.18),
          radius: size.width * 0.55,
        ),
      );
    canvas.drawRect(Offset.zero & size, daylight);

    // Subtle warm ambient bounce on lower right
    final warmBounce = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD6CFC7).withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.82, size.height * 0.72),
          radius: size.width * 0.45,
        ),
      );
    canvas.drawRect(Offset.zero & size, warmBounce);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
