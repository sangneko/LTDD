import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:do_an/face_filter_painter.dart';
import 'package:do_an/game_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum TargetExpression {
  smile('Cười thật tươi!', Icons.sentiment_very_satisfied, Colors.amber),
  neutral(
    'Giữ mặt lạnh / Nghiêm túc!',
    Icons.sentiment_neutral,
    Colors.blueGrey,
  ),
  blink(
    'Chớp mắt nhanh 1 cái!',
    Icons.remove_red_eye,
    Colors.deepPurpleAccent,
  ),
  winkLeft('Nháy mắt trái!', Icons.visibility, Colors.indigoAccent),
  winkRight('Nháy mắt phải!', Icons.visibility_outlined, Colors.cyanAccent),
  tiltLeft('Nghiêng đầu sang trái!', Icons.rotate_left, Colors.tealAccent),
  tiltRight('Nghiêng đầu sang phải!', Icons.rotate_right, Colors.greenAccent);

  final String label;
  final IconData icon;
  final Color color;
  const TargetExpression(this.label, this.icon, this.color);
}

class ExpressionGamePage extends StatefulWidget {
  const ExpressionGamePage({super.key});

  @override
  State<ExpressionGamePage> createState() => _ExpressionGamePageState();
}

class _ExpressionGamePageState extends State<ExpressionGamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _cameraController;
  CameraDescription? _frontCameraDesc;
  bool _isSwitchingCamera = false;
  String? _cameraError;
  DateTime _lastAiSubmitTime = DateTime.fromMillisecondsSinceEpoch(0);

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      enableLandmarks: true,
      enableTracking: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  // Tách dữ liệu cập nhật 60 FPS ra ValueNotifier để giữ UI khóa cứng 60 FPS
  final ValueNotifier<SmoothedFaceData?> _faceOverlayNotifier =
      ValueNotifier<SmoothedFaceData?>(null);
  final ValueNotifier<int> _fpsNotifier = ValueNotifier<int>(60);
  final ValueNotifier<String> _statusNotifier =
      ValueNotifier<String>('Đang tìm khuôn mặt...');
  final ValueNotifier<double> _holdProgressNotifier =
      ValueNotifier<double>(0.0);

  SmoothedFaceData? _targetFaceData;
  bool _isCurrentlyMatching = false;
  double _holdMs = 0.0;

  // Tự thích nghi theo độ mở mắt tự nhiên của từng người & ánh sáng phòng
  double _eyeOpenBaseline = 0.72;
  double _smoothLeftEye = -1.0;
  double _smoothRightEye = -1.0;

  // Làm mượt & tự cân bằng góc nghiêng đầu (kết hợp 2D Landmark + 3D EulerZ)
  double _smoothTiltDeg = 0.0;
  double _neutralTiltBias = 0.0;
  double _eulerZSign = 1.0;

  // Theo dõi chớp 2 mắt & nháy nhanh 1 mắt
  bool _eyesClosedDuringBlink = false;
  DateTime? _eyesClosedAt;
  DateTime? _lastBlinkTime;

  bool _leftWinkDipActive = false;
  DateTime? _leftWinkDipAt;
  bool _rightWinkDipActive = false;
  DateTime? _rightWinkDipAt;

  // Vòng lặp Render 60 FPS đồng bộ VSync màn hình
  late final Ticker _renderTicker;
  Duration _lastTickElapsed = Duration.zero;
  double _pulsePhase = 0.0;
  int _renderFrameCount = 0;
  DateTime _fpsWindowStart = DateTime.now();

  GameSettings _settings = const GameSettings();

  bool _isCameraReady = false;
  bool _isProcessingFrame = false;
  bool _isPaused = false;

  // Trạng thái game
  bool _isPlaying = false;
  bool _hasPlayedOnce = false;
  int _score = 0;
  int _highScore = 0;
  int _combo = 0;
  int _lives = 3;
  int _totalTimeLeft = 60;
  int _timeLeft = 5;
  TargetExpression _currentTarget = TargetExpression.smile;

  Timer? _roundTimer;
  Timer? _gameClockTimer;
  Color? _flashColor;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lives = _settings.difficulty.maxLives;
    _renderTicker = createTicker(_onRenderTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initFrontCamera(hd: _settings.hdCamera, firstInit: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final old = _cameraController;
      if (old != null) {
        _cameraController = null;
        if (mounted) setState(() => _isCameraReady = false);
        old.dispose();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_cameraController == null && !_isSwitchingCamera) {
        _initFrontCamera(hd: _settings.hdCamera, firstInit: false);
      }
    }
  }

  /// Thời gian cần giữ riêng cho từng loại động tác (nháy mắt & nghiêng đầu bắt nhanh, tự nhiên hơn)
  double get _effectiveRequiredHoldMs {
    switch (_currentTarget) {
      case TargetExpression.blink:
        return 80.0;
      case TargetExpression.winkLeft:
      case TargetExpression.winkRight:
        // Nháy mắt tự nhiên chỉ diễn ra ~180-220ms
        return _settings.highSensitivity ? 150.0 : 200.0;
      case TargetExpression.tiltLeft:
      case TargetExpression.tiltRight:
        return _settings.highSensitivity ? 200.0 : 260.0;
      case TargetExpression.smile:
      case TargetExpression.neutral:
        return _settings.difficulty.requiredHoldMs.toDouble();
    }
  }

  void _onRenderTick(Duration elapsed) {
    final double dtSec = _lastTickElapsed == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTickElapsed).inMicroseconds / 1e6).clamp(
            0.001,
            0.05,
          );
    _lastTickElapsed = elapsed;

    // 1. Đo FPS Render thực tế mỗi 500ms
    _renderFrameCount++;
    final now = DateTime.now();
    final int windowMs = now.difference(_fpsWindowStart).inMilliseconds;
    if (windowMs >= 500) {
      final int measuredFps = (_renderFrameCount * 1000 / windowMs).round();
      _fpsNotifier.value = measuredFps;
      _renderFrameCount = 0;
      _fpsWindowStart = now;
    }

    // 2. Nội suy mượt tọa độ AR Filter ở 60 FPS
    _pulsePhase = (_pulsePhase + dtSec * 4.2) % (2 * pi);
    final target = _targetFaceData;
    if (target == null) {
      if (_faceOverlayNotifier.value != null) {
        _faceOverlayNotifier.value = null;
      }
    } else {
      final current = _faceOverlayNotifier.value;
      if (current == null) {
        _faceOverlayNotifier.value = target;
      } else {
        final double t = (1.0 - exp(-24.0 * dtSec)).clamp(0.0, 1.0);
        _faceOverlayNotifier.value = current.lerpTo(target, t, _pulsePhase);
      }
    }

    // 3. Cập nhật thanh tiến trình giữ biểu cảm mượt ở 60 FPS
    if (_isPlaying && !_isPaused) {
      final double reqMs = _effectiveRequiredHoldMs;
      final double dtMs = dtSec * 1000.0;
      if (_isCurrentlyMatching) {
        _holdMs = min(reqMs, _holdMs + dtMs);
        if (_holdMs >= reqMs) {
          _holdMs = 0;
          _isCurrentlyMatching = false;
          _holdProgressNotifier.value = 0.0;
          setState(_onRoundSuccess);
          return;
        }
      } else {
        // Giảm chậm hơn để người chơi nháy mắt/nghiêng đầu không bị tụt thanh đột ngột
        _holdMs = max(0.0, _holdMs - dtMs * 0.9);
      }
      final double nextProg = (_holdMs / reqMs).clamp(0.0, 1.0);
      if ((nextProg - _holdProgressNotifier.value).abs() > 0.004) {
        _holdProgressNotifier.value = nextProg;
      }
    } else if (!_isPlaying && _holdProgressNotifier.value != 0.0) {
      _holdMs = 0.0;
      _holdProgressNotifier.value = 0.0;
    }
  }

  bool _doesPreviewAlreadyMirror(CameraController controller) {
    try {
      final dynamic preview = controller.buildPreview();
      final bool handles = preview.handlesCropAndRotation as bool;
      final bool isFront = preview.cameraIsFrontFacing as bool;
      return !handles && isFront;
    } catch (_) {
      return !Platform.isAndroid &&
          controller.description.lensDirection == CameraLensDirection.front;
    }
  }

  Future<void> _initFrontCamera({
    required bool hd,
    required bool firstInit,
  }) async {
    if (_isSwitchingCamera) return;
    _isSwitchingCamera = true;

    try {
      final oldController = _cameraController;
      if (oldController != null) {
        if (mounted) {
          setState(() {
            _isCameraReady = false;
            _cameraController = null;
          });
        }
        try {
          await oldController.stopImageStream();
        } catch (_) {}
        await oldController.dispose();
      }

      if (_frontCameraDesc == null) {
        final cameras = await availableCameras();
        if (cameras.isEmpty) return;
        _frontCameraDesc = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );
      }

      final controller = CameraController(
        _frontCameraDesc!,
        // Low mặc định giúp giảm 4.5 lần tải chuyển đổi NV21 trên luồng chính Android -> không bao giờ treo ANR
        hd ? ResolutionPreset.medium : ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await controller.initialize().timeout(const Duration(seconds: 8));
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;
      final bool shouldMirror = firstInit
          ? !_doesPreviewAlreadyMirror(controller)
          : _settings.mirrorCamera;

      setState(() {
        _cameraError = null;
        _settings = _settings.copyWith(mirrorCamera: shouldMirror);
        _isCameraReady = true;
      });

      // Chờ CameraPreview hiển thị hình ảnh mượt trên màn hình rồi mới bật luồng AI
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (mounted && _cameraController == controller) {
        await controller.startImageStream(_onCameraImage);
      }
    } catch (e) {
      debugPrint('Lỗi mở camera: $e');
      if (mounted) {
        setState(() {
          _cameraError = 'Camera đang bận hoặc chưa sẵn sàng';
          _isCameraReady = false;
        });
      }
    } finally {
      _isSwitchingCamera = false;
    }
  }

  void _vibrateLight() {
    if (_settings.enableHaptics) HapticFeedback.lightImpact();
  }

  void _vibrateMedium() {
    if (_settings.enableHaptics) HapticFeedback.mediumImpact();
  }

  void _vibrateHeavy() {
    if (_settings.enableHaptics) HapticFeedback.heavyImpact();
  }

  Future<void> _openSettings() async {
    _vibrateLight();
    setState(() => _isPaused = true);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GameSettingsSheet(
        initialSettings: _settings,
        onChanged: (next) {
          if (!mounted) return;
          final bool hdChanged = next.hdCamera != _settings.hdCamera;
          final bool diffChanged = next.difficulty != _settings.difficulty;
          setState(() {
            _settings = next;
            if (!_isPlaying && diffChanged) {
              _lives = next.difficulty.maxLives;
            }
          });
          if (hdChanged) {
            _initFrontCamera(hd: next.hdCamera, firstInit: false);
          }
        },
      ),
    );

    if (mounted) {
      setState(() => _isPaused = false);
    }
  }

  /// Phát hiện chớp 2 mắt dựa trên độ mở mắt nền (tự thích nghi cả khi phòng tối)
  bool _detectBlink(double rawLeftEye, double rawRightEye, DateTime now) {
    if (rawLeftEye < 0 || rawRightEye < 0) return false;

    // Tự động chống kẹt nếu người chơi nhắm mắt quá 1 giây
    if (_eyesClosedDuringBlink &&
        _eyesClosedAt != null &&
        now.difference(_eyesClosedAt!) > const Duration(milliseconds: 1050)) {
      _eyesClosedDuringBlink = false;
      _eyesClosedAt = null;
    }

    final double sensFactor = _settings.highSensitivity ? 0.68 : 0.60;
    final double closeThresh = (_eyeOpenBaseline * sensFactor).clamp(
      0.24,
      0.46,
    );
    final double reopenThresh = (_eyeOpenBaseline * 0.74).clamp(0.36, 0.62);

    // Chớp 2 mắt: cả 2 mắt cùng sập xuống gần bằng nhau (phân biệt với nháy 1 mắt)
    final bool symmetricClose = (rawLeftEye - rawRightEye).abs() < 0.24;
    final bool bothClosed =
        rawLeftEye < closeThresh && rawRightEye < closeThresh && symmetricClose;
    final bool bothOpen =
        rawLeftEye > reopenThresh && rawRightEye > reopenThresh;

    if (bothClosed && !_eyesClosedDuringBlink) {
      _eyesClosedDuringBlink = true;
      _eyesClosedAt = now;
      return false;
    }

    if (bothOpen && _eyesClosedDuringBlink) {
      final Duration closedDuration = _eyesClosedAt != null
          ? now.difference(_eyesClosedAt!)
          : const Duration(seconds: 99);
      final bool cooldownOk = _lastBlinkTime == null ||
          now.difference(_lastBlinkTime!) > const Duration(milliseconds: 280);

      _eyesClosedDuringBlink = false;
      _eyesClosedAt = null;

      if (closedDuration <= const Duration(milliseconds: 950) && cooldownOk) {
        _lastBlinkTime = now;
        return true;
      }
    }

    return false;
  }

  /// Hỗ trợ thêm kiểu "nháy mắt nhanh" (đóng 1 mắt rồi mở lại nhanh trong < 750ms)
  (bool, bool) _detectQuickSingleWink(
    bool isWinkingLeftNow,
    bool isWinkingRightNow,
    double leftEye,
    double rightEye,
    DateTime now,
  ) {
    final double reopenThresh = (_eyeOpenBaseline * 0.70).clamp(0.35, 0.58);
    bool quickLeft = false;
    bool quickRight = false;

    if (isWinkingLeftNow) {
      if (!_leftWinkDipActive) {
        _leftWinkDipActive = true;
        _leftWinkDipAt = now;
      }
    } else if (_leftWinkDipActive) {
      if (leftEye > reopenThresh && rightEye > reopenThresh) {
        final dur = now.difference(_leftWinkDipAt ?? now);
        if (dur <= const Duration(milliseconds: 750)) {
          quickLeft = true;
        }
        _leftWinkDipActive = false;
        _leftWinkDipAt = null;
      } else if (now.difference(_leftWinkDipAt ?? now) >
          const Duration(milliseconds: 850)) {
        _leftWinkDipActive = false;
        _leftWinkDipAt = null;
      }
    }

    if (isWinkingRightNow) {
      if (!_rightWinkDipActive) {
        _rightWinkDipActive = true;
        _rightWinkDipAt = now;
      }
    } else if (_rightWinkDipActive) {
      if (rightEye > reopenThresh && leftEye > reopenThresh) {
        final dur = now.difference(_rightWinkDipAt ?? now);
        if (dur <= const Duration(milliseconds: 750)) {
          quickRight = true;
        }
        _rightWinkDipActive = false;
        _rightWinkDipAt = null;
      } else if (now.difference(_rightWinkDipAt ?? now) >
          const Duration(milliseconds: 850)) {
        _rightWinkDipActive = false;
        _rightWinkDipAt = null;
      }
    }

    return (quickLeft, quickRight);
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _isSwitchingCamera || !mounted) return;
    // Giữ nhịp gọi AI ~15 lần/giây (65ms) để luồng chính Android không bao giờ bị quá tải (ANR),
    // trong khi vòng lặp Ticker vẫn nội suy Filter AR mượt ở 60 FPS!
    final submitNow = DateTime.now();
    if (submitNow.difference(_lastAiSubmitTime).inMilliseconds < 65) return;
    _lastAiSubmitTime = submitNow;
    _isProcessingFrame = true;

    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) return;

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted || _isSwitchingCamera) return;

      final now = DateTime.now();
      final int sensorOrientation =
          _cameraController?.description.sensorOrientation ?? 270;
      final bool isRotated =
          sensorOrientation == 90 || sensorOrientation == 270;
      final double uprightW =
          isRotated ? image.height.toDouble() : image.width.toDouble();
      final double uprightH =
          isRotated ? image.width.toDouble() : image.height.toDouble();

      if (faces.isEmpty) {
        _targetFaceData = null;
        _isCurrentlyMatching = false;
        if (_statusNotifier.value != 'Không thấy khuôn mặt') {
          _statusNotifier.value = 'Không thấy khuôn mặt';
        }
        return;
      }

      Face face = faces.first;
      for (final f in faces.skip(1)) {
        if (f.boundingBox.width * f.boundingBox.height >
            face.boundingBox.width * face.boundingBox.height) {
          face = f;
        }
      }

      final extracted = _extractTargetOverlay(face, uprightW, uprightH);
      final targetData = extracted.$1;
      final double rawLeftEye = extracted.$2;
      final double rawRightEye = extracted.$3;
      _targetFaceData = targetData;

      final evalResult = _evaluateFace(
        targetData,
        rawLeftEye,
        rawRightEye,
        now,
      );
      final String nextStatus = evalResult.$1;
      final bool matched = evalResult.$2;
      final bool instantPass = evalResult.$3;

      if (_statusNotifier.value != nextStatus) {
        _statusNotifier.value = nextStatus;
      }

      if (_isPlaying && !_isPaused && instantPass) {
        _isCurrentlyMatching = false;
        _holdMs = 0.0;
        _holdProgressNotifier.value = 0.0;
        setState(_onRoundSuccess);
      } else {
        _isCurrentlyMatching = matched;
      }
    } catch (e) {
      debugPrint('Lỗi nhận diện: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  (SmoothedFaceData, double, double) _extractTargetOverlay(
    Face face,
    double uprightW,
    double uprightH,
  ) {
    final rect = face.boundingBox;
    final Rect targetBox = Rect.fromLTRB(
      (1.0 - rect.right / uprightW).clamp(0.0, 1.0),
      (rect.top / uprightH).clamp(0.0, 1.0),
      (1.0 - rect.left / uprightW).clamp(0.0, 1.0),
      (rect.bottom / uprightH).clamp(0.0, 1.0),
    );

    final lmLeft = face.landmarks[FaceLandmarkType.leftEye]?.position;
    final lmRight = face.landmarks[FaceLandmarkType.rightEye]?.position;
    final lmNose = face.landmarks[FaceLandmarkType.noseBase]?.position;

    final Offset? rawEyeA = lmLeft != null
        ? Offset(1.0 - lmLeft.x / uprightW, lmLeft.y / uprightH)
        : null;
    final Offset? rawEyeB = lmRight != null
        ? Offset(1.0 - lmRight.x / uprightW, lmRight.y / uprightH)
        : null;
    final Offset? targetNose = lmNose != null
        ? Offset(1.0 - lmNose.x / uprightW, lmNose.y / uprightH)
        : null;

    final double rawProbA = face.leftEyeOpenProbability ?? -1;
    final double rawProbB = face.rightEyeOpenProbability ?? -1;

    Offset? leftScreenEye;
    Offset? rightScreenEye;
    double userLeftEyeRaw = rawProbB;
    double userRightEyeRaw = rawProbA;

    if (rawEyeA != null && rawEyeB != null) {
      if (rawEyeA.dx <= rawEyeB.dx) {
        leftScreenEye = rawEyeA;
        rightScreenEye = rawEyeB;
        userLeftEyeRaw = rawProbB;
        userRightEyeRaw = rawProbA;
      } else {
        leftScreenEye = rawEyeB;
        rightScreenEye = rawEyeA;
        userLeftEyeRaw = rawProbA;
        userRightEyeRaw = rawProbB;
      }
    }

    // 1. Kết hợp góc nghiêng 2D từ 2 mắt & góc 3D headEulerAngleZ của ML Kit để cực kỳ ổn định
    final double? rawEulerZ = face.headEulerAngleZ;
    double measuredTiltDeg;

    if (leftScreenEye != null && rightScreenEye != null) {
      final double eyeDx = (rightScreenEye.dx - leftScreenEye.dx) * uprightW;
      final double eyeDy = (rightScreenEye.dy - leftScreenEye.dy) * uprightH;
      final double eyeTiltDeg = atan2(eyeDy, max(1.0, eyeDx)) * 180 / pi;

      if (rawEulerZ != null &&
          eyeTiltDeg.abs() > 6.0 &&
          rawEulerZ.abs() > 6.0) {
        // Tự động đồng bộ dấu của EulerZ theo chiều nghiêng thực tế trên màn hình gương
        _eulerZSign = (eyeTiltDeg.sign == rawEulerZ.sign) ? 1.0 : -1.0;
      }

      if (rawEulerZ != null && eyeDx > uprightW * 0.08) {
        // Kết hợp 65% Landmark 2 mắt + 35% Pose 3D EulerZ giúp chống nhiễu khi quay mặt nhẹ
        measuredTiltDeg = 0.65 * eyeTiltDeg + 0.35 * (rawEulerZ * _eulerZSign);
      } else {
        measuredTiltDeg = eyeTiltDeg;
      }
    } else {
      measuredTiltDeg = (rawEulerZ ?? 0.0) * _eulerZSign;
    }

    // Làm mượt EMA góc nghiêng đầu (loại bỏ nhiễu rung 1-2 frame)
    _smoothTiltDeg = _smoothTiltDeg * 0.32 + measuredTiltDeg * 0.68;

    // Tự cân bằng độ lệch cầm máy nhẹ (±3.5°) khi người chơi đang giữ đầu thẳng
    final bool isTiltChallenge =
        _currentTarget == TargetExpression.tiltLeft ||
        _currentTarget == TargetExpression.tiltRight;
    if (!isTiltChallenge && _smoothTiltDeg.abs() < 4.5) {
      _neutralTiltBias =
          (_neutralTiltBias * 0.96 + _smoothTiltDeg * 0.04).clamp(-3.5, 3.5);
    }

    // 2. Cập nhật baseline độ mở mắt tự nhiên khi 2 mắt đang mở bình thường và đầu thẳng
    if (userLeftEyeRaw > 0.38 &&
        userRightEyeRaw > 0.38 &&
        (userLeftEyeRaw - userRightEyeRaw).abs() < 0.14 &&
        _smoothTiltDeg.abs() < 9.0) {
      final double avgOpen = (userLeftEyeRaw + userRightEyeRaw) * 0.5;
      _eyeOpenBaseline =
          (_eyeOpenBaseline * 0.94 + avgOpen * 0.06).clamp(0.46, 0.92);
    }

    // Làm mượt nhanh xác suất mở mắt cho nhận diện nháy 1 mắt ổn định
    if (userLeftEyeRaw >= 0) {
      _smoothLeftEye = _smoothLeftEye < 0
          ? userLeftEyeRaw
          : (_smoothLeftEye * 0.30 + userLeftEyeRaw * 0.70);
    }
    if (userRightEyeRaw >= 0) {
      _smoothRightEye = _smoothRightEye < 0
          ? userRightEyeRaw
          : (_smoothRightEye * 0.30 + userRightEyeRaw * 0.70);
    }

    final data = SmoothedFaceData(
      normalizedBox: targetBox,
      leftScreenEye: leftScreenEye,
      rightScreenEye: rightScreenEye,
      noseScreenPos: targetNose,
      leftEyeOpen: _smoothLeftEye >= 0 ? _smoothLeftEye : userLeftEyeRaw,
      rightEyeOpen: _smoothRightEye >= 0 ? _smoothRightEye : userRightEyeRaw,
      smileProb: face.smilingProbability ?? -1,
      tiltRad: _smoothTiltDeg * pi / 180,
      pulsePhase: _pulsePhase,
    );

    return (data, userLeftEyeRaw, userRightEyeRaw);
  }

  (String, bool, bool) _evaluateFace(
    SmoothedFaceData data,
    double rawLeftEye,
    double rawRightEye,
    DateTime now,
  ) {
    final bool sens = _settings.highSensitivity;
    final double smileProb = data.smileProb;
    final double leftEye = data.leftEyeOpen;
    final double rightEye = data.rightEyeOpen;
    final double tiltDeg = _smoothTiltDeg - _neutralTiltBias;

    // 1. Chớp 2 mắt dùng dữ liệu thô để không bỏ lỡ cú chớp mắt cực nhanh
    final bool blinkJustHappened = _detectBlink(rawLeftEye, rawRightEye, now);

    // 2. Nháy 1 mắt tự thích nghi với độ mở mắt của từng người + cho phép mắt còn lại hơi nheo tự nhiên
    final double winkClosedThresh =
        (_eyeOpenBaseline * (sens ? 0.66 : 0.56)).clamp(0.24, 0.44);
    final double winkOpenFloor =
        (_eyeOpenBaseline * (sens ? 0.44 : 0.50)).clamp(0.28, 0.48);
    final double winkDiffMin = sens ? 0.14 : 0.18;

    // Khi nghiêng đầu quá mạnh (> 17°), bộ phân loại mắt của ML Kit dễ báo ảo 1 mắt đóng -> chặn báo ảo
    final bool isWinkChallenge =
        _currentTarget == TargetExpression.winkLeft ||
        _currentTarget == TargetExpression.winkRight;
    final double maxTiltForWink = isWinkChallenge ? 22.0 : 15.0;
    final bool headUprightForWink = tiltDeg.abs() <= maxTiltForWink;

    // Kiểm tra cả giá trị tức thời (raw) và giá trị mượt (smooth) để bắt được cả nháy nhanh lẫn nháy giữ
    final bool leftClosed = leftEye >= 0 &&
        (leftEye < winkClosedThresh || rawLeftEye < winkClosedThresh * 0.9);
    final bool rightClosed = rightEye >= 0 &&
        (rightEye < winkClosedThresh || rawRightEye < winkClosedThresh * 0.9);

    final bool isWinkLeft = headUprightForWink &&
        leftClosed &&
        rightEye >= winkOpenFloor &&
        ((rightEye - leftEye) >= winkDiffMin ||
            (rawRightEye - rawLeftEye) >= winkDiffMin + 0.04 ||
            (leftEye < 0.20 && rightEye > 0.32));

    final bool isWinkRight = headUprightForWink &&
        rightClosed &&
        leftEye >= winkOpenFloor &&
        ((leftEye - rightEye) >= winkDiffMin ||
            (rawLeftEye - rawRightEye) >= winkDiffMin + 0.04 ||
            (rightEye < 0.20 && leftEye > 0.32));

    final quickWinks = _detectQuickSingleWink(
      isWinkLeft,
      isWinkRight,
      rawLeftEye,
      rawRightEye,
      now,
    );
    final bool quickWinkLeft = quickWinks.$1;
    final bool quickWinkRight = quickWinks.$2;

    // 3. Ngưỡng nghiêng đầu vừa phải, dễ thực hiện mà không mỏi cổ
    final double tiltThreshold = sens ? 8.5 : 10.5;
    final bool isTiltingLeft = tiltDeg < -tiltThreshold;
    final bool isTiltingRight = tiltDeg > tiltThreshold;

    final double smileThreshold = sens ? 0.45 : 0.56;
    final bool isTiltTarget =
        _currentTarget == TargetExpression.tiltLeft ||
        _currentTarget == TargetExpression.tiltRight;

    String status;
    if (blinkJustHappened) {
      status = 'Vừa chớp mắt!';
    } else if (isTiltTarget && isTiltingLeft) {
      status = 'Đang nghiêng đầu trái (${tiltDeg.abs().round()}°)';
    } else if (isTiltTarget && isTiltingRight) {
      status = 'Đang nghiêng đầu phải (${tiltDeg.abs().round()}°)';
    } else if (isWinkLeft || quickWinkLeft) {
      status = 'Đang nháy mắt trái';
    } else if (isWinkRight || quickWinkRight) {
      status = 'Đang nháy mắt phải';
    } else if (isTiltingLeft) {
      status = 'Đang nghiêng đầu trái (${tiltDeg.abs().round()}°)';
    } else if (isTiltingRight) {
      status = 'Đang nghiêng đầu phải (${tiltDeg.abs().round()}°)';
    } else if (smileProb > smileThreshold) {
      status = 'Đang cười tươi';
    } else {
      status = 'Đang giữ mặt nghiêm túc';
    }

    switch (_currentTarget) {
      case TargetExpression.smile:
        return (status, smileProb > smileThreshold, false);
      case TargetExpression.neutral:
        final bool eyesOpen =
            (leftEye < 0 || leftEye > 0.35) &&
            (rightEye < 0 || rightEye > 0.35);
        return (
          status,
          smileProb >= 0 &&
              smileProb < 0.24 &&
              tiltDeg.abs() <= tiltThreshold &&
              eyesOpen,
          false,
        );
      case TargetExpression.blink:
        return (status, blinkJustHappened, blinkJustHappened);
      case TargetExpression.winkLeft:
        // Qua vòng nếu giữ nháy ~200ms HOẶC nháy nhanh 1 mắt rồi mở lại
        return (status, isWinkLeft || quickWinkLeft, quickWinkLeft);
      case TargetExpression.winkRight:
        return (status, isWinkRight || quickWinkRight, quickWinkRight);
      case TargetExpression.tiltLeft:
        return (status, isTiltingLeft, false);
      case TargetExpression.tiltRight:
        return (status, isTiltingRight, false);
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    final controller = _cameraController;
    if (controller == null || image.planes.isEmpty) return null;
    final rotation = InputImageRotationValue.fromRawValue(
      controller.description.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final Uint8List bytes;
    if (image.planes.length == 1) {
      bytes = image.planes.first.bytes;
    } else {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      bytes = allBytes.done().buffer.asUint8List();
    }

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  void _triggerFlash(Color color) {
    _flashTimer?.cancel();
    _flashColor = color;
    _flashTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) {
        setState(() => _flashColor = null);
      }
    });
  }

  void _startGame() {
    _vibrateLight();
    _gameClockTimer?.cancel();

    setState(() {
      _isPlaying = true;
      _hasPlayedOnce = true;
      _isPaused = false;
      _score = 0;
      _combo = 0;
      _lives = _settings.difficulty.maxLives;
      _totalTimeLeft = 60;
      _nextRound();
    });

    if (_settings.gameMode == GameMode.timeAttack) {
      _gameClockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || !_isPlaying) {
          timer.cancel();
          return;
        }
        if (_isPaused) return;

        setState(() {
          if (_totalTimeLeft > 1) {
            _totalTimeLeft--;
          } else {
            _totalTimeLeft = 0;
            _vibrateHeavy();
            _endGame();
          }
        });
      });
    }
  }

  void _nextRound() {
    _roundTimer?.cancel();
    final options =
        TargetExpression.values.where((e) => e != _currentTarget).toList();
    _currentTarget = options[Random().nextInt(options.length)];
    _timeLeft = _settings.difficulty.roundSeconds;
    _holdMs = 0.0;
    _isCurrentlyMatching = false;
    _holdProgressNotifier.value = 0.0;
    _eyesClosedDuringBlink = false;
    _eyesClosedAt = null;
    _leftWinkDipActive = false;
    _leftWinkDipAt = null;
    _rightWinkDipActive = false;
    _rightWinkDipAt = null;

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      if (_isPaused) return;

      setState(() {
        if (_timeLeft > 1) {
          _timeLeft--;
        } else {
          _vibrateHeavy();
          _triggerFlash(Colors.redAccent);
          _combo = 0;

          if (_settings.gameMode == GameMode.classic) {
            _lives--;
            if (_lives <= 0) {
              _endGame();
            } else {
              _nextRound();
            }
          } else {
            _nextRound();
          }
        }
      });
    });
  }

  void _onRoundSuccess() {
    _vibrateMedium();
    _triggerFlash(Colors.greenAccent);
    _combo++;
    final int bonus = min(20, (_combo - 1) * 5);
    _score += 10 + bonus;
    if (_score > _highScore) {
      _highScore = _score;
    }
    _nextRound();
  }

  void _endGame() {
    _roundTimer?.cancel();
    _gameClockTimer?.cancel();
    if (_score > _highScore) {
      _highScore = _score;
    }
    _isPlaying = false;
    _isCurrentlyMatching = false;
    _holdMs = 0.0;
    _holdProgressNotifier.value = 0.0;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _renderTicker.dispose();
    _roundTimer?.cancel();
    _gameClockTimer?.cancel();
    _flashTimer?.cancel();
    _faceOverlayNotifier.dispose();
    _fpsNotifier.dispose();
    _statusNotifier.dispose();
    _holdProgressNotifier.dispose();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pSize = _cameraController?.value.previewSize;
    final double previewW = pSize?.height ?? 480;
    final double previewH = pSize?.width ?? 640;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera full màn hình + Lớp vẽ AR chạy độc lập 60 FPS trên GPU
          if (_isCameraReady && _cameraController != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: previewW,
                height: previewH,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: Transform.flip(
                        flipX: _settings.mirrorCamera,
                        child: CameraPreview(_cameraController!),
                      ),
                    ),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: FaceFilterPainter(
                          overlayListenable: _faceOverlayNotifier,
                          accentColor: _currentTarget.color,
                          filterStyle: _settings.filterStyle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_cameraError != null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.videocam_off,
                    color: Colors.white54,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _cameraError!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () =>
                        _initFrontCamera(hd: _settings.hdCamera, firstInit: false),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Mở lại Camera'),
                  ),
                ],
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // 2. Viền lóe xanh/đỏ phản hồi kết quả
          if (_flashColor != null)
            IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _flashColor!.withValues(alpha: 0.85),
                    width: 6,
                  ),
                ),
              ),
            ),

          // 3. Lớp HUD game
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Điểm: $_score',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (_combo >= 2) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '🔥x$_combo',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.amberAccent,
                                    ),
                                  ),
                                ],
                                if (_settings.showFps) ...[
                                  const SizedBox(width: 8),
                                  ValueListenableBuilder<int>(
                                    valueListenable: _fpsNotifier,
                                    builder: (_, fps, _) => Text(
                                      '$fps FPS',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.greenAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.58),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: _settings.gameMode == GameMode.classic
                                ? Row(
                                    children: List.generate(
                                      _settings.difficulty.maxLives,
                                      (index) => Icon(
                                        index < _lives
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        color: Colors.redAccent,
                                        size: 20,
                                      ),
                                    ),
                                  )
                                : Row(
                                    children: [
                                      const Icon(
                                        Icons.timer,
                                        color: Colors.cyanAccent,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${_totalTimeLeft}s',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.black.withValues(alpha: 0.58),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _openSettings,
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Tooltip(
                                  message: 'Cài đặt',
                                  child: Icon(
                                    Icons.settings,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_isPlaying)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _currentTarget.color,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _currentTarget.icon,
                                size: 34,
                                color: _currentTarget.color,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  _currentTarget.label,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                '${_timeLeft}s',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ValueListenableBuilder<double>(
                                  valueListenable: _holdProgressNotifier,
                                  builder: (_, progress, _) =>
                                      LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 8,
                                        borderRadius: BorderRadius.circular(8),
                                        backgroundColor: Colors.white24,
                                        color: _currentTarget.color,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 24,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _hasPlayedOnce
                                    ? 'Kết thúc ván chơi!\nTổng điểm: $_score'
                                    : 'Thử Thách Biểu Cảm AR',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '🏆 Kỷ lục: $_highScore  •  ${_settings.difficulty.label}  •  ${_settings.filterStyle.label}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.amberAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed:
                                        _isCameraReady ? _startGame : null,
                                    icon: const Icon(Icons.play_arrow),
                                    label: Text(
                                      _hasPlayedOnce
                                          ? 'Chơi lại'
                                          : 'Bắt đầu chơi',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: _openSettings,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white38,
                                      ),
                                    ),
                                    icon: const Icon(Icons.tune, size: 18),
                                    label: const Text('Cài đặt'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  if (_isPlaying) const Spacer(),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ValueListenableBuilder<String>(
                      valueListenable: _statusNotifier,
                      builder: (_, status, _) => Text(
                        'Trạng thái: $status',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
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
}
