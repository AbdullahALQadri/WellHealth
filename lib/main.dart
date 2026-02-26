import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';

// استيراد المزودات (Providers)
import 'providers/home_provider.dart';     
import 'providers/auth_provider.dart';
import 'providers/address_provider.dart';  
import 'providers/meal_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/subscription_provider.dart';
import 'providers/subscription_filter_provider.dart';
import 'providers/subscription_details_provider.dart';
import 'providers/health_provider.dart';
import 'providers/order_provider.dart';
import 'providers/language_provider.dart';

// استيراد الشاشات
import 'screens/splash_screen.dart'; 
import 'screens/login_screen.dart'; 
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/my_subscriptions_screen.dart';
import 'screens/main_layout_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()), 
        ChangeNotifierProvider(create: (ctx) => HomeProvider()),
        ChangeNotifierProvider(create: (ctx) => AddressProvider()),
        ChangeNotifierProvider(create: (ctx) => CartProvider()),
        ChangeNotifierProvider(create: (ctx) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (ctx) => MealProvider()),
        ChangeNotifierProvider(create: (ctx) => SubscriptionFilterProvider()),
        ChangeNotifierProvider(create: (ctx) => SubscriptionDetailsProvider()),
        ChangeNotifierProvider(create: (ctx) => HealthProvider()),
        ChangeNotifierProvider(create: (ctx) => OrderProvider()),
        // ✅ تحميل اللغة المحفوظة عند البدء
        ChangeNotifierProvider(create: (ctx) => LanguageProvider()..fetchLocale()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅✅ استخدام Consumer للاستماع لتغيير اللغة ✅✅
    return Consumer<LanguageProvider>(
      builder: (context, language, child) {
        return MaterialApp(
          title: 'Well Health', // يمكن استخدام language.getText('app_name') هنا لاحقاً
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          // ✅ إعدادات اللغة (الديناميكية)
          locale: language.appLocale, 
          supportedLocales: const [
            Locale('ar', ''), 
            Locale('en', ''), 
          ],
          
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          
          // ✅ ضبط اتجاه النص (يمين/يسار) بناءً على اللغة
          builder: (context, child) {
            return Directionality(
              textDirection: language.appLocale.languageCode == 'ar' 
                  ? TextDirection.rtl 
                  : TextDirection.ltr,
              child: child!,
            );
          },

          // الثيم (Theme)
          theme: ThemeData(
            primaryColor: const Color(0xFF67BD5A), 
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF67BD5A),
            ),
            fontFamily: 'Tajawal', 
            scaffoldBackgroundColor: Color(0xFFF8F9FA),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF67BD5A),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 0,
            ),
            textTheme: const TextTheme(
              titleLarge: TextStyle(fontWeight: FontWeight.bold),
              bodyMedium: TextStyle(fontSize: 14.0),
            ),
            useMaterial3: true,
          ),
          
          // المسارات (Routes)
          initialRoute: '/',
          routes: {
            '/': (context) => SplashScreen(),
            '/login': (context) => LoginScreen(),
            '/register': (context) => RegisterScreen(),
            '/main-layout': (context) => MainLayoutScreen(),
            '/home': (context) => HomeScreen(),
            CartScreen.routeName: (context) => CartScreen(),
            CheckoutScreen.routeName: (context) => CheckoutScreen(),
            MySubscriptionsScreen.routeName: (ctx) => MySubscriptionsScreen(),
          },
        );
      },
    );
  }
}