import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../args/otp_args.dart';
import '../bloc/phone/phone_bloc.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/primary_button.dart';

class PhoneInputPage extends StatelessWidget {
  const PhoneInputPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PhoneBloc>(),
      child: const _PhoneInputView(),
    );
  }
}

class _PhoneInputView extends StatefulWidget {
  const _PhoneInputView();

  @override
  State<_PhoneInputView> createState() => _PhoneInputViewState();
}

class _PhoneInputViewState extends State<_PhoneInputView> {
  final _controller = TextEditingController(text: UzPhoneFormatter.prefix);
  final _formatter = UzPhoneFormatter();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isValid {
    final digits = _controller.text.replaceAll(RegExp(r'\D'), '');
    return digits.length == 12 && digits.startsWith('998');
  }

  void _submit() {
    if (!_isValid) {
      setState(() => _error = 'invalid_phone'.tr());
      return;
    }
    setState(() => _error = null);
    final e164 = UzPhoneFormatter.toE164(_controller.text);
    context.read<PhoneBloc>().add(PhoneSubmitted(e164));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PhoneBloc, PhoneState>(
      listener: (context, state) {
        if (state.status == PhoneStatus.success) {
          context.push(RouteNames.otp, extra: OtpArgs(phone: state.phone!));
        } else if (state.status == PhoneStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage ?? 'error_unknown'.tr())),
          );
        }
      },
      builder: (context, state) {
        final loading = state.status == PhoneStatus.loading;
        return AuthScaffold(
          showBack: false,
          title: 'phone_title'.tr(),
          subtitle: 'phone_subtitle'.tr(),
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: 'send_code'.tr(),
                loading: loading,
                onPressed: loading ? null : _submit,
              ),
              const SizedBox(height: 12),
              Text(
                'privacy_notice'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.grey,
                  height: 1.4,
                ),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            inputFormatters: [_formatter],
            autofocus: true,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
            decoration: InputDecoration(
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 14, right: 4),
                child: Icon(
                  Icons.call_outlined,
                  color: AppColors.charcoal,
                  size: 20,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 0,
                minHeight: 0,
              ),
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        );
      },
    );
  }
}
