import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:pinput/pinput.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth/auth_bloc.dart';
import '../../../auth/presentation/widgets/primary_button.dart';
import '../bloc/deletion_cubit.dart';

class AccountDeletionPage extends StatelessWidget {
  const AccountDeletionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DeletionCubit>(),
      child: const _DeletionView(),
    );
  }
}

class _DeletionView extends StatelessWidget {
  const _DeletionView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeletionCubit, DeletionState>(
      listenWhen: (p, n) =>
          p.status != n.status || p.step != n.step,
      listener: (context, state) {
        if (state.step == DeletionStep.done &&
            state.status == DeletionStatus.success) {
          context.read<AuthBloc>().add(const AuthLogoutRequested());
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'account_delete_success'.tr(),
                style: const TextStyle(fontSize: 13),
              ),
              duration: const Duration(milliseconds: 1800),
            ),
          );
          context.go(RouteNames.phone);
          return;
        }
        if (state.status == DeletionStatus.failure ||
            state.status == DeletionStatus.locked) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'error_unknown'.tr(),
                style: const TextStyle(fontSize: 13),
              ),
              duration: const Duration(milliseconds: 1800),
            ),
          );
        }
      },
      builder: (context, state) {
        final loading = state.status == DeletionStatus.loading;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('account_delete'.tr()),
            centerTitle: true,
            titleTextStyle: const TextStyle(
              color: AppColors.black,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          body: state.step == DeletionStep.warning
              ? _WarningStep(state: state, loading: loading)
              : _OtpStep(state: state, loading: loading),
        );
      },
    );
  }
}

class _WarningStep extends StatefulWidget {
  const _WarningStep({required this.state, required this.loading});

  final DeletionState state;
  final bool loading;

  @override
  State<_WarningStep> createState() => _WarningStepState();
}

class _WarningStepState extends State<_WarningStep> {
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reason.text = widget.state.reason ?? '';
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        PhosphorIconsFill.warningCircle,
                        color: AppColors.error,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'account_delete_warn'.tr(),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.charcoal,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'account_delete_reason'.tr(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reason,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 240,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'account_delete_reason_hint'.tr(),
                  ),
                  onChanged: (v) =>
                      context.read<DeletionCubit>().setReason(v),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            children: [
              PrimaryButton(
                label: 'account_delete_send_otp'.tr(),
                loading: widget.loading,
                onPressed: widget.loading
                    ? null
                    : () => context.read<DeletionCubit>().requestOtp(),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text('cancel'.tr()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OtpStep extends StatefulWidget {
  const _OtpStep({required this.state, required this.loading});

  final DeletionState state;
  final bool loading;

  @override
  State<_OtpStep> createState() => _OtpStepState();
}

class _OtpStepState extends State<_OtpStep> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit(String code) {
    if (code.length != ApiConstants.otpLength) return;
    context.read<DeletionCubit>().confirmWithOtp(code);
  }

  @override
  Widget build(BuildContext context) {
    final defaultPin = PinTheme(
      width: 54,
      height: 64,
      textStyle: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        color: AppColors.black,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
    );
    final focusedPin = defaultPin.copyDecorationWith(
      color: Colors.white,
      border: Border.all(color: AppColors.error, width: 2),
    );
    final errorPin = defaultPin.copyDecorationWith(
      color: const Color(0xFFFDECEC),
      border: Border.all(color: AppColors.error, width: 1.5),
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(
              children: [
                Text(
                  'account_delete_otp_title'.tr(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'account_delete_otp_subtitle'.tr(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.grey,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 32),
                Pinput(
                  controller: _controller,
                  focusNode: _focusNode,
                  length: ApiConstants.otpLength,
                  autofocus: true,
                  defaultPinTheme: defaultPin,
                  focusedPinTheme: focusedPin,
                  errorPinTheme: errorPin,
                  forceErrorState:
                      widget.state.status == DeletionStatus.failure,
                  keyboardType: TextInputType.number,
                  pinAnimationType: PinAnimationType.scale,
                  hapticFeedbackType: HapticFeedbackType.lightImpact,
                  separatorBuilder: (_) => const SizedBox(width: 10),
                  onCompleted: _submit,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: PrimaryButton(
            label: 'delete'.tr(),
            loading: widget.loading,
            onPressed: widget.loading
                ? null
                : () => _submit(_controller.text),
          ),
        ),
      ],
    );
  }
}
