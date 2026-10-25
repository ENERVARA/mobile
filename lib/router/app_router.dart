import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/auth_provider.dart';
import '../state/boot_gate_provider.dart';
import '../state/first_run_provider.dart';
import '../ui/shell/app_shell.dart';
import '../ui/shell/boot_splash.dart';
import '../ui/screens/auth/login_page.dart';
import '../ui/screens/auth/signup_page.dart';
import '../ui/screens/auth/forgot_password_page.dart';
import '../ui/screens/auth/reset_password_page.dart';
import '../ui/screens/auth/verify_signup_page.dart';
import '../ui/screens/onboarding/onboarding_page.dart';
import '../ui/screens/dashboard/dashboard_page.dart';
import '../ui/screens/specialities/specialities_page.dart';
import '../ui/screens/specialities/speciality_detail_page.dart';
import '../ui/screens/doctors/doctors_page.dart';
import '../ui/screens/care/my_care_page.dart';
import '../ui/screens/care/book_appointment_page.dart';
import '../ui/screens/care/appointment_detail_page.dart';
import '../ui/screens/wellness/wellness_page.dart';
import '../ui/screens/dietary_wellness/dietary_wellness_page.dart';
import '../ui/screens/health_records/health_records_page.dart';
import '../ui/screens/health_records/health_timeline_page.dart';
import '../ui/screens/reports/report_detail_page.dart';
import '../ui/screens/reports/lab_report_detail_page.dart';
import '../ui/screens/prescriptions/prescription_detail_page.dart';
import '../ui/screens/profile/profile_page.dart';
import '../ui/screens/emergency/emergency_page.dart';
import '../ui/screens/about/about_content.dart';
import '../ui/screens/about/about_page.dart';
import '../ui/screens/about/about_story_page.dart';
import '../ui/screens/about/legal_doc_page.dart';
import '../ui/screens/welcome/welcome_guide_page.dart';

/// The Navigator go_router creates internally for the ShellRoute's own
/// routes (/dashboard, /care, /care/book, lab/prescription detail, …) — every
/// `context.push` inside the shell pushes onto THIS stack, separate from the
/// outer root Navigator that merely holds the shell's own single page slot.
/// AppShell needs this key to let that stack pop itself on Android back
/// before the outer PopScope ever considers popping the shell itself.
final shellNavigatorKey = GlobalKey<NavigatorState>();

const _authPaths = {
  '/login',
  '/signup',
  '/forgot-password',
  '/reset-password',
  '/verify-signup',
};

/// Instant page swap — no cross-fade/slide. Used for the bottom-tab
/// destinations so switching tabs never shows the old and new screen
/// overlapping mid-transition; the old one is simply gone and the new one is
/// there, like a native bottom-nav tab switch.
class _NoTransitionPage<T> extends CustomTransitionPage<T> {
  _NoTransitionPage({required super.child, super.key})
      : super(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          transitionsBuilder: (_, __, ___, child) => child,
        );
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, __) => refresh.value++);
  ref.listen(firstRunProvider, (_, __) => refresh.value++);
  // Listening here also starts the gate's timer at router-creation time.
  ref.listen(bootGateProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final firstRun = ref.read(firstRunProvider);
      final path = state.uri.path;
      final isAuthPath = _authPaths.contains(path);

      // The splash also waits out one full pass of its message loop, so it
      // never gets cut off halfway through the sequence.
      if (!auth.isHydrated || !firstRun.loaded || !ref.read(bootGateProvider)) {
        return path == '/splash' ? null : '/splash';
      }

      // ── One-time feature tour — shown on first launch, BEFORE login/signup,
      // driven purely by the local device flag (not auth state). ──
      if (!firstRun.welcomeSeen) {
        return path == '/welcome' ? null : '/welcome';
      }
      if (path == '/welcome') {
        return auth.isAuthenticated ? '/dashboard' : '/login';
      }

      if (path == '/splash') return auth.isAuthenticated ? '/dashboard' : '/login';

      if (!auth.isAuthenticated) return isAuthPath ? null : '/login';

      // Authenticated from here.
      if (isAuthPath) return '/dashboard';
      final onboarded = auth.user?.onboardingCompleted ?? false;
      if (!onboarded && path != '/onboarding' && path != '/emergency') return '/onboarding';
      // Completing onboarding lands new users on the profile to fill health
      // info; this only fires on that one transition (returning users never
      // navigate to /onboarding).
      if (onboarded && path == '/onboarding') return '/profile?setup=1';
      if (path == '/') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const BootSplash()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupPage()),
      GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordPage()),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) =>
            ResetPasswordPage(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/verify-signup',
        builder: (_, state) =>
            VerifySignupPage(token: state.uri.queryParameters['token']),
      ),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeGuidePage()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
      GoRoute(path: '/about', builder: (_, __) => const AboutPage()),
      GoRoute(path: '/about/story', builder: (_, __) => const AboutStoryPage()),
      GoRoute(
        path: '/about/privacy',
        builder: (_, __) => const LegalDocPage(doc: kPrivacyPolicy),
      ),
      GoRoute(
        path: '/about/terms',
        builder: (_, __) => const LegalDocPage(doc: kTermsOfService),
      ),
      GoRoute(
        path: '/about/security',
        builder: (_, __) => const LegalDocPage(doc: kSecurityDoc),
      ),
      // The app frame animates page changes itself (fade + rise), so every
      // routed page swaps instantly. Nova is an overlay inside the frame, not a
      // route — it opens from the header button, the drawer and "Ask Nova" CTAs.
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (_, __) => _NoTransitionPage(child: const DashboardPage()),
          ),
          GoRoute(
            path: '/doctors',
            pageBuilder: (_, __) => _NoTransitionPage(child: const DoctorsPage()),
          ),
          GoRoute(
            path: '/specialities',
            pageBuilder: (_, __) => _NoTransitionPage(child: const SpecialitiesPage()),
          ),
          GoRoute(
            path: '/specialities/:slug',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: SpecialityDetailPage(slug: state.pathParameters['slug']!)),
          ),
          GoRoute(
            path: '/care',
            pageBuilder: (_, __) => _NoTransitionPage(child: const MyCarePage()),
          ),
          GoRoute(
            path: '/care/book',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: BookAppointmentPage(params: state.uri.queryParameters)),
          ),
          GoRoute(
            path: '/care/:id',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: AppointmentDetailPage(id: state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/wellness',
            pageBuilder: (_, __) => _NoTransitionPage(child: const WellnessPage()),
          ),
          GoRoute(
            path: '/nutrition/wellness',
            pageBuilder: (_, state) => _NoTransitionPage(
              child: DietaryWellnessPage(initialTab: state.uri.queryParameters['tab']),
            ),
          ),
          // Diet & Nutrition / Daily Log / Weekly Report were merged into the one
          // Dietary Wellness page with tabs — the old paths keep working.
          GoRoute(path: '/nutrition/diet', redirect: (_, __) => '/nutrition/wellness'),
          GoRoute(path: '/nutrition/log', redirect: (_, __) => '/nutrition/wellness?tab=food'),
          GoRoute(path: '/nutrition/report', redirect: (_, __) => '/nutrition/wellness?tab=report'),
          GoRoute(
            path: '/health-records',
            pageBuilder: (_, __) => _NoTransitionPage(child: const HealthRecordsPage()),
          ),
          GoRoute(
            path: '/health-timeline',
            pageBuilder: (_, __) => _NoTransitionPage(child: const HealthTimelinePage()),
          ),
          // Old URLs keep working.
          GoRoute(path: '/history', redirect: (_, __) => '/health-timeline'),
          GoRoute(path: '/reports', redirect: (_, __) => '/health-records'),
          GoRoute(
            path: '/reports/:id',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: ReportDetailPage(id: state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/lab-reports/:id',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: LabReportDetailPage(id: state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/prescriptions/:id',
            pageBuilder: (_, state) =>
                _NoTransitionPage(child: PrescriptionDetailPage(id: state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, state) => _NoTransitionPage(
              child: ProfilePage(setup: state.uri.queryParameters['setup'] == '1'),
            ),
          ),
          GoRoute(
            path: '/emergency',
            pageBuilder: (_, __) => _NoTransitionPage(child: const EmergencyPage()),
          ),
        ],
      ),
    ],
  );
});
