// lib/main.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'home.dart';
import 'providers/playlist_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF07070B),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(
    ChangeNotifierProvider(
      create: (context) => PlaylistProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final accentColor = context.select<PlaylistProvider, Color>(
      (p) => p.accentColor,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wavvy Player',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF07070B),
        colorScheme: ColorScheme.dark(
          primary: accentColor,
          secondary: accentColor,
          surface: const Color(0xFF12121A),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const WavvyIntroScreen(),
    );
  }
}

/// Pantalla animada de bienvenida que aparece al abrir Wavvy
class WavvyIntroScreen extends StatefulWidget {
  const WavvyIntroScreen({super.key});

  @override
  State<WavvyIntroScreen> createState() => _WavvyIntroScreenState();
}

class _WavvyIntroScreenState extends State<WavvyIntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _entryController;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _fadeIn = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);
    _scaleIn = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack),
    );

    // Transición automática hacia el menú principal después de la animación inicial
    Future.delayed(const Duration(milliseconds: 2200), _goToHome);
  }

  void _goToHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = Tween<double>(begin: 0.96, end: 1.0).animate(fade);
          return FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _waveController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryAccent = Color(0xFF8B5CF6);
    const secondaryAccent = Color(0xFF06B6D4);

    return Scaffold(
      backgroundColor: const Color(0xFF07070B),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goToHome,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Resplandor ambiental animado de fondo
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, _) {
                final angle = _waveController.value * 2 * math.pi;
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(
                        math.cos(angle) * 0.25,
                        math.sin(angle) * 0.25 - 0.1,
                      ),
                      radius: 1.1,
                      colors: [
                        primaryAccent.withValues(alpha: 0.24),
                        secondaryAccent.withValues(alpha: 0.10),
                        const Color(0xFF07070B),
                      ],
                    ),
                  ),
                );
              },
            ),

            SafeArea(
              child: FadeTransition(
                opacity: _fadeIn,
                child: ScaleTransition(
                  scale: _scaleIn,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(flex: 3),

                      // Logo circular con ondas de audio animadas
                      AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, _) {
                          final pulse =
                              0.5 +
                              0.5 *
                                  math.sin(_waveController.value * 2 * math.pi);
                          return Container(
                            width: 128,
                            height: 128,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [primaryAccent, secondaryAccent],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryAccent.withValues(
                                    alpha: 0.35 + pulse * 0.25,
                                  ),
                                  blurRadius: 32 + pulse * 18,
                                  spreadRadius: 4 + pulse * 4,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(5, (i) {
                                  final phase =
                                      (_waveController.value * 2 * math.pi) +
                                      (i * 0.85);
                                  final h =
                                      18.0 +
                                      26.0 * (0.5 + 0.5 * math.sin(phase));
                                  return Container(
                                    width: 6,
                                    height: h,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 32),

                      const Text(
                        'WAVVY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: Text(
                          'HIGH-RES LOCAL AUDIO PLAYER',
                          style: TextStyle(
                            color: Colors.grey.shade300,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.2,
                          ),
                        ),
                      ),

                      const Spacer(flex: 3),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 28),
                        child: Text(
                          'Toca para continuar',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
