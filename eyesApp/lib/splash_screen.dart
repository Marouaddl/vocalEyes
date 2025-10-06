import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async'; // أضف هذا الاستيراد
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _logoFadeAnimation;
  late Animation<double> _textFadeAnimation;
  late Animation<Offset> _textSlideAnimation;
  late Animation<double> _circlePulseAnimation;
  late Animation<double> _timerScaleAnimation;
  
  int _countdown = 5; // مؤقت 3 ثواني
  late Timer _countdownTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    // تحجيم الشعار مع تأثير نابض
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.8, end: 1.1)
            .chain(CurveTween(curve: Curves.easeOutQuad)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.1, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 50,
      ),
    ]).animate(_controller);

    // دوران لطيف للشعار
    _rotationAnimation = Tween<double>(begin: 0, end: 2 * pi)
        .chain(CurveTween(curve: Curves.easeInOutCubic))
        .animate(_controller);

    // ظهور تدريجي للشعار
    _logoFadeAnimation = Tween<double>(begin: 0, end: 1)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_controller);

    // ظهور تدريجي للنص
    _textFadeAnimation = Tween<double>(begin: 0, end: 1)
        .chain(CurveTween(curve: const Interval(0.6, 1.0, curve: Curves.easeInOut)))
        .animate(_controller);

    // انزلاق النص من الأسفل
    _textSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOutCubic))
     .animate(CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.6, 1.0),
      ));

    // تأثير نبض للدوائر في الخلفية
    _circlePulseAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 1.0), weight: 50),
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 0.0), weight: 50),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    // تأثير تكبير للمؤقت
    _timerScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.2), weight: 50),
      TweenSequenceItem(tween: Tween<double>(begin: 1.2, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _controller.forward().whenComplete(() {
      // بدء المؤقت بعد انتهاء الرسوم المتحركة
      _startCountdown();
    });
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_countdown > 1) {
          _countdown--;
        } else {
          _countdownTimer.cancel();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _countdownTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A237E),
      body: Stack(
        children: [
          // خلفية متدرجة
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1A237E),
                  Color(0xFF283593),
                  Color(0xFF303F9F),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // دوائر متحركة في الخلفية
          CustomPaint(
            painter: _AnimatedCirclesPainter(
              pulseAnimation: _circlePulseAnimation,
              controller: _controller,
            ),
            child: Container(),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // الشعار مع الرسوم المتحركة
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _logoFadeAnimation.value,
                      child: Transform.rotate(
                        angle: _rotationAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.2 * _logoFadeAnimation.value),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.asset(
                                  "assets/logo.png",
                                  width: 100,
                                  height: 100,
                                  filterQuality: FilterQuality.high,
                                ),
                                // تأثير دائري حول الشعار
                                CircularProgressIndicator(
                                  value: _controller.value,
                                  strokeWidth: 2,
                                  color: Colors.white.withOpacity(0.5),
                                  backgroundColor: Colors.transparent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),

                // النص الرئيسي
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textFadeAnimation.value,
                      child: SlideTransition(
                        position: _textSlideAnimation,
                        child: Text(
                          "VocalEyes",
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 1.5,
                            shadows: [
                              Shadow(
                                blurRadius: 10.0,
                                color: Colors.black.withOpacity(0.5),
                                offset: const Offset(2.0, 2.0),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 10),

                // النص الفرعي
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textFadeAnimation.value,
                      child: SlideTransition(
                        position: _textSlideAnimation,
                        child: const Text(
                          "Voice Assistant",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white70,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 40),

                // مؤتمر العد التنازلي
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _timerScaleAnimation.value,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          _countdown.toString(),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // النص في الأسفل
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              opacity: _controller.value > 0.8 ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 800),
              child: const Column(
                children: [
                  Text(
                    "مساعد صوتي للمكفوفين وضعاف البصر",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// رسام الدوائر المتحركة للخلفية
class _AnimatedCirclesPainter extends CustomPainter {
  final Animation<double> pulseAnimation;
  final AnimationController controller;

  _AnimatedCirclesPainter({
    required this.pulseAnimation,
    required this.controller,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final progress = controller.value;
    
    // رسم دوائر متعددة بتأثيرات مختلفة
    for (int i = 0; i < 5; i++) {
      final radius = size.shortestSide * (0.1 + 0.05 * i) * (1 + pulseAnimation.value * 0.2);
      final centerX = size.width * (0.2 + 0.15 * i);
      final centerY = size.height * (0.1 + 0.1 * i);
      
      final paint = Paint()
        ..color = Colors.white.withOpacity(0.03 * (5 - i))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      canvas.drawCircle(Offset(centerX, centerY), radius, paint);
    }

    // رسم جزيئات متحركة
    final particlePaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    final particleCount = 20;
    for (int i = 0; i < particleCount; i++) {
      final angle = 2 * pi * i / particleCount + progress * 2 * pi;
      final radius = size.shortestSide * 0.4;
      final x = size.width / 2 + cos(angle) * radius;
      final y = size.height / 2 + sin(angle) * radius;

      canvas.drawCircle(Offset(x, y), 2.0, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}