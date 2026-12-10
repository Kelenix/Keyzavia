import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/about/presentation/about_screen.dart';
import '../features/account/presentation/account_screen.dart';
import '../features/billing/presentation/premium_screen.dart';
import '../features/billing/presentation/purchases_screen.dart';
import '../features/catalog/presentation/collection_screen.dart';
import '../features/catalog/presentation/theme_details_screen.dart';
import '../features/emoji/presentation/emoji_screen.dart';
import '../features/explore/presentation/explore_screen.dart';
import '../features/fonts/presentation/fonts_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/inbox/presentation/inbox_screen.dart';
import '../features/keyboard/presentation/keyboard_settings_screen.dart';
import '../features/my_themes/presentation/my_themes_screen.dart';
import '../features/onboarding/application/onboarding_provider.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/privacy/presentation/privacy_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/sounds/presentation/sounds_screen.dart';
import '../features/stickers/presentation/stickers_screen.dart';
import '../features/studio/presentation/studio_editor_screen.dart';
import '../features/studio/presentation/studio_screen.dart';
import '../features/support/presentation/support_screen.dart';

/// Every route can also be opened from outside, e.g. `keyzavia://app/profile/keyboard` from the
/// keyboard's toolbar.
abstract final class Routes {
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const explore = '/explore';
  static const create = '/create';
  static const myThemes = '/my-themes';
  static const profile = '/profile';
  static const keyboard = '/profile/keyboard';
  static const privacy = '/profile/privacy';
  static const support = '/profile/support';
  static const about = '/profile/about';
  static const purchases = '/profile/purchases';
  static const account = '/profile/account';

  /// Full-screen pages above the tabs; the keyboard's toolbar opens the last four.
  static String themeOf(String slug) => '/theme/$slug';
  static String collectionOf(String slug) => '/collection/$slug';
  static const emojis = '/emojis';
  static const stickers = '/stickers';
  static const fonts = '/fonts';
  static const sounds = '/sounds';
  static String stickerPackOf(String slug) => '$stickers/$slug';

  /// Keyzavia Plus: its benefits, the offer, the state of the subscription.
  static const premium = '/premium';

  /// The news written in the back-office, opened from Home's bell or a notification.
  static const inbox = '/inbox';

  /// The Studio's editor, for a new theme or one made before.
  static const studioNew = '/studio/new';
  static String studioOf(String id) => '/studio/$id';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    // Until the onboarding is done, every route leads to it.
    redirect: (context, state) {
      final done = ref.read(onboardingDoneProvider);
      final onboarding = state.matchedLocation == Routes.onboarding;
      if (!done && !onboarding) return Routes.onboarding;
      if (done && onboarding) return Routes.home;
      return null;
    },
    // A link to a screen that does not exist (an old or mistyped one) opens Home.
    onException: (context, state, router) => router.go(Routes.home),
    routes: [
      GoRoute(path: Routes.onboarding, builder: (context, state) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          _branch(Routes.home, const HomeScreen()),
          _branch(Routes.explore, const ExploreScreen()),
          _branch(Routes.create, const StudioScreen()),
          _branch(Routes.myThemes, const MyThemesScreen()),
          _branch(Routes.profile, const ProfileScreen(), [
            _child(Routes.keyboard, const KeyboardSettingsScreen()),
            _child(Routes.privacy, const PrivacyScreen()),
            _child(Routes.support, const SupportScreen()),
            _child(Routes.about, const AboutScreen()),
            _child(Routes.purchases, const PurchasesScreen()),
            _child(Routes.account, const AccountScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/theme/:slug',
        builder: (context, state) => ThemeDetailsScreen(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: '/collection/:slug',
        builder: (context, state) => CollectionScreen(slug: state.pathParameters['slug']!),
      ),
      GoRoute(path: Routes.emojis, builder: (context, state) => const EmojiScreen()),
      GoRoute(
        path: Routes.stickers,
        builder: (context, state) => const StickersScreen(),
        routes: [
          GoRoute(
            path: ':slug',
            builder: (context, state) => StickerPackScreen(slug: state.pathParameters['slug']!),
          ),
        ],
      ),
      GoRoute(
        path: '/studio/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return StudioEditorScreen(id: id == 'new' ? null : id);
        },
      ),
      GoRoute(path: Routes.fonts, builder: (context, state) => const FontsScreen()),
      GoRoute(path: Routes.sounds, builder: (context, state) => const SoundsScreen()),
      GoRoute(path: Routes.premium, builder: (context, state) => const PremiumScreen()),
      GoRoute(path: Routes.inbox, builder: (context, state) => const InboxScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen, [List<RouteBase> children = const []]) =>
    StatefulShellBranch(
      routes: [GoRoute(path: path, builder: (context, state) => screen, routes: children)],
    );

/// A screen under its section: [path] is absolute, the route is declared relative to the parent.
GoRoute _child(String path, Widget screen) =>
    GoRoute(path: path.split('/').last, builder: (context, state) => screen);
