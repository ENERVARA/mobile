import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/context_ext.dart';
import '../../../state/first_run_provider.dart';
import '../../widgets/app_button.dart';
import '../about/about_content.dart';
import '../about/legal_doc_page.dart';
import '../about/widgets/about_parts.dart';

/// The first-launch privacy introduction: the full Privacy Policy in a tall
/// bottom sheet that has to be agreed to before the app is used. Shown once per
/// install (the choice is remembered), over the welcome tour.
///
/// Deliberately not dismissible by a swipe, a tap outside or the back button —
/// the only way forward is "I agree & continue". Reopening the app without
/// agreeing simply shows it again.
Future<void> showPrivacyIntroSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const _PrivacyIntroSheet(),
  );
}

class _PrivacyIntroSheet extends ConsumerWidget {
  const _PrivacyIntroSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final height = MediaQuery.sizeOf(context).height;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    const doc = kPrivacyPolicy;

    return PopScope(
      canPop: false,
      child: Container(
        height: height * 0.92,
        decoration: BoxDecoration(
          color: t.appBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // ── Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              decoration: BoxDecoration(
                color: t.card,
                border: Border(bottom: BorderSide(color: t.line)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.teal,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      PhosphorIconsFill.shieldCheck,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Your privacy matters',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: t.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Before you begin, please read how Enervara collects, uses and protects your information.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, height: 1.45, color: t.ink2),
                  ),
                ],
              ),
            ),

            // ── The policy ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                children: [
                  Text(
                    '${doc.title.toUpperCase()}  ·  ${doc.version.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: t.ink3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var s = 0; s < doc.sections.length; s++) ...[
                    LegalSectionCard(index: s + 1, section: doc.sections[s]),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 4),
                  CompanyFootnote(doc.address),
                ],
              ),
            ),

            // ── Agree ──
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16, 12, 16, 14 + safeBottom),
              decoration: BoxDecoration(
                color: t.card,
                border: Border(top: BorderSide(color: t.line)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: 'I agree & continue',
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      await ref.read(firstRunProvider.notifier).acceptPrivacy();
                      if (nav.mounted) nav.pop();
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'By continuing, you agree to the practices described in this policy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: t.ink3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
