// Smart Home Energy Intelligence - aplikasi Flutter (Dashboard, Monitoring Real, Monitoring Simulasi).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'halaman_dashboard.dart';
import 'tampilan.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SmartHomeApp());
}

class SmartHomeApp extends StatelessWidget {
  const SmartHomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AISHE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kTombol,
          primary: kTombol,
          secondary: kAksen,
          surface: kPanel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          foregroundColor: kTeks,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kTeks,
          ),
        ),
        useMaterial3: true,
      ),
      home: const DashboardPage(),
    );
  }
}