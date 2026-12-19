import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../l10n.dart';
import '../../theme.dart';

/// OTP screen: shown after creating an account. Supabase
/// emailed a 6-digit code; typing it here and pressing
/// "Verify code" confirms the email and enters the app.
/// (File keeps its old name from the email-link version so
/// imports stay simple; the flow is a code, not a link.)
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  // Resend cooldown so the button cannot spam emails. It starts
  // counting as soon as the screen opens, because a code was
  // just sent to get here.
  static const _cooldownSeconds = 30;
  int _cooldown = _cooldownSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _beginCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = _cooldownSeconds);
    _beginCountdown();
  }

  void _beginCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().verifyOtp(_code.text);
  }

  Future<void> _resend() async {
    final cubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final sent = await cubit.resendOtp();
    if (!mounted) return;
    if (sent) {
      _startCooldown();
      messenger.showSnackBar(SnackBar(
        content: Text(context.t('Code sent again. Check your email.')),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthCubit>().state.email ?? '';
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocListener<AuthCubit, AuthState>(
        listenWhen: (a, b) => b.status == AuthStatus.error,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.t(state.errorMessage ?? '')),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
          ));
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.mint,
                    child: Icon(Icons.mark_email_unread_outlined,
                        color: AppColors.emeraldDark, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    context.t('Verify your email'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${context.t('We sent a 6-digit code to')} $email. '
                    '${context.t('Enter it below to activate your account.')}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 14.5),
                  ),
                  const SizedBox(height: 30),
                  TextFormField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: Validators.otp,
                    onFieldSubmitted: (_) => _submit(),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      hintText: '------',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 20),
                  BlocBuilder<AuthCubit, AuthState>(
                    buildWhen: (a, b) => a.status != b.status,
                    builder: (context, state) {
                      final busy = state.status == AuthStatus.verifyingOtp;
                      return FilledButton(
                        onPressed: busy ? null : _submit,
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.4, color: Colors.white),
                              )
                            : Text(context.t('Verify code')),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _cooldown > 0 ? null : _resend,
                    child: Text(_cooldown > 0
                        ? '${context.t('Resend code')} ($_cooldown)'
                        : context.t('Resend code')),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: TextButton(
                      onPressed: () => context.read<AuthCubit>().logout(),
                      child: Text(
                        context.t('Sign out'),
                        style: const TextStyle(color: AppColors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
