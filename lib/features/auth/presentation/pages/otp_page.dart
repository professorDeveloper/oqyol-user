import 'dart:async';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
import 'package:smart_auth/smart_auth.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../args/otp_args.dart';
import '../args/register_args.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/phone/phone_bloc.dart';
import '../bloc/verify/verify_bloc.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/primary_button.dart';

class OtpPage extends StatelessWidget {
  final OtpArgs args;
  const OtpPage({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<PhoneBloc>()),
        BlocProvider(create: (_) => sl<VerifyBloc>()),
      ],
      child: _OtpView(phone: args.phone),
    );
  }
}

class _OtpView extends StatefulWidget {
  final String phone;
  const _OtpView({required this.phone});

  @override
  State<_OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<_OtpView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _timer;
  int _secondsLeft = 60;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _listenForSms();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _listenForSms() async {
    if (!Platform.isAndroid) return;
    try {
      final result = await SmartAuth.instance.getSmsWithUserConsentApi();
      if (!mounted) return;
      final code = result.data?.code;
      if (code != null && code.length == ApiConstants.otpLength) {
        _controller.text = code;
        _submit(code);
      }
    } catch (_) {}
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _submit(String code) {
    if (code.length != ApiConstants.otpLength) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _hasError = false);
    context.read<VerifyBloc>().add(
      VerifyCodeSubmitted(phone: widget.phone, code: code),
    );
  }

  void _resend() {
    _controller.clear();
    _focusNode.requestFocus();
    context.read<PhoneBloc>().add(PhoneSubmitted(widget.phone));
    _startTimer();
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
      border: Border.all(color: AppColors.primary, width: 2),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.18),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
    final errorPin = defaultPin.copyDecorationWith(
      color: const Color(0xFFFDECEC),
      border: Border.all(color: AppColors.error, width: 1.5),
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<PhoneBloc, PhoneState>(
          listenWhen: (p, n) => p.status != n.status,
          listener: (context, state) {
            if (state.status == PhoneStatus.failure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage ?? 'error_unknown'.tr()),
                ),
              );
            }
          },
        ),
        BlocListener<VerifyBloc, VerifyState>(
          listenWhen: (p, n) => p.status != n.status,
          listener: (context, state) {
            switch (state.status) {
              case VerifyStatus.authenticated:
                context.read<AuthBloc>().add(const AuthLoggedIn());
                context.go(RouteNames.home);
              case VerifyStatus.registrationRequired:
                context.pushReplacement(
                  RouteNames.register,
                  extra: RegisterArgs(
                    phone: widget.phone,
                    registerToken: state.registerToken!,
                  ),
                );
              case VerifyStatus.failure:
                setState(() => _hasError = true);
                _controller.clear();
                _focusNode.requestFocus();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage ?? 'otp_invalid'.tr()),
                  ),
                );
              case VerifyStatus.initial:
              case VerifyStatus.loading:
                break;
            }
          },
        ),
      ],
      child: BlocBuilder<VerifyBloc, VerifyState>(
        builder: (context, state) {
          final loading = state.status == VerifyStatus.loading;
          return AuthScaffold(
            title: 'otp_title'.tr(),
            subtitle: 'otp_subtitle'.tr(
              namedArgs: {'phone': UzPhoneFormatter.pretty(widget.phone)},
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryButton(
                  label: 'verify'.tr(),
                  loading: loading,
                  onPressed: loading ? null : () => _submit(_controller.text),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _secondsLeft > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.lightGrey),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 16,
                                color: AppColors.grey,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'otp_resend_in'.tr(
                                  namedArgs: {'seconds': '$_secondsLeft'},
                                ),
                                style: const TextStyle(
                                  color: AppColors.charcoal,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : TextButton.icon(
                          onPressed: _resend,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text('otp_resend'.tr()),
                        ),
                ),
              ],
            ),
            child: Center(
              child: Pinput(
                controller: _controller,
                focusNode: _focusNode,
                length: ApiConstants.otpLength,
                autofocus: true,
                defaultPinTheme: defaultPin,
                focusedPinTheme: focusedPin,
                errorPinTheme: errorPin,
                forceErrorState: _hasError,
                keyboardType: TextInputType.number,
                pinAnimationType: PinAnimationType.scale,
                hapticFeedbackType: HapticFeedbackType.lightImpact,
                separatorBuilder: (_) => const SizedBox(width: 10),
                onCompleted: _submit,
                onChanged: (_) {
                  if (_hasError) setState(() => _hasError = false);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
