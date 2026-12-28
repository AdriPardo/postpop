import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:postpop/core/product_info.dart';
import 'package:postpop/core/route_names.dart';
import 'package:postpop/services/postpop_services.dart';
import 'package:postpop/shell/bootstrap_screen.dart';
import 'package:postpop/shell/account_card.dart';
import 'package:postpop/shell/challenges_screen.dart';
import 'package:postpop/shell/collection_screen.dart';
import 'package:postpop/shell/gameplay_screen.dart';
import 'package:postpop/shell/main_menu_screen.dart';
import 'package:postpop/shell/missions_screen.dart';
import 'package:postpop/shell/rankings_screen.dart';
import 'package:postpop/shell/settings_screen.dart';
import 'package:postpop/shell/shop_screen.dart';
import 'package:postpop/shell/strings.dart';
import 'package:postpop/shell/tablet_frame.dart';
import 'package:postpop/shell/postpop_scope.dart';
import 'package:postpop/shell/postpop_theme.dart';

/// Root widget. Bootstrap is the initial route.
class PostPopApp extends StatefulWidget {
  const PostPopApp({super.key, this.services, this.theme, this.locale});

  /// When set, the app uses this graph instead of opening a platform save.
  final PostPopServices? services;

  /// Store screenshots pass a theme whose font is loaded in the test binding.
  final ThemeData? theme;

  /// Forces a language. Null follows the device.
  final Locale? locale;

  @override
  State<PostPopApp> createState() => _PostPopAppState();
}

class _PostPopAppState extends State<PostPopApp> {
  late final PostPopServices _services = widget.services ?? PostPopServices();
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  late final _TopRoute _topRoute = _TopRoute(_openNotificationRoute);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _services.saveConflict.addListener(_askAboutSave);
    _services.openRoute.addListener(_openNotificationRoute);
    _lifecycle = AppLifecycleListener(
      onPause: () => unawaited(_services.appPaused()),
      onResume: () => unawaited(_services.appResumed()),
    );
    if (widget.services == null) {
      unawaited(_services.attachPlatformSave());
    }
  }

  @override
  void dispose() {
    _services.saveConflict.removeListener(_askAboutSave);
    _services.openRoute.removeListener(_openNotificationRoute);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Opens the screen a tapped notification points at, once the menu is up.
  void _openNotificationRoute() {
    final String? wanted = _services.openRoute.value;
    final String? top = _topRoute.name;
    if (wanted == null || top == null || top == RouteNames.bootstrap) {
      return;
    }
    _services.openRoute.value = null;
    final String? name = switch (wanted) {
      'rankings' => RouteNames.rankings,
      'missions' => RouteNames.missions,
      _ => null,
    };
    if (name == null || name == top) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_navigator.currentState?.pushNamed(name));
    });
  }

  void _askAboutSave() {
    final BuildContext? context = _navigator.currentContext;
    if (_services.saveConflict.value != null && context != null) {
      unawaited(showSaveConflictDialog(context, _services));
    }
  }

  @override
  Widget build(BuildContext context) {
    _services.reminderCopy = Strings.forLocale(
      widget.locale ?? WidgetsBinding.instance.platformDispatcher.locale,
    );
    return PostPopScope(
      services: _services,
      child: MaterialApp(
        navigatorKey: _navigator,
        navigatorObservers: <NavigatorObserver>[_topRoute],
        title: ProductInfo.name,
        debugShowCheckedModeBanner: false,
        theme: widget.theme ?? postPopTheme(),
        locale: widget.locale,
        supportedLocales: Strings.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          FallbackMaterialLocalizationsDelegate(),
          FallbackWidgetsLocalizationsDelegate(),
          FallbackCupertinoLocalizationsDelegate(),
        ],
        // Large system text still applies, up to the size the chunky
        // layouts can hold without clipping buttons or the HUD. Tablets
        // get the phone layouts scaled up to fill the screen.
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(
                minScaleFactor: 1,
                maxScaleFactor: 1.3,
              ),
            ),
            child: TabletFrame(child: child!),
          );
        },
        initialRoute: RouteNames.bootstrap,
        routes: <String, WidgetBuilder>{
          RouteNames.bootstrap: (BuildContext context) =>
              const BootstrapScreen(),
          RouteNames.mainMenu: (BuildContext context) => const MainMenuScreen(),
          RouteNames.gameplay: (BuildContext context) => const GameplayScreen(),
          RouteNames.challenges: (BuildContext context) =>
              const ChallengesScreen(),
          RouteNames.shop: (BuildContext context) => const ShopScreen(),
          RouteNames.collection: (BuildContext context) =>
              const CollectionScreen(),
          RouteNames.settings: (BuildContext context) => const SettingsScreen(),
          RouteNames.missions: (BuildContext context) => const MissionsScreen(),
          RouteNames.rankings: (BuildContext context) => const RankingsScreen(),
        },
      ),
    );
  }
}

/// Remembers the name of the route on top, and calls [onChange] when it moves.
class _TopRoute extends NavigatorObserver {
  _TopRoute(this.onChange);

  final VoidCallback onChange;
  String? name;

  void _set(Route<dynamic>? route) {
    name = route?.settings.name;
    onChange();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _set(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _set(previousRoute);
}
