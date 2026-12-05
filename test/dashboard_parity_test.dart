import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:enervara/core/theme/app_theme.dart';
import 'package:enervara/data/constants/specialities.dart';
import 'package:enervara/data/models/chat.dart';
import 'package:enervara/data/services/chat_service.dart';
import 'package:enervara/state/chat_provider.dart';
import 'package:enervara/state/nova_ui_provider.dart';
import 'package:enervara/ui/screens/nova/widgets/specialty_suggestion_widget.dart';

/// Pins the behaviours ported from the dashboard's chat/speciality work, so a
/// later change that drifts from the web contract fails here.

class _FakeChatService extends ChatService {
  const _FakeChatService();

  @override
  Future<ChatConversation> createConversation(String specialitySlug) async => ChatConversation.fromJson({
        'id': 'c-$specialitySlug',
        'sessionId': 's',
        'specialitySlug': specialitySlug,
        'title': 'New chat',
        'createdAt': '2026-11-01T10:00:00Z',
        'blocksEnabled': false,
        'imageUploadEnabled': specialitySlug != 'gastroenterology',
      });

  @override
  Future<List<ChatConversation>> listConversations(String specialitySlug) async => const [];
}

/// Exposes the protected `state` so a test can stand in for a stream's `done`
/// event that carried a suggestion.
class _TestChat extends ChatController {
  _TestChat(super.ref);
  void injectSuggestion(SpecialtySuggestion s) =>
      state = state.copyWith(suggestionState: SuggestionState(suggestion: s));
}

const _toCardiology = {
  'slug': 'cardiology',
  'confidence': 0.93,
  'reasonCode': 'CHEST_SYMPTOMS',
  'displayMessage': 'Chest pain is best assessed by a cardiologist.',
};

ProviderContainer _container() => ProviderContainer(
      overrides: [
        chatServiceProvider.overrideWithValue(const _FakeChatService()),
        chatProvider.overrideWith((ref) => _TestChat(ref)),
      ],
    );

void main() {
  group('speciality catalogue', () {
    test('ophthalmology is present, enabled and has its assistant', () {
      expect(isSpecialityEnabled('ophthalmology'), isTrue);
      final s = specialityBySlug('ophthalmology')!;
      expect(s.name, 'Ophthalmology');
      expect(s.icon, 'Eye');
      expect(s.color, '#1CADE4');
      expect(specialityAssistantName('ophthalmology'), 'Dr. Iris');
    });

    test('every speciality answers under a doctor-style name', () {
      for (final s in kSpecialities) {
        expect(s.assistantName, startsWith('Dr. '), reason: s.slug);
      }
      expect(specialityAssistantName('cardiology'), 'Dr. Pulse');
      expect(specialityAssistantName('gastroenterology'), 'Dr. Biome');
    });

    test('unknown or not-yet-enabled slugs fall back to the default assistant', () {
      expect(specialityAssistantName(null), 'Dr. Nova');
      expect(specialityAssistantName('neurology'), 'Dr. Nova');
    });
  });

  group('ChatConversation', () {
    Map<String, dynamic> base() => {
          'id': '1',
          'sessionId': 's',
          'specialitySlug': 'cardiology',
          'title': 'Chest pain',
          'createdAt': '2026-11-01T10:00:00Z',
        };

    test('imageUploadEnabled is read from the server and defaults to false', () {
      expect(ChatConversation.fromJson({...base(), 'imageUploadEnabled': true}).imageUploadEnabled, isTrue);
      expect(ChatConversation.fromJson(base()).imageUploadEnabled, isFalse);
    });

    test('imageUploadEnabled is independent of blocksEnabled', () {
      final c = ChatConversation.fromJson({...base(), 'blocksEnabled': false, 'imageUploadEnabled': true});
      expect(c.blocksEnabled, isFalse);
      expect(c.imageUploadEnabled, isTrue);
    });

    test('copyWith keeps the capability flags', () {
      final c = ChatConversation.fromJson({...base(), 'imageUploadEnabled': true, 'blocksEnabled': true});
      final next = c.copyWith(title: 'Renamed');
      expect(next.imageUploadEnabled, isTrue);
      expect(next.blocksEnabled, isTrue);
    });
  });

  group('SpecialtySuggestion.tryParse', () {
    test('parses the done-payload shape', () {
      final s = SpecialtySuggestion.tryParse(_toCardiology)!;
      expect(s.slug, 'cardiology');
      expect(s.confidence, 0.93);
      expect(s.reasonCode, 'CHEST_SYMPTOMS');
      expect(s.displayMessage, contains('cardiologist'));
    });

    test('rejects anything without a slug to switch to', () {
      expect(SpecialtySuggestion.tryParse(null), isNull);
      expect(SpecialtySuggestion.tryParse('cardiology'), isNull);
      expect(SpecialtySuggestion.tryParse({'displayMessage': 'x'}), isNull);
      expect(SpecialtySuggestion.tryParse({'slug': ''}), isNull);
    });
  });

  group('suggestion flow', () {
    test('dismiss hides it but keeps the suggestion until the next one', () {
      final c = _container();
      addTearDown(c.dispose);
      (c.read(chatProvider.notifier) as _TestChat).injectSuggestion(SpecialtySuggestion.tryParse(_toCardiology)!);
      expect(c.read(chatProvider).suggestionState.dismissed, isFalse);

      c.read(chatProvider.notifier).dismissSuggestion();
      expect(c.read(chatProvider).suggestionState.dismissed, isTrue);
      expect(c.read(chatProvider).suggestionState.suggestion, isNotNull);
    });

    test('applying creates a conversation under the suggested speciality, switches, and clears', () async {
      final c = _container();
      addTearDown(c.dispose);
      (c.read(chatProvider.notifier) as _TestChat).injectSuggestion(SpecialtySuggestion.tryParse(_toCardiology)!);

      String? switchedTo;
      await c.read(chatProvider.notifier).applySuggestion((slug) => switchedTo = slug);

      expect(switchedTo, 'cardiology');
      final chat = c.read(chatProvider);
      expect(chat.activeConversationId, 'c-cardiology');
      expect(chat.messages, isEmpty);
      expect(chat.suggestionState.suggestion, isNull);
    });

    test('switchSpeciality retargets the panel WITHOUT clearing the new conversation', () async {
      final c = _container();
      addTearDown(c.dispose);
      (c.read(chatProvider.notifier) as _TestChat).injectSuggestion(SpecialtySuggestion.tryParse(_toCardiology)!);

      await c.read(chatProvider.notifier).applySuggestion(c.read(novaUiProvider.notifier).switchSpeciality);
      // `focusSpeciality` would have re-prepared (clearActive) an open panel; this must not.
      expect(c.read(novaUiProvider).specialitySlug, 'cardiology');
      expect(c.read(chatProvider).activeConversationId, 'c-cardiology');
    });

    test('applying with nothing suggested does nothing', () async {
      final c = _container();
      addTearDown(c.dispose);
      var called = false;
      await c.read(chatProvider.notifier).applySuggestion((_) => called = true);
      expect(called, isFalse);
      expect(c.read(chatProvider).activeConversationId, isNull);
    });

    test('a suggestion belongs to its thread: starting a fresh one clears it', () {
      final c = _container();
      addTearDown(c.dispose);
      (c.read(chatProvider.notifier) as _TestChat).injectSuggestion(SpecialtySuggestion.tryParse(_toCardiology)!);
      c.read(chatProvider.notifier).clearActive();
      expect(c.read(chatProvider).suggestionState.suggestion, isNull);
    });
  });

  testWidgets('suggestion card names the speciality and wires both buttons', (tester) async {
    var switched = 0;
    var dismissed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SpecialtySuggestionWidget(
            suggestion: SpecialtySuggestion.tryParse(_toCardiology)!,
            onSwitch: () => switched++,
            onDismiss: () => dismissed++,
          ),
        ),
      ),
    );
    expect(find.text('Chest pain is best assessed by a cardiologist.'), findsOneWidget);
    expect(find.textContaining('may be better suited to help', findRichText: true), findsOneWidget);
    expect(find.text('Switch to Cardiology'), findsOneWidget);

    await tester.tap(find.text('Switch to Cardiology'));
    await tester.tap(find.text('Continue here'));
    expect((switched, dismissed), (1, 1));
  });

  testWidgets('while switching, both buttons are inert and the label says so', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SpecialtySuggestionWidget(
            suggestion: SpecialtySuggestion.tryParse(_toCardiology)!,
            loading: true,
            onSwitch: () => taps++,
            onDismiss: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('Switching...'), findsOneWidget);
    await tester.tap(find.text('Switching...'));
    await tester.tap(find.text('Continue here'));
    expect(taps, 0);
  });
}
