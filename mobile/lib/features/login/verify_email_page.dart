import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../l10n.dart';
import '../../theme.dart';

/// Shown after creating an account (or signing in unverified):
/// Firebase emailed a verification link; tap it, come back, and
/// press "I verified my email".
class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthCubit>().state.email ?? '';
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocListener<AuthCubit, AuthState>(
        listenWhen: (a, b) => b.status == AuthStatus.error,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.errorMessage ?? ''),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
          ));
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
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
                  '${context.t('We sent a verification link to')} $email. '
                  '${context.t('Open it, then come back here.')}',
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 14.5),
                ),
                const SizedBox(height: 30),
                FilledButton(
                  onPressed: () =>
                      context.read<AuthCubit>().checkEmailVerified(),
                  child: Text(context.t('I verified my email')),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    await context.read<AuthCubit>().resendVerification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content:
                            Text(context.t('Verification email sent again.')),
                        behavior: SnackBarBehavior.floating,
                      ));
                    }
                  },
                  child: Text(context.t('Resend verification email')),
                ),
                const Spacer(),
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
    );
  }
}
