import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';

class LegalInfoPage extends StatelessWidget {
  const LegalInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('legal_title'.tr()),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.lightGrey),
              ),
              child: Column(
                children: [
                  _Tile(
                    icon: PhosphorIconsRegular.shieldCheck,
                    label: 'legal_privacy'.tr(),
                    onTap: () => context.push(RouteNames.legalPrivacy),
                  ),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.only(left: 52),
                    color: AppColors.lightGrey,
                  ),
                  _Tile(
                    icon: PhosphorIconsRegular.fileText,
                    label: 'legal_terms'.tr(),
                    onTap: () => context.push(RouteNames.legalTerms),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              'legal_footer'.tr(),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.grey,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: AppColors.black, size: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                color: AppColors.lightGrey,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
