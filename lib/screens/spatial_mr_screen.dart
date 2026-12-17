import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/spatial_state.dart';
import '../services/hand_tracker_service.dart';
import '../widgets/passthrough_eye_view.dart';

class SpatialMrScreen extends StatefulWidget {
  const SpatialMrScreen({
    super.key,
    this.isPreviewMode = false,
  });

  final bool isPreviewMode;

  @override
  State<SpatialMrScreen> createState() => _SpatialMrScreenState();
}

class _SpatialMrScreenState extends State<SpatialMrScreen>
    with WidgetsBindingObserver {
  late final SpatialState _state;
  final HandTrackerService _handTracker = HandTrackerService();
  final GlobalKey _primaryEyeKey = GlobalKey();

  CameraController? _cameraController;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  Timer? _dwellTimer;
  Offset _lastStableHandPos = const Offset(0.5, 0.5);
  int _dwellTicks = 0;
  int _syntheticPointerId = 9001;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state = SpatialState(isPreviewMode: widget.isPreviewMode);

    if (widget.isPreviewMode) {
      _state.updateHandTracking(
        detected: true,
        normalizedPosition: const Offset(0.54, 0.52),
        pinching: false,
        label: 'Mão detectada (Pinça pronta)',
      );
      _state.updateDwell('preview', 0.65);
    } else {
      _initCameraAndSensors();
      _startDwellLoop();
    }
  }

  Future<void> _initCameraAndSensors() async {
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _state.updateHandTracking(
          detected: false,
          label: 'Permita a câmera para MR',
        );
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _state.updateHandTracking(
          detected: false,
          label: 'Nenhuma câmera encontrada',
        );
        return;
      }

      final rearCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        rearCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
      });

      await controller.startImageStream(_onCameraFrame);
    } catch (_) {
      _state.updateHandTracking(
        detected: false,
        label: 'Modo câmera simulada',
      );
    }

    try {
      _gyroSub = gyroscopeEventStream().listen((event) {
        _state.updateHeadParallax(-event.y * 0.04, -event.x * 0.04);
      });
    } catch (_) {
      // Ignore if gyroscope is unavailable on device
    }
  }

  void _onCameraFrame(CameraImage image) {
    if (!_state.handTrackingEnabled) return;
    final result = _handTracker.processCameraImage(image);
    if (result == null) return;

    _state.updateHandTracking(
      detected: result.detected,
      normalizedPosition: result.normalizedPosition,
      pinching: result.pinching,
      label: result.label,
    );

    if (result.pinching) {
      _dwellTicks = 0;
      _state.updateDwell(null, 0);
      _triggerHandClickAt(result.normalizedPosition);
    }
  }

  void _startDwellLoop() {
    _dwellTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_state.handTrackingEnabled || !_state.isHandDetected) {
        if (_dwellTicks > 0) {
          _dwellTicks = 0;
          _state.updateDwell(null, 0);
        }
        return;
      }

      final dist = (_state.handPosition - _lastStableHandPos).distance;
      if (dist < 0.045) {
        _dwellTicks++;
        final progress = (_dwellTicks / 10).clamp(0.0, 1.0);
        _state.updateDwell('dwell', progress);
        if (_dwellTicks >= 10) {
          _dwellTicks = 0;
          _state.updateDwell(null, 0);
          _triggerHandClickAt(_state.handPosition);
        }
      } else {
        _lastStableHandPos = _state.handPosition;
        _dwellTicks = 0;
        _state.updateDwell(null, 0);
      }
    });
  }

  /// Dispatches a real Flutter tap event at the hand cursor's location inside
  /// the primary eye viewport so pinching/dwelling clicks any button, game target,
  /// or bookmark in the floating windows.
  void _triggerHandClickAt(Offset normalizedPos) {
    final renderBox =
        _primaryEyeKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final localPos = Offset(
      normalizedPos.dx * renderBox.size.width,
      normalizedPos.dy * renderBox.size.height,
    );
    final globalPos = renderBox.localToGlobal(localPos);

    final pointer = _syntheticPointerId++;
    final now = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
    GestureBinding.instance.handlePointerEvent(
      PointerDownEvent(
        pointer: pointer,
        position: globalPos,
        timeStamp: now,
      ),
    );
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(
        pointer: pointer,
        position: globalPos,
        timeStamp: now + const Duration(milliseconds: 40),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _cameraController = null;
    } else if (state == AppLifecycleState.resumed && !widget.isPreviewMode) {
      _initCameraAndSensors();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dwellTimer?.cancel();
    _gyroSub?.cancel();
    _cameraController?.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          if (!_state.isStereoMode) {
            return KeyedSubtree(
              key: _primaryEyeKey,
              child: PassthroughEyeView(
                state: _state,
                isLeftEye: true,
                cameraController: _cameraController,
                enableLiveWebView: true,
              ),
            );
          }

          // Side-by-side Stereoscopic VR Split-Screen (Left Eye | Nose Bridge | Right Eye)
          return Row(
            children: [
              Expanded(
                child: KeyedSubtree(
                  key: _primaryEyeKey,
                  child: PassthroughEyeView(
                    state: _state,
                    isLeftEye: true,
                    cameraController: _cameraController,
                    enableLiveWebView: true,
                  ),
                ),
              ),
              // Center VR divider line
              Container(
                width: 3,
                color: Colors.black,
                child: Center(
                  child: Container(
                    width: 1,
                    height: 60,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
              ),
              Expanded(
                child: PassthroughEyeView(
                  state: _state,
                  isLeftEye: false,
                  cameraController: _cameraController,
                  enableLiveWebView: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
