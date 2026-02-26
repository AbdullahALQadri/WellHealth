import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart'; // ✅ استيراد اللغة
import 'login_screen.dart';

// استيراد الشاشات
import 'home_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'subscription/subscription_choice_screen.dart';

class MainLayoutScreen extends StatefulWidget {
  static const routeName = '/main-layout';

  @override
  _MainLayoutScreenState createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  
  // الألوان
  static const Color primaryColor = Color(0xFF67BD5A);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color surfaceColor = Colors.white;

  // القائمة الكاملة للشاشات
  final List<Widget> _pages = [
    HomeScreen(), 
    SubscriptionChoiceScreen(), // ✅ مسموح للزائر رؤيتها
    OrdersScreen(),             // 🔒 سيتم حجبها في الـ Build
    ProfileScreen(),            // 🔒 سيتم حجبها في الـ Build
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final lang = Provider.of<LanguageProvider>(context); // ✅ للترجمة
    
    // هل المستخدم زائر؟
    bool isGuest = !authProvider.isAuth;

    return Scaffold(
      backgroundColor: backgroundColor,
      
      // ✅✅ المنطق الذكي لعرض الشاشات (Guest Guard) ✅✅
      body: _buildBody(isGuest, lang),
      
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: surfaceColor,
            selectedItemColor: primaryColor,
            unselectedItemColor: Colors.grey[400],
            selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'Tajawal'),
            unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11, fontFamily: 'Tajawal'),
            elevation: 0,
            
            // ✅ استخدام النصوص المترجمة
            items: [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                activeIcon: Icon(Icons.home_rounded),
                label: lang.getText('nav_home'), // 'الرئيسية'
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.restaurant_menu_outlined),
                activeIcon: Icon(Icons.restaurant_menu_rounded),
                label: lang.getText('nav_subscriptions'), // 'الاشتراكات'
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.shopping_basket_outlined),
                activeIcon: Icon(Icons.shopping_basket_rounded),
                label: lang.getText('nav_orders'), // 'الطلبات'
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: lang.getText('nav_profile'), // 'حسابي'
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ دالة تحديد المحتوى المعروض بناءً على حالة الزائر
  Widget _buildBody(bool isGuest, LanguageProvider lang) {
    // 1. الصفحة الرئيسية (0) واختيار الاشتراكات (1): مسموح للجميع
    if (_currentIndex == 0 || _currentIndex == 1) {
      return _pages[_currentIndex];
    }

    // 2. الصفحات المحمية (الطلبات 2 + الحساب 3): ممنوعة للزائر
    if (isGuest && (_currentIndex == 2 || _currentIndex == 3)) {
      return _buildGuestScreen(lang); // عرض شاشة "يرجى التسجيل"
    }

    // 3. للمستخدم المسجل: اعرض الصفحة المطلوبة
    return _pages[_currentIndex];
  }

  // ✅ شاشة الزائر الجميلة (Guest Placeholder)
  Widget _buildGuestScreen(LanguageProvider lang) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryColor.withOpacity(0.2), primaryColor.withOpacity(0.1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_person_rounded,
                size: 60,
                color: primaryColor,
              ),
            ),
            SizedBox(height: 24),
            Text(
              lang.appLocale.languageCode == 'ar' ? 'هذا القسم يتطلب تسجيل الدخول' : 'Login Required',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            Text(
              lang.appLocale.languageCode == 'ar' 
                  ? 'يرجى تسجيل الدخول أو إنشاء حساب جديد للوصول إلى هذه الميزات.'
                  : 'Please login or create an account to access these features.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey[600],
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32),
            
            // زر تسجيل الدخول
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                  );
                },
                child: Text(
                   lang.getText('login'),
                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}