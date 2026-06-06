import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class IntroIndicators extends StatelessWidget {
  const IntroIndicators({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 8,
          width: active ? 24 : 8,
          decoration: BoxDecoration(
            color: active ? AppColors.black : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
