import 'dart:math';
import 'package:do_an/game_settings.dart';
import 'package:flutter/material.dart';

class SmoothedFaceData {
  final Rect normalizedBox; // Tọa độ 0..1 đã lật gương trên màn hình
  final Offset? leftScreenEye; // Mắt bên trái trên màn hình gương (0..1)
  final Offset? rightScreenEye; // Mắt bên phải trên màn hình gương (0..1)
  final Offset? noseScreenPos; // Đỉnh mũi trên màn hình gương (0..1)
  final double leftEyeOpen;
  final double rightEyeOpen;
  final double smileProb;
  final double tiltRad; // Góc nghiêng của khuôn mặt trên màn hình gương
  final double pulsePhase; // Pha hiệu ứng thở mượt ở 60 FPS

  const SmoothedFaceData({
    required this.normalizedBox,
    this.leftScreenEye,
    this.rightScreenEye,
    this.noseScreenPos,
    required this.leftEyeOpen,
    required this.rightEyeOpen,
    required this.smileProb,
    required this.tiltRad,
    this.pulsePhase = 0.0,
  });

  SmoothedFaceData lerpTo(SmoothedFaceData target, double t, double nextPhase) {
    return SmoothedFaceData(
      normalizedBox:
          Rect.lerp(normalizedBox, target.normalizedBox, t) ??
          target.normalizedBox,
      leftScreenEye: (leftScreenEye != null && target.leftScreenEye != null)
          ? Offset.lerp(leftScreenEye, target.leftScreenEye, t)
          : target.leftScreenEye,
      rightScreenEye: (rightScreenEye != null && target.rightScreenEye != null)
          ? Offset.lerp(rightScreenEye, target.rightScreenEye, t)
          : target.rightScreenEye,
      noseScreenPos: (noseScreenPos != null && target.noseScreenPos != null)
          ? Offset.lerp(noseScreenPos, target.noseScreenPos, t)
          : target.noseScreenPos,
      leftEyeOpen: leftEyeOpen >= 0 && target.leftEyeOpen >= 0
          ? leftEyeOpen + (target.leftEyeOpen - leftEyeOpen) * t
          : target.leftEyeOpen,
      rightEyeOpen: rightEyeOpen >= 0 && target.rightEyeOpen >= 0
          ? rightEyeOpen + (target.rightEyeOpen - rightEyeOpen) * t
          : target.rightEyeOpen,
      smileProb: smileProb >= 0 && target.smileProb >= 0
          ? smileProb + (target.smileProb - smileProb) * t
          : target.smileProb,
      tiltRad: tiltRad + (target.tiltRad - tiltRad) * t,
      pulsePhase: nextPhase,
    );
  }
}

class FaceFilterPainter extends CustomPainter {
  final ValueNotifier<SmoothedFaceData?> overlayListenable;
  final Color accentColor;
  final ArFilterStyle filterStyle;

  FaceFilterPainter({
    required this.overlayListenable,
    required this.accentColor,
    required this.filterStyle,
  }) : super(repaint: overlayListenable);

  @override
  void paint(Canvas canvas, Size size) {
    if (filterStyle == ArFilterStyle.none) return;
    final data = overlayListenable.value;
    if (data == null) return;

    final faceRect = Rect.fromLTRB(
      data.normalizedBox.left * size.width,
      data.normalizedBox.top * size.height,
      data.normalizedBox.right * size.width,
      data.normalizedBox.bottom * size.height,
    );

    _drawCornerBrackets(canvas, faceRect, data.pulsePhase);

    Offset eyesCenter;
    double eyeDistance;
    if (data.leftScreenEye != null && data.rightScreenEye != null) {
      final leftPt = Offset(
        data.leftScreenEye!.dx * size.width,
        data.leftScreenEye!.dy * size.height,
      );
      final rightPt = Offset(
        data.rightScreenEye!.dx * size.width,
        data.rightScreenEye!.dy * size.height,
      );
      eyesCenter = (leftPt + rightPt) / 2;
      eyeDistance = (rightPt - leftPt).distance;
    } else {
      eyesCenter = Offset(
        faceRect.center.dx,
        faceRect.top + faceRect.height * 0.37,
      );
      eyeDistance = faceRect.width * 0.42;
    }

    switch (filterStyle) {
      case ArFilterStyle.glasses:
        _drawCyberGlasses(canvas, data, eyesCenter, eyeDistance);
        break;
      case ArFilterStyle.crown:
        _drawCrown(canvas, data, faceRect, eyesCenter, eyeDistance);
        break;
      case ArFilterStyle.cat:
        _drawNeonCat(canvas, size, data, faceRect, eyesCenter, eyeDistance);
        break;
      case ArFilterStyle.scifiHud:
        _drawScifiHudMeters(canvas, data, faceRect);
        break;
      case ArFilterStyle.none:
        break;
    }
  }

  void _drawCornerBrackets(Canvas canvas, Rect faceRect, double phase) {
    // Nhịp thở mượt ở 60 FPS cho 4 góc khung AI
    final double pulse = 1.0 + 0.03 * sin(phase);
    final Rect r = Rect.fromCenter(
      center: faceRect.center,
      width: faceRect.width * pulse,
      height: faceRect.height * pulse,
    );

    final cornerPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double cLen = (r.width * 0.14).clamp(14.0, 28.0);
    canvas.drawLine(r.topLeft, r.topLeft + Offset(cLen, 0), cornerPaint);
    canvas.drawLine(r.topLeft, r.topLeft + Offset(0, cLen), cornerPaint);
    canvas.drawLine(r.topRight, r.topRight + Offset(-cLen, 0), cornerPaint);
    canvas.drawLine(r.topRight, r.topRight + Offset(0, cLen), cornerPaint);
    canvas.drawLine(r.bottomLeft, r.bottomLeft + Offset(cLen, 0), cornerPaint);
    canvas.drawLine(r.bottomLeft, r.bottomLeft + Offset(0, -cLen), cornerPaint);
    canvas.drawLine(
      r.bottomRight,
      r.bottomRight + Offset(-cLen, 0),
      cornerPaint,
    );
    canvas.drawLine(
      r.bottomRight,
      r.bottomRight + Offset(0, -cLen),
      cornerPaint,
    );
  }

  void _drawCyberGlasses(
    Canvas canvas,
    SmoothedFaceData data,
    Offset eyesCenter,
    double eyeDistance,
  ) {
    canvas.save();
    canvas.translate(eyesCenter.dx, eyesCenter.dy);
    canvas.rotate(data.tiltRad);

    final double glassW = max(24.0, eyeDistance * 0.82);
    final double glassH = glassW * 0.46;
    final double halfSpan = eyeDistance * 0.5;

    final glassFill = Paint()..color = Colors.black.withValues(alpha: 0.72);
    final glassBorder = Paint()
      ..color = accentColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Co giãn mượt độ mở tròng kính theo xác suất mở mắt ở 60 FPS
    final double leftScaleY = data.leftEyeOpen >= 0
        ? (data.leftEyeOpen < 0.34 ? 0.25 : 1.0)
        : 1.0;
    final double rightScaleY = data.rightEyeOpen >= 0
        ? (data.rightEyeOpen < 0.34 ? 0.25 : 1.0)
        : 1.0;

    final leftLens = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(-halfSpan, 0),
        width: glassW,
        height: glassH * leftScaleY,
      ),
      const Radius.circular(7),
    );
    final rightLens = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(halfSpan, 0),
        width: glassW,
        height: glassH * rightScaleY,
      ),
      const Radius.circular(7),
    );

    canvas.drawRRect(leftLens, glassFill);
    canvas.drawRRect(rightLens, glassFill);
    canvas.drawRRect(leftLens, glassBorder);
    canvas.drawRRect(rightLens, glassBorder);

    final double bridgeLeft = -halfSpan + glassW / 2;
    final double bridgeRight = halfSpan - glassW / 2;
    if (bridgeRight > bridgeLeft) {
      canvas.drawLine(
        Offset(bridgeLeft, 0),
        Offset(bridgeRight, 0),
        glassBorder,
      );
    }

    canvas.restore();
  }

  void _drawCrown(
    Canvas canvas,
    SmoothedFaceData data,
    Rect faceRect,
    Offset eyesCenter,
    double eyeDistance,
  ) {
    canvas.save();
    canvas.translate(eyesCenter.dx, eyesCenter.dy);
    canvas.rotate(data.tiltRad);

    final double hover = sin(data.pulsePhase) * 3.0;
    final double crownW = max(48.0, eyeDistance * 1.55);
    final double crownH = crownW * 0.52;
    final double baseY = -eyeDistance * 0.92 + hover;

    final path = Path()
      ..moveTo(-crownW * 0.44, baseY)
      ..lineTo(-crownW * 0.52, baseY - crownH * 0.85)
      ..lineTo(-crownW * 0.22, baseY - crownH * 0.42)
      ..lineTo(0, baseY - crownH)
      ..lineTo(crownW * 0.22, baseY - crownH * 0.42)
      ..lineTo(crownW * 0.52, baseY - crownH * 0.85)
      ..lineTo(crownW * 0.44, baseY)
      ..close();

    final fillPaint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = Colors.orangeAccent
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    final gemPaint = Paint()..color = accentColor;
    canvas.drawCircle(Offset(0, baseY - crownH), 5, gemPaint);
    canvas.drawCircle(
      Offset(-crownW * 0.52, baseY - crownH * 0.85),
      4,
      gemPaint,
    );
    canvas.drawCircle(
      Offset(crownW * 0.52, baseY - crownH * 0.85),
      4,
      gemPaint,
    );

    canvas.restore();
  }

  void _drawNeonCat(
    Canvas canvas,
    Size size,
    SmoothedFaceData data,
    Rect faceRect,
    Offset eyesCenter,
    double eyeDistance,
  ) {
    final neonPink = Paint()
      ..color = Colors.pinkAccent
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final innerEarFill = Paint()
      ..color = Colors.pinkAccent.withValues(alpha: 0.32)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(eyesCenter.dx, eyesCenter.dy);
    canvas.rotate(data.tiltRad);

    final double earTwitch = sin(data.pulsePhase * 1.3) * 2.0;
    final double earBaseY = -eyeDistance * 0.85;
    final double earW = eyeDistance * 0.52;
    final double earH = eyeDistance * 0.62;

    final leftEar = Path()
      ..moveTo(-eyeDistance * 0.95, earBaseY + earH * 0.25)
      ..lineTo(-eyeDistance * 0.88 - earTwitch, earBaseY - earH)
      ..lineTo(-eyeDistance * 0.35, earBaseY)
      ..close();

    final rightEar = Path()
      ..moveTo(eyeDistance * 0.95, earBaseY + earH * 0.25)
      ..lineTo(eyeDistance * 0.88 + earTwitch, earBaseY - earH)
      ..lineTo(eyeDistance * 0.35, earBaseY)
      ..close();

    canvas.drawPath(leftEar, innerEarFill);
    canvas.drawPath(rightEar, innerEarFill);
    canvas.drawPath(leftEar, neonPink);
    canvas.drawPath(rightEar, neonPink);
    canvas.restore();

    final Offset nosePt = data.noseScreenPos != null
        ? Offset(
            data.noseScreenPos!.dx * size.width,
            data.noseScreenPos!.dy * size.height,
          )
        : Offset(eyesCenter.dx, eyesCenter.dy + eyeDistance * 0.58);

    canvas.save();
    canvas.translate(nosePt.dx, nosePt.dy);
    canvas.rotate(data.tiltRad);

    final double noseR = max(6.0, earW * 0.22);
    final nosePath = Path()
      ..moveTo(-noseR, -noseR * 0.5)
      ..lineTo(noseR, -noseR * 0.5)
      ..lineTo(0, noseR * 0.7)
      ..close();
    canvas.drawPath(
      nosePath,
      Paint()..color = Colors.pinkAccent.withValues(alpha: 0.9),
    );

    final double smileBoost =
        data.smileProb > 0 ? data.smileProb * 0.16 : 0.0;
    final double wStart = eyeDistance * 0.36;
    final double wEnd = eyeDistance * (0.88 + smileBoost);
    for (int i = -1; i <= 1; i++) {
      final double y0 = i * noseR * 0.85;
      final double y1 = i * noseR * 1.45;
      canvas.drawLine(Offset(-wStart, y0), Offset(-wEnd, y1), neonPink);
      canvas.drawLine(Offset(wStart, y0), Offset(wEnd, y1), neonPink);
    }

    canvas.restore();
  }

  void _drawScifiHudMeters(
    Canvas canvas,
    SmoothedFaceData data,
    Rect faceRect,
  ) {
    final double barX = faceRect.right + 12;
    final double barTop = faceRect.top + faceRect.height * 0.15;
    final double barHeight = faceRect.height * 0.7;
    final double smileVal = data.smileProb.clamp(0.0, 1.0);

    final bgPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final fgPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(barX, barTop),
      Offset(barX, barTop + barHeight),
      bgPaint,
    );
    if (smileVal > 0.02) {
      canvas.drawLine(
        Offset(barX, barTop + barHeight * (1 - smileVal)),
        Offset(barX, barTop + barHeight),
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant FaceFilterPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.filterStyle != filterStyle ||
        oldDelegate.overlayListenable != overlayListenable;
  }
}
