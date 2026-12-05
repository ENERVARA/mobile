import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:enervara/core/theme/app_theme.dart';
import 'package:enervara/state/first_run_provider.dart';
import 'package:enervara/ui/screens/about/about_content.dart';
import 'package:enervara/ui/screens/welcome/welcome_guide_page.dart';

Future<ProviderContainer> _pumpWelcome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  late ProviderContainer container;
  await tester.pumpWidget(
    ProviderScope(
      child: Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return MaterialApp(theme: AppTheme.light(), home: const WelcomeGuidePage());
        },
      ),
    ),
  );
  // The first-run prefs load asynchronously; give the post-frame callback and
  // the sheet's slide-up animation time to run.
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  return container;
}

void main() {
  group('first-launch privacy sheet', () {
    testWidgets('appears on a fresh install with the whole policy, and cannot be dismissed', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpWelcome(tester);

      expect(find.text('Your privacy matters'), findsOneWidget);
      expect(find.text('I agree & continue'), findsOneWidget);
      // First section is on screen straight away.
      expect(find.text('Introduction'), findsOneWidget);

      // Tapping the scrim, or going back, must not close it.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('I agree & continue'), findsOneWidget);
    });

    testWidgets('every section of the policy is reachable by scrolling', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpWelcome(tester);

      final list = find.byType(ListView).last;
      for (final section in kPrivacyPolicy.sections) {
        await tester.scrollUntilVisible(find.text(section.heading), 300, scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first);
        expect(find.text(section.heading), findsOneWidget, reason: section.heading);
      }
      // Closes on the registered address and contact.
      await tester.scrollUntilVisible(find.textContaining('Zarivenistra Technologies LLP'), 300,
          scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first);
    });

    testWidgets('agreeing closes it and is remembered', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = await _pumpWelcome(tester);
      expect(container.read(firstRunProvider).privacyAccepted, isFalse);

      await tester.tap(find.text('I agree & continue'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }

      expect(find.text('I agree & continue'), findsNothing);
      expect(container.read(firstRunProvider).privacyAccepted, isTrue);
      expect((await SharedPreferences.getInstance()).getBool('enervara_privacy_accepted_v1'), isTrue);
    });

    testWidgets('does not show again once agreed', (tester) async {
      SharedPreferences.setMockInitialValues({'enervara_privacy_accepted_v1': true});
      await _pumpWelcome(tester);
      expect(find.text('Your privacy matters'), findsNothing);
      expect(find.text('Welcome to Enervara'), findsOneWidget);
    });
  });

  group('legal documents', () {
    String? contactEmail(LegalDoc d) {
      for (final b in d.sections.last.blocks) {
        if (b is ContactLine && b.email) return b.value;
      }
      return null;
    }

    String? contactAddress(LegalDoc d) {
      for (final b in d.sections.last.blocks) {
        if (b is ContactLine && !b.email) return b.value;
      }
      return null;
    }

    test('Terms of Service carries the current contact and address', () {
      expect(contactEmail(kTermsOfService), 'srivathsa@enervara.com');
      expect(contactAddress(kTermsOfService), contains('Zarivenistra Technologies LLP'));
      expect(contactAddress(kTermsOfService), contains('Innov8, Vasavi Shalom, Sky City'));
      expect(contactAddress(kTermsOfService), endsWith('Telangana – 500081, India'));
      // The page footnote can never disagree with the contact card.
      expect(kTermsOfService.address, contactAddress(kTermsOfService));
      expect(kTermsOfService.sections.length, 16);
    });

    test('Privacy Policy carries the current contact and address', () {
      expect(contactEmail(kPrivacyPolicy), 'srivathsa@enervara.com');
      expect(contactAddress(kPrivacyPolicy), endsWith('Telangana 500081'));
      expect(kPrivacyPolicy.address, contactAddress(kPrivacyPolicy));
    });

    test('the Privacy Policy keeps its location section (the app collects location)', () {
      expect(kPrivacyPolicy.sections.map((s) => s.heading), contains('Location Data'));
    });
  });
}
