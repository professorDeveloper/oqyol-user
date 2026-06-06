import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_names.dart';
import '../../../../core/utils/validators.dart';
import '../args/register_args.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/register/register_bloc.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/primary_button.dart';

class RegisterPage extends StatelessWidget {
  final RegisterArgs args;
  const RegisterPage({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<RegisterBloc>(),
      child: _RegisterView(args: args),
    );
  }
}

class _RegisterView extends StatefulWidget {
  final RegisterArgs args;
  const _RegisterView({required this.args});

  @override
  State<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _referral = TextEditingController();
  File? _avatar;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _referral.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final referral = _referral.text.trim();
    context.read<RegisterBloc>().add(
      RegisterSubmitted(
        registerToken: widget.args.registerToken,
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        referralCode: referral.isEmpty ? null : referral,
        avatar: _avatar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBloc, RegisterState>(
      listener: (context, state) {
        if (state.status == RegisterStatus.success) {
          context.read<AuthBloc>().add(const AuthLoggedIn());
          // Send brand-new users to the home-address picker; allowSkip=false
          // ensures they land on Home (not back to Register) after pick/skip.
          context.go(RouteNames.homeAddressOnboard);
        } else if (state.status == RegisterStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage ?? 'error_unknown'.tr())),
          );
        }
      },
      builder: (context, state) {
        final loading = state.status == RegisterStatus.loading;
        return AuthScaffold(
          title: 'name_title'.tr(),
          subtitle: 'name_subtitle'.tr(),
          footer: PrimaryButton(
            label: 'continue'.tr(),
            loading: loading,
            onPressed: loading ? null : _submit,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AvatarPicker(
                  value: _avatar,
                  onChanged: (f) => setState(() => _avatar = f),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _firstName,
                  validator: Validators.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'first_name'.tr(),
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _lastName,
                  validator: Validators.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'last_name'.tr(),
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _referral,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'referral_code'.tr(),
                    helperText: 'referral_code_hint'.tr(),
                    prefixIcon: const Icon(Icons.card_giftcard_rounded),
                  ),
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
