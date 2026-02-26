import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'health_questionnaire_screen.dart';
import 'ready_packages_screen.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/auth_provider.dart'; // ✅ استيراد المصادقة
import '../login_screen.dart'; // ✅ استيراد شاشة الدخول
import '../../providers/language_provider.dart'; // ✅ استيراد اللغة

// Premium Color Palette
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color primaryLight = Color(0xFFE8F5E8);
const Color secondaryColor = Color(0xFF1E293B);
const Color accentColor = Color(0xFFFF6B6B);
const Color backgroundColor = Color(0xFFF8FAFC);
const Color surfaceColor = Colors.white;
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF475569);
const Color textLight = Color(0xFF94A3B8);

class SubscriptionChoiceScreen extends StatefulWidget {
  @override
  _SubscriptionChoiceScreenState createState() => _SubscriptionChoiceScreenState();
}

class _SubscriptionChoiceScreenState extends State<SubscriptionChoiceScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation1;
  late Animation<Offset> _slideAnimation2;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Interval(0.0, 0.6, curve: Curves.easeOut)),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Interval(0.2, 1.0, curve: Curves.elasticOut)),
    );

    _slideAnimation1 = Tween<Offset>(
      begin: Offset(-0.5, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Interval(0.3, 1.0, curve: Curves.easeOutBack),
    ));

    _slideAnimation2 = Tween<Offset>(
      begin: Offset(0.5, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Interval(0.4, 1.0, curve: Curves.easeOutBack),
    ));

    Future.delayed(Duration(milliseconds: 300), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ✅✅ دالة التحقق من الزائر ✅✅
  void _checkAuthAndNavigate(Widget destination) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    if (!authProvider.isAuth) {
      // إذا كان زائر، افتح شاشة التسجيل
      Navigator.of(context).push(
        MaterialPageRoute(builder: (ctx) => LoginScreen(), fullscreenDialog: true),
      );
    } else {
      // إذا كان مسجلاً، اذهب للوجهة
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => destination),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    bool isAr = lang.appLocale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              child: Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Premium App Bar
                    _buildAppBar(lang),
                    SizedBox(height: 10),
                    
                    // Header Section
                    _buildHeaderSection(isAr),
                    SizedBox(height: 30),
                    
                    // Choice Cards
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          // Ready Packages Card
                          SlideTransition(
                            position: _slideAnimation1,
                            child: FadeTransition(
                              opacity: _fadeAnimation,
                              child: _buildPremiumChoiceCard(
                                icon: Icons.auto_awesome_rounded,
                                title: lang.getText('ready_packages'), // 'الباقات الجاهزة'
                                description: isAr 
                                    ? 'اختر من باقاتنا المميزة والمعدة مسبقاً بخبراء التغذية'
                                    : 'Choose from our premium packages prepared by nutrition experts',
                                gradient: [Color(0xFF667EEA), Color(0xFF764BA2)],
                                // ✅ استخدام دالة التحقق
                                onTap: () => _checkAuthAndNavigate(ReadyPackagesScreen()),
                              ),
                            ),
                          ),
                          SizedBox(height: 20),
                          
                          // Custom Plan Card
                          SlideTransition(
                            position: _slideAnimation2,
                            child: FadeTransition(
                              opacity: _fadeAnimation,
                              child: _buildPremiumChoiceCard(
                                icon: Icons.tune_rounded,
                                title: lang.getText('custom_plan'), // 'صمم باقتك'
                                description: isAr
                                    ? 'اختر وجباتك، السناكس، والمدة التي تناسب أهدافك الصحية'
                                    : 'Customize your meals, snacks, and duration to fit your goals',
                                gradient: [primaryColor, primaryDark],
                                // ✅ استخدام دالة التحقق
                                onTap: () => _checkAuthAndNavigate(HealthQuestionnaireScreen()),
                              ),
                            ),
                          ),
                          
                          SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ========== PREMIUM APP BAR ==========
  Widget _buildAppBar(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
               // إذا كانت الصفحة جزء من التابات، هذا الزر قد لا يعمل كما تتوقع،
               // لكن إذا فتحت من الرئيسية سيعمل بشكل صحيح.
               if (Navigator.canPop(context)) {
                 Navigator.of(context).pop();
               } else {
                 // العودة للرئيسية (Tab 0) إذا تعذر الرجوع
                 Navigator.of(context).pushReplacementNamed('/main-layout');
               }
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: surfaceColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.arrow_back_ios_rounded, size: 18, color: textPrimary),
            ),
          ),
          SizedBox(width: 16),
          Text(
            lang.getText('start_subscription'), // 'بدء الاشتراك'
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ========== HEADER SECTION ==========
  Widget _buildHeaderSection(bool isAr) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Text(
                isAr ? 'اختر رحلتك الصحية' : 'Choose Your Journey',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                  height: 1.2,
                ),
              ),
            ),
          ),
          SizedBox(height: 10),
          FadeTransition(
            opacity: _fadeAnimation,
            child: Text(
              isAr ? 'اختر الطريقة التي تناسب أسلوب حياتك وأهدافك الصحية' : 'Select the path that fits your lifestyle and health goals',
              style: TextStyle(
                fontSize: 15,
                color: textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========== PREMIUM CHOICE CARD ==========
  Widget _buildPremiumChoiceCard({
    required IconData icon,
    required String title,
    required String description,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return TweenAnimationBuilder(
      duration: Duration(milliseconds: 200),
      tween: Tween<double>(begin: 1.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Card(
            elevation: 8,
            shadowColor: gradient.first.withOpacity(0.3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: EdgeInsets.all(24),
                    child: Stack(
                      children: [
                        // Background Pattern
                        Positioned(
                          right: -20,
                          top: -20,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        
                        // Content
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(icon, color: Colors.white, size: 26),
                                ),
                                Spacer(),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              description,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}