import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// First-run state for new users. Only [welcomeSeen] is persisted (the feature
/// tour is a per-install thing); the post-onboarding health-setup prompt is
/// driven by a one-time route transition, not a stored flag.
class FirstRunState {
  final bool loaded;
  final bool welcomeSeen;

  /// The first-launch privacy sheet has been agreed to on this install.
  final bool privacyAccepted;
  const FirstRunState({
    this.loaded = false,
    this.welcomeSeen = false,
    this.privacyAccepted = false,
  });

  FirstRunState copyWith({
    bool? loaded,
    bool? welcomeSeen,
    bool? privacyAccepted,
  }) => FirstRunState(
    loaded: loaded ?? this.loaded,
    welcomeSeen: welcomeSeen ?? this.welcomeSeen,
    privacyAccepted: privacyAccepted ?? this.privacyAccepted,
  );
}

final firstRunProvider =
    StateNotifierProvider<FirstRunController, FirstRunState>(
      (ref) => FirstRunController(),
    );

class FirstRunController extends StateNotifier<FirstRunState> {
  FirstRunController() : super(const FirstRunState()) {
    _load();
  }

  static const _kWelcome = 'enervara_welcome_seen';
  static const _kPrivacy = 'enervara_privacy_accepted_v1';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(
      loaded: true,
      welcomeSeen: prefs.getBool(_kWelcome) ?? false,
      privacyAccepted: prefs.getBool(_kPrivacy) ?? false,
    );
  }

  /// The patient agreed to the Privacy Policy on first launch — never ask again.
  Future<void> acceptPrivacy() async {
    state = state.copyWith(privacyAccepted: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrivacy, true);
  }

  /// Mark the feature-tour as seen (so it never shows again on this install).
  Future<void> markWelcomeSeen() async {
    state = state.copyWith(welcomeSeen: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kWelcome, true);
  }
}
