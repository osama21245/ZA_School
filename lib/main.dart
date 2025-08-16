// Flutter imports:

import 'dart:io';
import 'dart:math' as math;

import 'package:connection_notifier/connection_notifier.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:lms_flutter_app/Config/app_config.dart';
import 'package:lms_flutter_app/Service/iap_service.dart';
import 'package:lms_flutter_app/Views/SplashScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Bindings/dashboard_binding.dart';
import 'Config/themes.dart';
import 'Service/theme_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class MyHttpoverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

var language;
bool langValue = false;

void main() async {
  await GetStorage.init();
  final sharedPref = await SharedPreferences.getInstance();
  HttpOverrides.global = new MyHttpoverrides();
  language = sharedPref.getString('language');
  WidgetsFlutterBinding.ensureInitialized();
  setupNotification();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  if (Platform.isIOS || Platform.isMacOS) {
    StoreConfig(
      store: Store.appleStore,
      apiKey: apiIosRevenueKey,
    );
  }
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
      .then((_) {
    runApp(new MyApp());
  });
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final Future<FirebaseApp> _initialization = Firebase.initializeApp();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return ConnectionNotifier(
      child: GetMaterialApp(
        title: '$companyName',
        debugShowCheckedModeBanner: false,
        fallbackLocale: Locale('en_US'),
        theme: Themes.light,
        darkTheme: Themes.dark,
        themeMode: ThemeService().theme,
        home: FutureBuilder(
            future: _initialization,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Scaffold(
                  body: Center(
                    child: Text(
                      snapshot.error.toString(),
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.done) {
                return Scaffold(
                  body: SplashScreen(),
                );
              }
              return CircularProgressIndicator();
            }),
        initialBinding: DashboardBinding(),
        builder: (BuildContext context, Widget? child) {
          return child ?? Container();
        },
      ),
    );
  }
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void setupNotification() async {
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
}

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `initializeApp` before using other Firebase services.
  await Firebase.initializeApp();
  print('Handling a background message: ${message.messageId}');

  if (message.notification?.title != null ||
      message.notification?.body != null) {
    print('message also contained a notification: ${message.notification}');

    String? imageUrl = message.notification?.android?.imageUrl ??
        message.notification?.apple?.imageUrl;

    // Show local notification
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'basic_channel',
      'Basic notifications',
      channelDescription: 'Notification channel for basic tests',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      message.hashCode,
      message.notification?.title ?? 'New Message',
      message.notification?.body ?? '',
      platformChannelSpecifics,
    );
  }
}
