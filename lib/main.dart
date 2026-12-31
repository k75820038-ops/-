import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models/order_cart.dart';
import 'providers/locale_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/login/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await OrderCart.initialize();
  }
  catch (error, stackTrace) {
    debugPrint('OrderCart initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  final localeProvider = LocaleProvider();
  await localeProvider.loadSavedLocale();

  runApp(MyApp(
    localeProvider: localeProvider,
    notificationProvider: NotificationProvider(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.localeProvider,
    required this.notificationProvider,
  });

  final LocaleProvider localeProvider;
  final NotificationProvider notificationProvider;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeProvider,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Book Library',
        theme: AppTheme.lightTheme,
        locale: localeProvider.locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: LoginScreen(
          localeProvider: localeProvider,
          notificationProvider: notificationProvider,
        ),
      ),
    );
  }
}