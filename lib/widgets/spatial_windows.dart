import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/spatial_state.dart';

/// Refined visionOS / Horizon OS style frosted glass floating window.
class SpatialWindowFrame extends StatelessWidget {
  const SpatialWindowFrame({
    super.key,
    required this.title,
    required this.icon,
    required this.isActive,
    required this.isExpanded,
    required this.opacity,
    required this.onFocus,
    required this.onToggleExpand,
    required this.child,
  });

  final String title;
  final IconData icon;
  final bool isActive;
  final bool isExpanded;
  final double opacity;
  final VoidCallback onFocus;
  final VoidCallback onToggleExpand;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surfaceAlpha = (opacity * 0.72).clamp(0.32, 0.78);
    return GestureDetector(
      onTap: onFocus,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF1F242D)
                            .withValues(alpha: surfaceAlpha + 0.08),
                        const Color(0xFF12151B).withValues(alpha: surfaceAlpha),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: isActive ? 0.34 : 0.14,
                      ),
                      width: isActive ? 1.1 : 0.75,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.36),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Minimalist frosted header with fullscreen toggle
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 7, 8, 6),
                        child: Row(
                          children: [
                            Icon(
                              icon,
                              size: 11,
                              color: Colors.white.withValues(
                                alpha: isActive ? 0.95 : 0.55,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(
                                    alpha: isActive ? 0.96 : 0.68,
                                  ),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: onToggleExpand,
                              child: Container(
                                width: 18,
                                height: 18,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: isExpanded ? 0.2 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  isExpanded
                                      ? Icons.close_fullscreen_rounded
                                      : Icons.open_in_full_rounded,
                                  size: 10,
                                  color: Colors.white.withValues(
                                    alpha: isExpanded ? 0.96 : 0.72,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 0.5,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Signature spatial window handle bar below the frame
          const SizedBox(height: 5),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isActive ? 34 : 22,
            height: 2.5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isActive ? 0.65 : 0.22),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Window 1 (Left): Minimalist Spatial Games Window.
class GamesSpatialWindow extends StatelessWidget {
  const GamesSpatialWindow({super.key, required this.state});

  final SpatialState state;

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Jogos',
      icon: Icons.games_outlined,
      isActive: state.activeWindowIndex == 0,
      isExpanded: state.expandedWindowIndex == 0,
      opacity: state.windowOpacity,
      onFocus: () => state.focusWindow(0),
      onToggleExpand: () => state.toggleExpandWindow(0),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _SegmentedControl(
              leftLabel: 'Alvos',
              rightLabel: 'Velha',
              isLeftSelected: state.gameMode == SpatialGameMode.targetShooter,
              onSelectLeft: () =>
                  state.setGameMode(SpatialGameMode.targetShooter),
              onSelectRight: () => state.setGameMode(SpatialGameMode.ticTacToe),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: state.gameMode == SpatialGameMode.targetShooter
                  ? _buildTargetArena()
                  : _buildTicTacToe(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetArena() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'PONTOS  ${state.shooterScore}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 8,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
            Text(
              'x${state.shooterCombo}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 0.7,
                  ),
                ),
                child: Stack(
                  children: [
                    for (final target in state.targets)
                      Positioned(
                        left: (target.x * constraints.maxWidth) - 12,
                        top: (target.y * constraints.maxHeight) - 12,
                        child: GestureDetector(
                          onTap: () => state.hitTarget(target.id),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.78),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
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
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GestureDetector(
              onTap: state.resetTicTacToe,
              child: Icon(
                Icons.refresh_rounded,
                size: 12,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: 9,
            itemBuilder: (context, index) {
              final mark = state.tttBoard[index];
              return GestureDetector(
                onTap: () => state.playTicTacToe(index),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 0.7,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    mark,
                    style: TextStyle(
                      color: mark == 'X'
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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

/// Window 2 (Center): Minimalist Safari/visionOS-style Spatial Browser.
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
      ..setBackgroundColor(const Color(0xFF141820))
      ..loadRequest(Uri.parse(widget.state.currentUrl));
  }

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Navegador',
      icon: Icons.language_rounded,
      isActive: widget.state.activeWindowIndex == 1,
      isExpanded: widget.state.expandedWindowIndex == 1,
      opacity: widget.state.windowOpacity,
      onFocus: () => widget.state.focusWindow(1),
      onToggleExpand: () => widget.state.toggleExpandWindow(1),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            // Clean centered address pill
            Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 0.6,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 9,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      widget.state.currentUrl.replaceFirst('https://', ''),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.refresh_rounded,
                    size: 9.5,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Live WebView or refined minimalist Start Page
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: _controller != null
                    ? WebViewWidget(controller: _controller!)
                    : _buildMinimalStartPage(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalStartPage() {
    const icons = [
      Icons.search_rounded,
      Icons.play_arrow_rounded,
      Icons.menu_book_rounded,
      Icons.code_rounded,
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.07),
          width: 0.6,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.state.currentSiteTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Acesso rápido',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 7.5,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 2.35,
            ),
            itemCount: widget.state.bookmarks.length,
            itemBuilder: (context, index) {
              final site = widget.state.bookmarks[index];
              final selected = widget.state.currentSiteTitle == site['title'];
              return GestureDetector(
                onTap: () =>
                    widget.state.openSite(site['title']!, site['url']!),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: Colors.white
                        .withValues(alpha: selected ? 0.18 : 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white
                          .withValues(alpha: selected ? 0.35 : 0.09),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icons[index % icons.length],
                        size: 11,
                        color: Colors.white
                            .withValues(alpha: selected ? 0.95 : 0.65),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          site['title']!,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white
                                .withValues(alpha: selected ? 0.98 : 0.75),
                            fontSize: 8,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Window 3 (Right): Minimalist Spatial Control Center.
class ControlHubWindow extends StatelessWidget {
  const ControlHubWindow({super.key, required this.state});

  final SpatialState state;

  @override
  Widget build(BuildContext context) {
    return SpatialWindowFrame(
      title: 'Ajustes',
      icon: Icons.tune_rounded,
      isActive: state.activeWindowIndex == 2,
      isExpanded: state.expandedWindowIndex == 2,
      opacity: state.windowOpacity,
      onFocus: () => state.focusWindow(2),
      onToggleExpand: () => state.toggleExpandWindow(2),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingRow(
              label: 'Modo Estéreo',
              valueText: state.isStereoMode ? '2 Olhos' : '1 Tela',
              active: state.isStereoMode,
              onTap: state.toggleStereoMode,
            ),
            const SizedBox(height: 5),
            _SettingRow(
              label: 'Gestos da Mão',
              valueText: state.handTrackingEnabled ? 'Ativo' : 'Pausado',
              active: state.handTrackingEnabled,
              onTap: state.toggleHandTracking,
            ),
            const SizedBox(height: 5),
            _SettingRow(
              label: 'Giroscópio',
              valueText: state.gyroEnabled ? 'Ativo' : 'Off',
              active: state.gyroEnabled,
              onTap: state.toggleGyro,
            ),
            const SizedBox(height: 8),
            _MinimalSlider(
              label: 'Distância IPD',
              valueLabel: '${state.ipdOffset.toStringAsFixed(0)} px',
              value: state.ipdOffset,
              min: 0,
              max: 16,
              onChanged: state.setIpdOffset,
            ),
            const SizedBox(height: 6),
            _MinimalSlider(
              label: 'Vidro',
              valueLabel: '${(state.windowOpacity * 100).round()}%',
              value: state.windowOpacity,
              min: 0.45,
              max: 0.95,
              onChanged: state.setWindowOpacity,
            ),
            const Spacer(),
            GestureDetector(
              onTap: state.recenterView,
              child: Container(
                height: 22,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  'Centralizar visão',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 8,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({
    required this.leftLabel,
    required this.rightLabel,
    required this.isLeftSelected,
    required this.onSelectLeft,
    required this.onSelectRight,
  });

  final String leftLabel;
  final String rightLabel;
  final bool isLeftSelected;
  final VoidCallback onSelectLeft;
  final VoidCallback onSelectRight;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onSelectLeft,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isLeftSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  leftLabel,
                  style: TextStyle(
                    color: Colors.white
                        .withValues(alpha: isLeftSelected ? 0.96 : 0.55),
                    fontSize: 8,
                    fontWeight:
                        isLeftSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: onSelectRight,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !isLeftSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  rightLabel,
                  style: TextStyle(
                    color: Colors.white
                        .withValues(alpha: !isLeftSelected ? 0.96 : 0.55),
                    fontSize: 8,
                    fontWeight:
                        !isLeftSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    required this.valueText,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 8,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: active ? 0.2 : 0.06),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                valueText,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: active ? 0.96 : 0.5),
                  fontSize: 7,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MinimalSlider extends StatelessWidget {
  const _MinimalSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 7.5,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              valueLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 7.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 14,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.5),
              overlayShape: SliderComponentShape.noOverlay,
              activeTrackColor: Colors.white.withValues(alpha: 0.85),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
              thumbColor: Colors.white,
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
