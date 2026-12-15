import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/onboarding.dart';
import 'screens/account_startup.dart';
import 'widgets/temutim_design_system.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final openLogin = Uri.base.queryParameters['open'] == 'login';
  runApp(
    MyApp(initialPage: AccountStartupPage(openLogin: openLogin)),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialPage});
  final Widget? initialPage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFCE263F)),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shadowColor: temutimCardShadowColor,
          elevation: 1,
          shape: temutimCardShape(),
        ),
      ),
      home: initialPage ?? const PembukaTemuTim(),
    );
  }
}

class PembukaTemuTim extends StatefulWidget {
  const PembukaTemuTim({super.key});

  @override
  State<PembukaTemuTim> createState() => _PembukaTemuTimState();
}

class _PembukaTemuTimState extends State<PembukaTemuTim> {
  late final Timer _countdown;
  int _seconds = 3;

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds > 1) {
        setState(() => _seconds--);
      } else {
        timer.cancel();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => const OnboardingPage(),
            transitionDuration: const Duration(milliseconds: 250),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _countdown.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFFFF4F6),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF781D32),
                Color(0xFFB8203B),
                Color(0xFFCE263F),
                Color(0xFFED8294),
                Color(0xFFF8C7D0),
                Color(0xFFFFF4F6),
              ],
              stops: [0, 0.24, 0.56, 0.76, 0.90, 1],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final mascotSize = math.min(
                  230.0,
                  constraints.maxHeight * 0.36,
                );
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/temutim/robot.png',
                            width: mascotSize,
                            height: mascotSize,
                            fit: BoxFit.contain,
                            semanticLabel: 'Maskot TemuTim',
                          ),
                          const SizedBox(height: 20),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/temutim/brand-mark.png',
                                  width: 38,
                                  height: 38,
                                  excludeFromSemantics: true,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'TemuTim',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.1,
                                    height: 1.375,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Mulai dalam $_seconds detik',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
