import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/routing/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/phone_formatter.dart';
import '../../../../auth/domain/entities/auth_user.dart';
import '../../../../auth/presentation/bloc/auth/auth_bloc.dart';
import '../../../../home_address/domain/entities/home_address.dart';
import '../../../../home_address/presentation/bloc/home_address_cubit.dart';
import '../../../../profile/presentation/bloc/profile_cubit.dart';
import '../../../../profile/presentation/pages/edit_profile_page.dart'
    show profileAvatarHeroTag;

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('tab_profile'.tr()),
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: AppColors.black,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: Colors.white,
            onRefresh: () => context.read<ProfileCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              children: [
                _ProfileHeader(state: state),
                const SizedBox(height: 24),
                _SectionLabel(text: 'settings_section'.tr()),
                const SizedBox(height: 8),
                _Section(
                  children: [
                    _StaticRow(
                      icon: PhosphorIconsRegular.globe,
                      label: 'settings_language'.tr(),
                      trailing: 'settings_language_value'.tr(),
                    ),
                    const _RowDivider(),
                    _StaticRow(
                      icon: PhosphorIconsRegular.sun,
                      label: 'settings_theme'.tr(),
                      trailing: 'settings_theme_value'.tr(),
                    ),
                    const _RowDivider(),
                    _Tile(
                      icon: PhosphorIconsRegular.devices,
                      label: 'settings_sessions'.tr(),
                      onTap: () => context.push(RouteNames.sessions),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const _SectionLabel(text: 'Places'),
                const SizedBox(height: 8),
                const _HomeAddressSection(),
                const SizedBox(height: 24),
                _SectionLabel(text: 'info_section'.tr()),
                const SizedBox(height: 8),
                _Section(
                  children: [
                    _Tile(
                      icon: PhosphorIconsRegular.chatCircleText,
                      label: 'My complaints',
                      onTap: () => context.push(RouteNames.disputes),
                    ),
                    const _RowDivider(),
                    _Tile(
                      icon: PhosphorIconsRegular.shieldCheck,
                      label: 'info_legal'.tr(),
                      onTap: () => context.push(RouteNames.legal),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _Section(
                  children: [
                    _Tile(
                      icon: PhosphorIconsRegular.signOut,
                      label: 'logout'.tr(),
                      danger: true,
                      onTap: () => _confirmLogout(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Section(
                  children: [
                    _Tile(
                      icon: PhosphorIconsRegular.userMinus,
                      label: 'account_delete'.tr(),
                      danger: true,
                      onTap: () =>
                          context.push(RouteNames.accountDeletion),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('logout_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('logout'.tr()),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }
}

class _HomeAddressSection extends StatelessWidget {
  const _HomeAddressSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeAddressCubit, HomeAddress?>(
      bloc: sl<HomeAddressCubit>(),
      builder: (context, address) {
        final hasAddress = address != null;
        return _Section(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push(RouteNames.homeAddress),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          PhosphorIconsFill.house,
                          size: 18,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Home',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasAddress ? address.address : 'Not set',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: hasAddress
                                    ? AppColors.charcoal
                                    : AppColors.grey,
                                fontWeight: hasAddress
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasAddress)
                        GestureDetector(
                          onTap: () => _confirmClear(context),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              PhosphorIconsRegular.x,
                              size: 14,
                              color: AppColors.grey,
                            ),
                          ),
                        )
                      else
                        Icon(
                          PhosphorIconsRegular.caretRight,
                          size: 14,
                          color: AppColors.lightGrey,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove home address?'),
        content: const Text(
          'You can set it again any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await sl<HomeAddressCubit>().clear();
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final loading = state.status == ProfileStatus.loading && user == null;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push(RouteNames.editProfile),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Hero(
                    tag: profileAvatarHeroTag,
                    child: _Avatar(user: user, loading: loading),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        PhosphorIconsFill.pencilSimple,
                        size: 10,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (loading)
                      const _SkeletonLine(width: 140, height: 16)
                    else
                      Text(
                        _displayName(user),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                        ),
                      ),
                    const SizedBox(height: 4),
                    if (loading)
                      const _SkeletonLine(width: 110, height: 12)
                    else
                      Text(
                        user?.phone.isNotEmpty == true
                            ? UzPhoneFormatter.pretty(user!.phone)
                            : '—',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.grey,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 16,
                color: AppColors.lightGrey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _displayName(AuthUser? u) {
    if (u == null) return 'Oqyol passenger';
    final full = '${u.firstName} ${u.lastName}'.trim();
    return full.isEmpty ? 'Oqyol passenger' : full;
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, required this.loading});

  final AuthUser? user;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final url = user?.avatarUrl;
    final hasImage = url != null && url.isNotEmpty;
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        image: hasImage
            ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)
            : null,
      ),
      child: hasImage
          ? null
          : loading
              ? const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Icon(
                  PhosphorIconsRegular.user,
                  size: 28,
                  color: AppColors.grey,
                ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.grey,
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(children: children),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.only(left: 52),
      color: AppColors.lightGrey,
    );
  }
}

class _StaticRow extends StatelessWidget {
  const _StaticRow({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          Text(
            trailing,
            style: const TextStyle(fontSize: 14, color: AppColors.grey),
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
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.black;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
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
