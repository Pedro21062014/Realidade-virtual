import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/spatial_state.dart';

/// Shared glassmorphic floating window shell inspired by Meta Quest Horizon OS.
class SpatialWindowFrame extends StatelessWidget {
  const SpatialWindowFrame({
    super.key,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.isActive,
    required this.opacity,
    required this.onFocus,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final bool isActive;
  final double opacity;
  final VoidCallback onFocus;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1220).withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? accentColor.withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.18),
            width: isActive ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? accentColor.withValues(alpha: 0.28)
                  : Colors.black.withValues(alpha: 0.45),
              blurRadius: isActive ? 16 : 8,
              spreadRadius: isActive ? 1 : 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Column(
            children: [
              // Window title bar
              Container(
                height: 24,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: isActive ? 0.12 : 0.06),
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 12, color: accentColor),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive
                            ? accentColor
                            : Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  ],
                ),
              ),
              // Window body
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Window 1 (Left): Interactive Mixed Reality Mini-Games.
class GamesSpatialWindow extends StatelessWidget {
  const GamesSpatialWindow({super.key, required this.state});

  final SpatialState state;

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Jogos MR',
      icon: Icons.sports_esports_rounded,
      accentColor: const Color(0xFF00E676),
      isActive: state.activeWindowIndex == 0,
      opacity: state.windowOpacity,
      onFocus: () => state.focusWindow(0),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          children: [
            // Game mode switcher
            Row(
              children: [
                Expanded(
                  child: _MiniChip(
                    label: 'Alvos',
                    selected: state.gameMode == SpatialGameMode.targetShooter,
                    color: const Color(0xFF00E676),
                    onTap: () => state.setGameMode(SpatialGameMode.targetShooter),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _MiniChip(
                    label: 'Velha',
                    selected: state.gameMode == SpatialGameMode.ticTacToe,
                    color: const Color(0xFF00E5FF),
                    onTap: () => state.setGameMode(SpatialGameMode.ticTacToe),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Expanded(
              child: state.gameMode == SpatialGameMode.targetShooter
                  ? _buildTargetShooter()
                  : _buildTicTacToe(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetShooter() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pts: ${state.shooterScore}',
              style: const TextStyle(
                color: Color(0xFF00E676),
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Combo x${state.shooterCombo}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 8.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Stack(
                  children: [
                    for (final target in state.targets)
                      Positioned(
                        left: (target.x * constraints.maxWidth) - 13,
                        top: (target.y * constraints.maxHeight) - 13,
                        child: GestureDetector(
                          onTap: () => state.hitTarget(target.id),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white,
                                  target.color,
                                  target.color.withValues(alpha: 0.35),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: target.color.withValues(alpha: 0.7),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.gps_fixed,
                              size: 12,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTicTacToe() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                state.tttStatus,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF00E5FF),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            GestureDetector(
              onTap: state.resetTicTacToe,
              child: const Icon(
                Icons.refresh_rounded,
                size: 13,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: 9,
            itemBuilder: (context, index) {
              final mark = state.tttBoard[index];
              return GestureDetector(
                onTap: () => state.playTicTacToe(index),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    mark,
                    style: TextStyle(
                      color: mark == 'X'
                          ? const Color(0xFF00E5FF)
                          : const Color(0xFFFF4081),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Window 2 (Center): Spatial Web Browser with quick bookmarks and live WebView on mobile.
class BrowserSpatialWindow extends StatefulWidget {
  const BrowserSpatialWindow({
    super.key,
    required this.state,
    required this.enableLiveWebView,
  });

  final SpatialState state;
  final bool enableLiveWebView;

  @override
  State<BrowserSpatialWindow> createState() => _BrowserSpatialWindowState();
}

class _BrowserSpatialWindowState extends State<BrowserSpatialWindow> {
  WebViewController? _controller;
  String? _loadedUrl;

  bool get _canUseWebView {
    if (!widget.enableLiveWebView || widget.state.isPreviewMode || kIsWeb) {
      return false;
    }
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _initControllerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant BrowserSpatialWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller != null && _loadedUrl != widget.state.currentUrl) {
      _loadedUrl = widget.state.currentUrl;
      _controller!.loadRequest(Uri.parse(widget.state.currentUrl));
    }
  }

  void _initControllerIfNeeded() {
    if (!_canUseWebView) return;
    _loadedUrl = widget.state.currentUrl;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0C1220))
      ..loadRequest(Uri.parse(widget.state.currentUrl));
  }

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Navegador Web',
      icon: Icons.public_rounded,
      accentColor: const Color(0xFF00E5FF),
      isActive: widget.state.activeWindowIndex == 1,
      opacity: widget.state.windowOpacity,
      onFocus: () => widget.state.focusWindow(1),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          children: [
            // Address bar
            Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 9,
                    color: Color(0xFF00E676),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.state.currentUrl.replaceFirst('https://', ''),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 8.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            // Quick bookmarks
            Row(
              children: [
                for (final site in widget.state.bookmarks) ...[
                  Expanded(
                    child: _MiniChip(
                      label: site['title']!,
                      selected: widget.state.currentSiteTitle == site['title'],
                      color: const Color(0xFF00E5FF),
                      onTap: () =>
                          widget.state.openSite(site['title']!, site['url']!),
                    ),
                  ),
                  if (site != widget.state.bookmarks.last)
                    const SizedBox(width: 3),
                ],
              ],
            ),
            const SizedBox(height: 5),
            // WebView content or preview card
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _controller != null
                    ? WebViewWidget(controller: _controller!)
                    : _buildWebPreviewPlaceholder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebPreviewPlaceholder() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF13223D).withValues(alpha: 0.9),
            const Color(0xFF0B1426).withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF00E5FF).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.language_rounded,
            size: 22,
            color: Color(0xFF00E5FF),
          ),
          const SizedBox(height: 4),
          Text(
            widget.state.currentSiteTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.state.currentUrl,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 8,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'WebView ativo no APK / IPA',
              style: TextStyle(
                color: Color(0xFF80F0FF),
                fontSize: 7.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Window 3 (Right): Spatial Control Hub & Hand Tracking Diagnostics.
class ControlHubWindow extends StatelessWidget {
  const ControlHubWindow({super.key, required this.state});

  final SpatialState state;

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Central MR',
      icon: Icons.tune_rounded,
      accentColor: const Color(0xFFB388FF),
      isActive: state.activeWindowIndex == 2,
      opacity: state.windowOpacity,
      onFocus: () => state.focusWindow(2),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hand tracking status pill
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: (state.isHandDetected
                        ? const Color(0xFF00E676)
                        : const Color(0xFFB388FF))
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: (state.isHandDetected
                          ? const Color(0xFF00E676)
                          : const Color(0xFFB388FF))
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.pan_tool_alt_rounded,
                    size: 11,
                    color: state.isHandDetected
                        ? const Color(0xFF00E676)
                        : const Color(0xFFB388FF),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      state.lastGestureLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Quick toggle buttons
            Row(
              children: [
                Expanded(
                  child: _MiniChip(
                    label: state.isStereoMode ? '2 Olhos' : '1 Tela',
                    selected: state.isStereoMode,
                    color: const Color(0xFFB388FF),
                    onTap: state.toggleStereoMode,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _MiniChip(
                    label: state.handTrackingEnabled ? 'Mão ON' : 'Mão OFF',
                    selected: state.handTrackingEnabled,
                    color: const Color(0xFF00E676),
                    onTap: state.toggleHandTracking,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // IPD / 3D depth control
            Text(
              'Profundidade 3D (IPD): ${state.ipdOffset.toStringAsFixed(0)}px',
              style: const TextStyle(color: Colors.white70, fontSize: 7.5),
            ),
            SizedBox(
              height: 18,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 5),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: state.ipdOffset,
                  min: 0,
                  max: 16,
                  activeColor: const Color(0xFFB388FF),
                  inactiveColor: Colors.white24,
                  onChanged: state.setIpdOffset,
                ),
              ),
            ),
            Text(
              'Opacidade: ${(state.windowOpacity * 100).round()}%',
              style: const TextStyle(color: Colors.white70, fontSize: 7.5),
            ),
            SizedBox(
              height: 18,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 5),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: state.windowOpacity,
                  min: 0.45,
                  max: 0.95,
                  activeColor: const Color(0xFF00E5FF),
                  inactiveColor: Colors.white24,
                  onChanged: state.setWindowOpacity,
                ),
              ),
            ),
            const Spacer(),
            // Recenter & Gyro row
            Row(
              children: [
                Expanded(
                  child: _MiniChip(
                    label: state.gyroEnabled ? 'Giro ON' : 'Giro OFF',
                    selected: state.gyroEnabled,
                    color: const Color(0xFF00E5FF),
                    onTap: state.toggleGyro,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _MiniChip(
                    label: 'Centralizar',
                    selected: false,
                    color: Colors.white70,
                    onTap: state.recenterView,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 20,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.14),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 7.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
