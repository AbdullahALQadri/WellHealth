// lib/screens/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'main_layout_screen.dart';
import 'login_screen.dart'; // سنبقي هذا من أجل "جدار تسجيل الدخول" لاحقاً
import 'package:video_player/video_player.dart';
import 'dart:math' as math;

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _particlesController;
  late AnimationController _pulseController;
  
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkAuthStatus();
    
    final themeColor = const Color(0xFF67BD5A);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: themeColor.withOpacity(0.9),
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  void _setupAnimations() {
    // التحكم الرئيسي
    _mainController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 2200),
    );

    // تحكم الجزيئات المتحركة
    _particlesController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 3000),
    )..repeat();

    // تحكم النبض
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    // حركة التكبير مع ارتداد أنعم
    _scaleAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Interval(0.0, 0.7, curve: Curves.elasticOut),
    ));

    // حركة الظهور التدريجي
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Interval(0.2, 1.0, curve: Curves.easeIn),
    ));

    // حركة الانزلاق من الأسفل
    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.8),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Interval(0.4, 1.0, curve: Curves.easeOutCubic),
    ));

    // حركة الدوران الخفيفة
    _rotateAnimation = Tween<double>(
      begin: -0.1,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Interval(0.0, 0.7, curve: Curves.easeOut),
    ));

    // حركة النبض
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _mainController.forward();
  }

  // ==========================================================
  // !! --- تم التعديل هنا --- !!
  // ==========================================================
  void _checkAuthStatus() async {
    await Future.delayed(Duration(milliseconds: 2500));
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    // 1. سنحاول تسجيل الدخول بصمت
    // هذا سيقوم بتحديث (authProvider.isAuth) إلى (true) إذا كان هناك توكن صالح
    // أو سيبقيه (false) إذا كان ضيفاً
    await authProvider.checkTokenAndFetchUser();
    
    // نعطي وقتاً إضافياً بسيطاً
    await Future.delayed(Duration(milliseconds: 500));

    if (!context.mounted) return;

    // 2. !! هذا هو الإصلاح !!
    // الآن، نحن ننتقل (دائماً) إلى الشاشة الرئيسية (MainLayoutScreen)
    // سواء كان المستخدم مسجلاً (isAuth = true) أو ضيفاً (isAuth = false)
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        // اذهب دائماً إلى الشاشة الرئيسية
        pageBuilder: (context, animation, secondaryAnimation) => MainLayoutScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          var begin = Offset(1.0, 0.0);
          var end = Offset.zero;
          var curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: Duration(milliseconds: 800),
      ),
    );

    // (تم حذف كود 'else' الذي كان ينقلك إلى LoginScreen)
  }
  // ==========================================================
  // !! --- نهاية التعديل --- !!
  // ==========================================================


  @override
  void dispose() {
    _mainController.dispose();
    _particlesController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF67BD5A);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              themeColor,
              themeColor.withOpacity(0.85),
              Color(0xFF5AAD4D),
              themeColor.withOpacity(0.9),
            ],
            stops: [0.0, 0.3, 0.7, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // خلفية متحركة بجزيئات
            _buildAnimatedParticles(themeColor),
            
            // دوائر متداخلة في الخلفية
            _buildBackgroundCircles(themeColor),
            
            // المحتوى الرئيسي
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // الشعار مع تأثيرات متقدمة
                  AnimatedBuilder(
                    animation: _mainController,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _rotateAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // دائرة نابضة في الخلفية
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, child) {
                                    return Container(
                                      width: 180 * _pulseAnimation.value,
                                      height: 180 * _pulseAnimation.value,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withOpacity(0.1),
                                      ),
                                    );
                                  },
                                ),
                                // دائرة بيضاء مع ظل
                                Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 30,
                                        spreadRadius: 5,
                                        offset: Offset(0, 10),
                                      ),
                                      BoxShadow(
                                        color: themeColor.withOpacity(0.3),
                                        blurRadius: 40,
                                        spreadRadius: -5,
                                        offset: Offset(0, 15),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20.0),
                                    child: Image.asset(
                                      'assets/images/logo_en.png',
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  SizedBox(height: 50),

                  // اسم التطبيق والشعار
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        children: [
                          // اسم التطبيق
                          ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: [
                                Colors.white,
                                Colors.white.withOpacity(0.95),
                              ],
                            ).createShader(bounds),
                            child: Text(
                              ' Well Health',
                              style: TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.3,
                                fontFamily: 'Cairo',
                                letterSpacing: 1.5,
                                shadows: [
                                  Shadow(
                                    blurRadius: 20,
                                    color: Colors.black.withOpacity(0.25),
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          
                          SizedBox(height: 12),
                          
                          // خط فاصل مزخرف
                          Container(
                            width: 120,
                            height: 3,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white,
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          
                          SizedBox(height: 12),
                          
                          // الشعار النصي
                          Text(
                            'Healthy Choices Happy Lives',
                            style: TextStyle(
                              fontSize: 20,
                              color: Colors.white.withOpacity(0.95),
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              fontFamily: 'Cairo',
                              shadows: [
                                Shadow(
                                  blurRadius: 10,
                                  color: Colors.black.withOpacity(0.2),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 70),

                  // مؤشر التحميل المخصص
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            // دائرة خارجية
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                  width: 2,
                                ),
                              ),
                            ),
                            // مؤشر التحميل
                            SizedBox(
                              width: 45,
                              height: 45,
                              child: CircularProgressIndicator(
                                strokeWidth: 3.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                                backgroundColor: Colors.white.withOpacity(0.15),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        Text(
                          'جاري التحميل...',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // زخرفة سفلية محسّنة
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildEnhancedBottomDecoration(themeColor),
            ),
          ],
        ),
      ),
    );
  }

  // جزيئات متحركة في الخلفية
  Widget _buildAnimatedParticles(Color baseColor) {
    return AnimatedBuilder(
      animation: _particlesController,
      builder: (context, child) {
        return Stack(
          children: List.generate(15, (index) {
            final progress = (_particlesController.value + (index * 0.1)) % 1.0;
            final size = 3.0 + (index % 3) * 2.0;
            final opacity = (math.sin(progress * math.pi * 2) * 0.3 + 0.2).clamp(0.0, 1.0);
            
            return Positioned(
              left: (MediaQuery.of(context).size.width * ((index * 0.15 + progress) % 1.0)),
              top: (MediaQuery.of(context).size.height * ((index * 0.2) % 1.0)),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(opacity),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(opacity * 0.5),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }

  // دوائر خلفية متداخلة
  Widget _buildBackgroundCircles(Color baseColor) {
    return Stack(
      children: [
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withOpacity(0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 100,
          left: -100,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Color(0xFF5AAD4D).withOpacity(0.2),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -60,
          right: -40,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withOpacity(0.06),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // زخرفة سفلية محسّنة
  Widget _buildEnhancedBottomDecoration(Color baseColor) {
    return Container(
      height: 140,
      child: Stack(
        children: [
          // موجات متعددة
          CustomPaint(
            size: Size(MediaQuery.of(context).size.width, 140),
            painter: _EnhancedWavePainter(
              color: Colors.white.withOpacity(0.08),
              offset: 0,
            ),
          ),
          CustomPaint(
            size: Size(MediaQuery.of(context).size.width, 140),
            painter: _EnhancedWavePainter(
              color: Colors.white.withOpacity(0.05),
              offset: 20,
            ),
          ),
          // النص السفلي
          Positioned(
            bottom: 35,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.eco_outlined,
                        color: Colors.white.withOpacity(0.8),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'نحو مجتمع صحي',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Cairo',
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.eco_outlined,
                        color: Colors.white.withOpacity(0.8),
                        size: 18,
                      ),
                    ],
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

// رسام الموجات المحسّن
class _EnhancedWavePainter extends CustomPainter {
  final Color color;
  final double offset;

  _EnhancedWavePainter({required this.color, required this.offset});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.7 + offset)
      ..cubicTo(
        size.width * 0.2,
        size.height * 0.5 + offset,
        size.width * 0.3,
        size.height * 0.9 + offset,
        size.width * 0.5,
        size.height * 0.7 + offset,
      )
      ..cubicTo(
        size.width * 0.7,
        size.height * 0.5 + offset,
        size.width * 0.8,
        size.height * 0.9 + offset,
        size.width,
        size.height * 0.7 + offset,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EnhancedWavePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.offset != offset;
  }
}