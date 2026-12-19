import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../config.dart';
import '../../l10n.dart';
import '../../theme.dart';

/// Create Account screen: name / email / password with form
/// validation (course requirement). On submit, Supabase creates
/// the account and emails a 6-digit OTP code; the app then
/// shows the OTP screen to enter the code.
class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(context.t('Create Account')),
      ),
      body: BlocListener<AuthCubit, AuthState>(
        listenWhen: (a, b) =>
            a.status != b.status &&
            (b.status == AuthStatus.error ||
                b.status == AuthStatus.needsOtpVerification ||
                b.status == AuthStatus.signedIn),
        listener: (context, state) {
          if (state.status == AuthStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content:
                  Text(context.t(state.errorMessage ?? 'Sign-up failed')),
              backgroundColor: AppColors.red,
              behavior: SnackBarBehavior.floating,
            ));
            return;
          }
          // This page was pushed on top of the login page, while
          // the root widget swaps its home to the OTP screen (or
          // the app shell) underneath. Pop back to the first
          // route so that new home becomes visible; without this
          // the button looks like it did nothing.
          FocusScope.of(context).unfocus();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('Create your account.'),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.t(
                      'We will email you a 6-digit code to activate your account.'),
                  style: const TextStyle(color: AppColors.muted, fontSize: 14),
                ),
                const SizedBox(height: 26),
                _label(context.t('Full name')),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => Validators.required(v, 'Name'),
                  decoration: InputDecoration(
                    hintText: context.t('Your name'),
                    prefixIcon: const Icon(Icons.person_outline_rounded,
                        color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 18),
                _label(context.t('College email')),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  decoration: const InputDecoration(
                    hintText: 'admin@banha.edu.eg',
                    prefixIcon: Icon(Icons.mail_outline_rounded,
                        color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 18),
                _label(context.t('Password')),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                  decoration: InputDecoration(
                    hintText: '••••••••••',
                    prefixIcon: const Icon(Icons.lock_outline_rounded,
                        color: AppColors.muted),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _label(context.t('Confirm password')),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  validator: (v) =>
                      v != _password.text ? 'Passwords do not match' : null,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: '••••••••••',
                    prefixIcon: Icon(Icons.lock_outline_rounded,
                        color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 26),
                BlocBuilder<AuthCubit, AuthState>(
                  buildWhen: (a, b) => a.status != b.status,
                  builder: (context, state) {
                    final busy = state.status == AuthStatus.signingIn;
                    return FilledButton(
                      onPressed: busy ? null : _submit,
                      child: busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.4, color: Colors.white),
                            )
                          : Text(context.t('Create Account')),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    '${AppConfig.university} · Team ${AppConfig.teamName}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      );
}
