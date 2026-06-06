import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';

class IntroSlide extends StatefulWidget {
  const IntroSlide({
    super.key,
    required this.assetPath,
    required this.title,
    required this.subtitle,
    required this.isActive,
  });

  final String assetPath;
  final String title;
  final String subtitle;
  final bool isActive;

  @override
  State<IntroSlide> createState() => _IntroSlideState();
}

class _IntroSlideState extends State<IntroSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: widget.isActive ? 1.0 : 0.0,
    );
    if (widget.isActive) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(IntroSlide old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _controller.forward(from: 0);
    } else if (!widget.isActive && old.isActive) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _illustration(),
          const SizedBox(height: 48),
          _title(),
          const SizedBox(height: 12),
          _subtitle(),
        ],
      ),
    );
  }

  Widget _illustration() {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, _) {
        final t = curve.value;
        return Opacity(
          opacity: t,
          child: Transform.scale(
            scale: 0.85 + 0.15 * t,
            child: SizedBox(
              height: 240,
              child: SvgPicture.asset(widget.assetPath, fit: BoxFit.contain),
            ),
          ),
        );
      },
    );
  }

  Widget _title() {
    return _SlideFade(
      controller: _controller,
      interval: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      child: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: AppColors.black,
          height: 1.2,
        ),
      ),
    );
  }

  Widget _subtitle() {
    return _SlideFade(
      controller: _controller,
      interval: const Interval(0.5, 1.0, curve: Curves.easeOutCubic),
      child: Text(
        widget.subtitle,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 15,
          color: AppColors.grey,
          height: 1.5,
        ),
      ),
    );
  }
}

class _SlideFade extends StatelessWidget {
  const _SlideFade({
    required this.controller,
    required this.interval,
    required this.child,
  });

  final AnimationController controller;
  final Interval interval;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: controller, curve: interval);
    return AnimatedBuilder(
      animation: curve,
      builder: (_, _) => Opacity(
        opacity: curve.value,
        child: Transform.translate(
          offset: Offset(0, (1 - curve.value) * 16),
          child: child,
        ),
      ),
    );
  }
}
