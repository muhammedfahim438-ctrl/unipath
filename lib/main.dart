import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'firebase_options.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/screens/auth/splash_screen.dart';
import 'package:unipath/presentation/widgets/layout/ambient_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Crashlytics has no Flutter web implementation. Calling it on web throws
  // an assertion because the platform constants are never registered there.
  if (!kIsWeb) {
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(kReleaseMode);
    FlutterError.onError = (details) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };

    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
    );
  }

  await FirebaseAnalytics.instance.logAppOpen();

  // Warm up the liquid-glass shaders before the first frame.
  await LiquidGlassWidgets.initialize();

  runApp(
    LiquidGlassWidgets.wrap(
      child: const UniPathApp(),
      brightnessResolver: Theme.maybeBrightnessOf,
    ),
  );
}

class UniPathApp extends StatelessWidget {
  const UniPathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniPath',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      themeMode: ThemeMode.light,
      // The ambient gradient lives behind every route; screens use
      // transparent scaffolds so the glass has something to refract.
      builder: (context, child) {
        // GlassScaffold is built on CupertinoPageScaffold, so it supplies
        // neither a Material ancestor nor a ScaffoldState. This transparent
        // root Scaffold registers with MaterialApp's root ScaffoldMessenger,
        // which means every showSnackBar call in the app has a presenter.
        // backgroundColor stays transparent so the ambient glass canvas is
        // unchanged. The inner Material covers Material widgets on GlassScaffold
        // routes (TextField, DropdownButton, Checkbox, Switch).
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const AmbientBackground(),
              if (child != null)
                Material(
                  type: MaterialType.transparency,
                  child: child,
                ),
            ],
          ),
        );
      },
      home: const SplashScreen(),
    );
  }
}
