import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class AnimatedAppLogo extends StatefulWidget {
  const AnimatedAppLogo({
    super.key,
    this.size = 140,
    this.duration = const Duration(milliseconds: 1700),
    this.onCompleted,
  });

  final double size;
  final Duration duration;
  final VoidCallback? onCompleted;

  @override
  State<AnimatedAppLogo> createState() => _AnimatedAppLogoState();
}

class _AnimatedAppLogoState extends State<AnimatedAppLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onCompleted?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) =>
            CustomPaint(painter: _LogoPainter(_controller.value)),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t);

  final double t;

  static const double _vb = 200;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _vb;
    canvas.scale(scale, scale);

    final bg = _curve(t, 0.00, 0.35, Curves.easeOutBack);
    final road = _curve(t, 0.30, 0.65, Curves.easeOutCubic);
    final d1 = _curve(t, 0.55, 0.75, Curves.easeOutBack);
    final d2 = _curve(t, 0.65, 0.82, Curves.easeOutBack);
    final d3 = _curve(t, 0.75, 0.90, Curves.easeOutBack);
    final d4 = _curve(t, 0.85, 1.00, Curves.easeOutBack);

    _paintBackground(canvas, bg);
    if (road > 0) _paintRoad(canvas, road);
    _paintDash(canvas, 93, 140, 14, 22, 7, d1);
    _paintDash(canvas, 94.5, 108, 11, 17, 5.5, d2);
    _paintDash(canvas, 96, 82, 8, 13, 4, d3);
    _paintDash(canvas, 97, 62, 6, 10, 3, d4);
  }

  void _paintBackground(Canvas canvas, double tBg) {
    if (tBg <= 0) return;
    final s = 0.78 + 0.22 * tBg;
    canvas.save();
    canvas.translate(_vb / 2, _vb / 2);
    canvas.scale(s, s);
    canvas.translate(-_vb / 2, -_vb / 2);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, _vb, _vb),
      const Radius.circular(44),
    );
    canvas.drawRRect(rect, Paint()..color = _alpha(AppColors.primary, tBg));
    canvas.restore();
  }

  void _paintRoad(Canvas canvas, double tRoad) {
    final road = Path()
      ..moveTo(50, 172)
      ..quadraticBezierTo(40, 172, 42, 164)
      ..lineTo(84, 56)
      ..quadraticBezierTo(86, 50, 92, 50)
      ..lineTo(108, 50)
      ..quadraticBezierTo(114, 50, 116, 56)
      ..lineTo(158, 164)
      ..quadraticBezierTo(160, 172, 150, 172)
      ..close();

    canvas.save();
    final revealH = (172 - 50) * tRoad;
    canvas.clipRect(Rect.fromLTWH(0, 172 - revealH, _vb, revealH));
    canvas.drawPath(road, Paint()..color = AppColors.black);
    canvas.restore();
  }

  void _paintDash(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    double r,
    double tDash,
  ) {
    if (tDash <= 0) return;
    final cx = x + w / 2;
    final cy = y + h / 2;
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(tDash, tDash);
    canvas.translate(-cx, -cy);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(r),
    );
    canvas.drawRRect(rect, Paint()..color = _alpha(AppColors.primary, tDash));
    canvas.restore();
  }

  double _curve(double t, double start, double end, Curve curve) {
    if (t <= start) return 0;
    if (t >= end) return 1;
    return curve.transform((t - start) / (end - start)).clamp(0.0, 1.0);
  }

  Color _alpha(Color base, double a) => Color.fromARGB(
    (255 * a.clamp(0.0, 1.0)).round(),
    (base.r * 255).round(),
    (base.g * 255).round(),
    (base.b * 255).round(),
  );

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.t != t;
}
