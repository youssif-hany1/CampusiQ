import 'package:flutter/material.dart';

import '../l10n.dart';
import '../theme.dart';

/// Centered success confirmation shown in the middle of the
/// screen after a correct OTP code or a successful login,
/// BEFORE entering the account: big green circular check,
/// the success message, and a Continue button that proceeds
/// into the app. (Youssif asked for this instead of a bottom
/// snackbar.)
Future<void> showSuccessDialog(
  BuildContext context, {
  required String message,
  required VoidCallback onContinue,
}) {
  return showDialog<void>(
    context: context,
    // Must tap Continue: tapping outside / back does not
    // skip the confirmation or enter silently.
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2ECC8F), AppColors.emerald],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x550A8A5F),
                        blurRadius: 22,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                dialogContext.t(message),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                dialogContext.t('Welcome to CampusIQ'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 26),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onContinue();
                },
                child: Text(dialogContext.t('Continue')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
