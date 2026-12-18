import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

enum SpatialGameMode { targetShooter, ticTacToe }

class SpatialTarget {
  SpatialTarget({
    required this.id,
    required this.x,
    required this.y,
    required this.color,
    this.radius = 18,
  });

  final int id;
  final double x; // 0.1 .. 0.9
  final double y; // 0.15 .. 0.85
  final Color color;
  final double radius;
}

class SpatialState extends ChangeNotifier {
  SpatialState({this.isPreviewMode = false}) {
    _spawnTargets();
  }

  /// True when running in widget tests / screenshot preview without live camera.
  final bool isPreviewMode;

  // Stereoscopic VR settings
  bool isStereoMode = true;
  double ipdOffset = 0.0;
  double windowOpacity = 0.72;
  bool gyroEnabled = true;

  // Head parallax offset from gyroscope (-1.0 .. 1.0)
  Offset headOffset = Offset.zero;

  // Vertical pinch-and-drag offset for raising/lowering floating windows
  double stageScrollY = 0.0;

  // Hand tracking state (normalized 0.0..1.0 within an eye viewport)
  bool handTrackingEnabled = true;
  bool isHandDetected = false;
  Offset handPosition = const Offset(0.52, 0.56);
  bool isPinching = false;
  double dwellProgress = 0.0;
  String? hoveredControlId;
  String lastGestureLabel = 'Aguardando mão...';

  // Active spatial window (0 = Jogos, 1 = Navegador, 2 = Ajustes)
  int activeWindowIndex = 1;

  /// When non-null, that window expands to fullscreen inside each eye viewport.
  int? expandedWindowIndex;

  // Browser window state
  String currentUrl = 'https://www.google.com';
  String currentSiteTitle = 'Google';
  final List<Map<String, String>> bookmarks = const [
    {'title': 'Google', 'url': 'https://www.google.com'},
    {'title': 'YouTube', 'url': 'https://m.youtube.com'},
    {'title': 'Wikipedia', 'url': 'https://pt.wikipedia.org'},
    {'title': 'GitHub', 'url': 'https://github.com'},
  ];

  // Games window state
  SpatialGameMode gameMode = SpatialGameMode.targetShooter;
  int shooterScore = 0;
  int shooterCombo = 0;
  final List<SpatialTarget> targets = [];
  int _nextTargetId = 1;
  final math.Random _rng = math.Random(42);

  // Tic-Tac-Toe state
  final List<String> tttBoard = List.filled(9, '');
  String tttStatus = 'Sua vez (X)';
  bool tttGameOver = false;

  void toggleStereoMode() {
    isStereoMode = !isStereoMode;
    notifyListeners();
  }

  void setIpdOffset(double value) {
    ipdOffset = value.clamp(-20.0, 20.0);
    notifyListeners();
  }

  void setWindowOpacity(double value) {
    windowOpacity = value.clamp(0.45, 0.95);
    notifyListeners();
  }

  void toggleGyro() {
    gyroEnabled = !gyroEnabled;
    if (!gyroEnabled) {
      headOffset = Offset.zero;
    }
    notifyListeners();
  }

  void toggleHandTracking() {
    handTrackingEnabled = !handTrackingEnabled;
    if (!handTrackingEnabled) {
      isHandDetected = false;
      isPinching = false;
      dwellProgress = 0.0;
      lastGestureLabel = 'Rastreamento pausado';
    } else {
      lastGestureLabel = 'Procurando mão...';
    }
    notifyListeners();
  }

  void recenterView() {
    headOffset = Offset.zero;
    stageScrollY = 0.0;
    notifyListeners();
  }

  void adjustStageScrollY(double deltaPx) {
    stageScrollY = (stageScrollY + deltaPx).clamp(-120.0, 120.0);
    notifyListeners();
  }

  void updateHeadParallax(double dx, double dy) {
    if (!gyroEnabled) return;
    final nextX = (headOffset.dx + dx).clamp(-1.0, 1.0);
    final nextY = (headOffset.dy + dy).clamp(-1.0, 1.0);
    // Gentle spring return toward center
    headOffset = Offset(nextX * 0.96, nextY * 0.96);
    notifyListeners();
  }

  void updateHandTracking({
    required bool detected,
    Offset? normalizedPosition,
    bool pinching = false,
    String? label,
  }) {
    isHandDetected = detected;
    if (normalizedPosition != null) {
      handPosition = Offset(
        normalizedPosition.dx.clamp(0.04, 0.96),
        normalizedPosition.dy.clamp(0.06, 0.94),
      );
    }
    isPinching = pinching;
    if (label != null) {
      lastGestureLabel = label;
    }
    notifyListeners();
  }

  void updateDwell(String? controlId, double progress) {
    if (hoveredControlId == controlId &&
        (dwellProgress - progress).abs() < 0.02) {
      return;
    }
    hoveredControlId = controlId;
    dwellProgress = progress.clamp(0.0, 1.0);
    notifyListeners();
  }

  void focusWindow(int index) {
    activeWindowIndex = index.clamp(0, 2);
    if (expandedWindowIndex != null) {
      expandedWindowIndex = activeWindowIndex;
    }
    notifyListeners();
  }

  void toggleExpandWindow(int index) {
    final target = index.clamp(0, 2);
    if (expandedWindowIndex == target) {
      expandedWindowIndex = null;
    } else {
      activeWindowIndex = target;
      expandedWindowIndex = target;
    }
    notifyListeners();
  }

  void openSite(String title, String url) {
    currentSiteTitle = title;
    currentUrl = url;
    activeWindowIndex = 1;
    notifyListeners();
  }

  void setGameMode(SpatialGameMode mode) {
    gameMode = mode;
    activeWindowIndex = 0;
    notifyListeners();
  }

  void _spawnTargets() {
    targets.clear();
    const palette = [
      Color(0xFF00E5FF),
      Color(0xFF7C4DFF),
      Color(0xFF00E676),
    ];
    for (var i = 0; i < 3; i++) {
      targets.add(
        SpatialTarget(
          id: _nextTargetId++,
          x: 0.2 + _rng.nextDouble() * 0.6,
          y: 0.22 + _rng.nextDouble() * 0.56,
          color: palette[i % palette.length],
        ),
      );
    }
  }

  void hitTarget(int id) {
    final idx = targets.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    shooterScore += 10 + (shooterCombo * 2);
    shooterCombo += 1;
    const palette = [
      Color(0xFF00E5FF),
      Color(0xFFFF4081),
      Color(0xFF00E676),
      Color(0xFFFFD740),
    ];
    targets[idx] = SpatialTarget(
      id: _nextTargetId++,
      x: 0.18 + _rng.nextDouble() * 0.64,
      y: 0.2 + _rng.nextDouble() * 0.6,
      color: palette[_nextTargetId % palette.length],
    );
    notifyListeners();
  }

  void resetShooter() {
    shooterScore = 0;
    shooterCombo = 0;
    _spawnTargets();
    notifyListeners();
  }

  void playTicTacToe(int cell) {
    if (tttGameOver || cell < 0 || cell >= 9 || tttBoard[cell].isNotEmpty) {
      return;
    }
    tttBoard[cell] = 'X';
    if (_checkTttWinner('X')) {
      tttStatus = 'Você venceu!';
      tttGameOver = true;
      notifyListeners();
      return;
    }
    if (!tttBoard.contains('')) {
      tttStatus = 'Empate!';
      tttGameOver = true;
      notifyListeners();
      return;
    }

    // Simple AI move (O)
    final emptyCells = <int>[];
    for (var i = 0; i < 9; i++) {
      if (tttBoard[i].isEmpty) emptyCells.add(i);
    }
    if (emptyCells.isNotEmpty) {
      final pick = emptyCells.contains(4)
          ? 4
          : emptyCells[_rng.nextInt(emptyCells.length)];
      tttBoard[pick] = 'O';
      if (_checkTttWinner('O')) {
        tttStatus = 'IA venceu!';
        tttGameOver = true;
      } else if (!tttBoard.contains('')) {
        tttStatus = 'Empate!';
        tttGameOver = true;
      } else {
        tttStatus = 'Sua vez (X)';
      }
    }
    notifyListeners();
  }

  void resetTicTacToe() {
    for (var i = 0; i < 9; i++) {
      tttBoard[i] = '';
    }
    tttStatus = 'Sua vez (X)';
    tttGameOver = false;
    notifyListeners();
  }

  bool _checkTttWinner(String player) {
    const lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final line in lines) {
      if (tttBoard[line[0]] == player &&
          tttBoard[line[1]] == player &&
          tttBoard[line[2]] == player) {
        return true;
      }
    }
    return false;
  }
}
