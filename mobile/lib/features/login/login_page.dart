import 'package:flutter/material.dart';
import '../../l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_cubit.dart';
import '../../config.dart';
import 'create_account_page.dart';
import '../../data/storage_service.dart';
import '../../theme.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Login screen (design page 1): navy hero with building skyline,
/// validated form, remember-me, secure-access note.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  @override
  void initState() {
    super.initState();
    final storage = context.read<StorageService>();
    _remember = storage.rememberMe;
    final remembered = storage.rememberedEmail;
    if (remembered != null) _email.text = remembered;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().login(
          email: _email.text,
          password: _password.text,
          remember: _remember,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocListener<AuthCubit, AuthState>(
        listenWhen: (a, b) => b.status == AuthStatus.error,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.t(state.errorMessage ?? 'Sign-in failed')),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
          ));
        },
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hero(),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('Welcome back.'),
                          style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 27,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text(
                        'A smarter campus starts with you. Sign in to manage your building.',
                        style: TextStyle(color: AppColors.muted, fontSize: 14),
                      ),
                      SizedBox(height: 26),
                      Text(context.t('College email'),
                          style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        decoration: InputDecoration(
                          hintText: 'admin@banha.edu.eg',
                          prefixIcon: Icon(Icons.mail_outline_rounded,
                              color: AppColors.muted),
                        ),
                      ),
                      SizedBox(height: 18),
                      Text(context.t('Password'),
                          style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        validator: Validators.password,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          hintText: '••••••••••',
                          prefixIcon: const Icon(Icons.lock_outline_rounded,
                              color: AppColors.muted),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 10),
                      Row(
                        children: [
                          Checkbox(
                            value: _remember,
                            activeColor: AppColors.emerald,
                            onChanged: (v) =>
                                setState(() => _remember = v ?? true),
                          ),
                          Text(context.t('Remember Me'),
                              style: TextStyle(fontSize: 13.5)),
                          const Spacer(),
                          TextButton(
                            onPressed: () async {
                              final cubit = context.read<AuthCubit>();
                              final messenger = ScaffoldMessenger.of(context);
                              if (Validators.email(_email.text) != null) {
                                messenger.showSnackBar(SnackBar(
                                  content: Text(context.t(
                                      'Enter your email first, then tap Forgot Password.')),
                                  behavior: SnackBarBehavior.floating,
                                ));
                                return;
                              }
                              final sent =
                                  await cubit.sendPasswordReset(_email.text);
                              messenger.showSnackBar(SnackBar(
                                content: Text(sent
                                    ? context.t(
                                        'Password reset email sent. Check your inbox.')
                                    : context.t(
                                        'Contact campus IT to reset your password.')),
                                behavior: SnackBarBehavior.floating,
                              ));
                            },
                            child: Text(context.t('Forgot Password?'),
                                style: TextStyle(color: AppColors.emerald)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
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
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(context.t('Sign In')),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward_rounded,
                                          size: 19),
                                    ],
                                  ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () =>
                            context.read<AuthCubit>().loginWithGoogle(),
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                        label: Text(context.t('Continue with Google')),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BlocProvider<AuthCubit>.value(
                                value: context.read<AuthCubit>(),
                                child: const CreateAccountPage(),
                              ),
                            ),
                          ),
                          child: Text(
                            context.t('New here? Create Account'),
                            style: const TextStyle(
                                color: AppColors.emerald,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      BlocBuilder<AuthCubit, AuthState>(
                        buildWhen: (a, b) =>
                            a.supabaseAvailable != b.supabaseAvailable,
                        builder: (context, state) => state.supabaseAvailable
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Center(
                                  child: Text(
                                    context.t(
                                        'Demo sign-in: Supabase is not set up yet.'),
                                    style: const TextStyle(
                                        color: AppColors.muted, fontSize: 12),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_user_outlined,
                                color: AppColors.emeraldDark),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.t('Secure campus access'),
                                      style: TextStyle(
                                          color: AppColors.emeraldDark,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5)),
                                  Text(
                                      'Encrypted connection. Authorized staff only.',
                                      style: TextStyle(
                                          color: AppColors.emeraldDark,
                                          fontSize: 12.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: RichText(
                          text: const TextSpan(
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 13.5),
                            children: [
                              TextSpan(text: 'Need access?  '),
                              TextSpan(
                                text: 'Contact campus IT',
                                style: TextStyle(
                                    color: AppColors.emerald,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          '${AppConfig.university} · Team ${AppConfig.teamName}',
                          style:
                              TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: SvgPicture.asset(
                      'assets/images/campusiq_logo.svg',
                      width: 46,
                      height: 46,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CampusIQ',
                          style: TextStyle(
                              fontFamily: 'CampusIQ',
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700)),
                      Text(context.t('SMART COLLEGE BUILDING SYSTEM'),
                          style: TextStyle(
                              color: Color(0xFF7FD6B4),
                              fontSize: 10.5,
                              letterSpacing: 1.1)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(width: 18, height: 2, color: AppColors.emerald),
                  const SizedBox(width: 8),
                  const Text(AppConfig.university,
                      style:
                          TextStyle(color: Color(0xFFB9CBD8), fontSize: 13.5)),
                ],
              ),
              const SizedBox(height: 22),
              // Simple skyline of building blocks (design hero art).
              SizedBox(
                height: 86,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _building(52, 44, const Color(0xFF1B3A52)),
                    const SizedBox(width: 8),
                    _building(58, 62, const Color(0xFF22465F)),
                    const SizedBox(width: 8),
                    _building(62, 86, const Color(0xFF1E5C46), lit: true),
                    const SizedBox(width: 8),
                    _building(56, 58, const Color(0xFF22465F)),
                    const SizedBox(width: 8),
                    _building(50, 42, const Color(0xFF1B3A52)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _building(double width, double height, Color color,
      {bool lit = false}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      ),
      padding: const EdgeInsets.all(8),
      child: Wrap(
        spacing: 6,
        runSpacing: 7,
        children: [
          for (var i = 0; i < 6; i++)
            Container(
              width: 13,
              height: 5,
              decoration: BoxDecoration(
                color: lit ? const Color(0xFF7FD6B4) : const Color(0xFF3E6076),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
