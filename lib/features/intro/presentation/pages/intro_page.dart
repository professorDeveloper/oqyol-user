import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/intro_cubit.dart';
import '../widgets/intro_indicators.dart';
import '../widgets/intro_slide.dart';

class IntroPage extends StatelessWidget {
  const IntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<IntroCubit>(),
      child: const _IntroView(),
    );
  }
}

class _IntroView extends StatefulWidget {
  const _IntroView();

  @override
  State<_IntroView> createState() => _IntroViewState();
}

class _IntroViewState extends State<_IntroView> {
  static const _slides = [
    _SlideData(
      asset: 'assets/images/intro1.svg',
      titleKey: 'intro1_title',
      subtitleKey: 'intro1_subtitle',
    ),
    _SlideData(
      asset: 'assets/images/intro2.svg',
      titleKey: 'intro2_title',
      subtitleKey: 'intro2_subtitle',
    ),
    _SlideData(
      asset: 'assets/images/intro3.svg',
      titleKey: 'intro3_title',
      subtitleKey: 'intro3_subtitle',
    ),
  ];

  final _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slides.length - 1;

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    await context.read<IntroCubit>().finish();
    if (!mounted) return;
    context.go(RouteNames.phone);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return IntroSlide(
                    assetPath: s.asset,
                    title: s.titleKey.tr(),
                    subtitle: s.subtitleKey.tr(),
                    isActive: i == _index,
                  );
                },
              ),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _isLast ? 0 : 1,
            child: TextButton(
              onPressed: _isLast ? null : _finish,
              child: Text('skip'.tr()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        children: [
          IntroIndicators(count: _slides.length, index: _index),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _next,
              child: Text(_isLast ? 'get_started'.tr() : 'next'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.asset,
    required this.titleKey,
    required this.subtitleKey,
  });

  final String asset;
  final String titleKey;
  final String subtitleKey;
}
