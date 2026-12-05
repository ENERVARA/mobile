import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/care_journey.dart';
import 'chat_provider.dart';

/// The active conversation's care journey — whatever the backend last reported,
/// or a local stand-in (only the Complaint step known, from the conversation's
/// own title/createdAt) until it reports one. Mirrors `useCurrentCareJourney`.
final currentCareJourneyProvider = Provider<CareJourney>((ref) {
  final activeId = ref.watch(chatProvider.select((s) => s.activeConversationId));
  final reported = ref.watch(
    chatProvider.select((s) => activeId == null ? null : s.journeys[activeId]),
  );
  final conversation = ref.watch(
    chatProvider.select((s) => s.conversations.where((c) => c.id == activeId).firstOrNull),
  );
  final hasMessages = ref.watch(chatProvider.select((s) => s.messages.isNotEmpty));

  // Prefer the standardised complaint label (e.g. "Fever") over the raw title:
  // the title is free-form (and user-renamable), complaintSummary is the one
  // canonical label shared with the Health Timeline. Falls back to the title
  // until the backend has derived a label for this conversation.
  final summary = conversation?.complaintSummary;
  final complaintText = (summary != null && summary.isNotEmpty) ? summary : conversation?.title;

  return reported ??
      initialCareJourney(
        hasMessages && complaintText != null && complaintText.isNotEmpty ? complaintText : null,
        conversation?.createdAt,
      );
});
