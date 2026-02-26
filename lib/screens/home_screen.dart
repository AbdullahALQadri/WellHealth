import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import 'cart_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/home_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/language_provider.dart';
import '../utils/helpers.dart'; // ✅ استيراد الملف المساعد
import 'login_screen.dart';
import 'plan_details_screen.dart';
import 'subscription/health_questionnaire_screen.dart';
import 'meals_screen.dart';
import 'daily_menu_screen.dart';
import 'menu_showcase_screen.dart';
import '../utils/constants.dart';
import '../utils/media_query_values.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  // Premium Color Palette
  static const Color primaryColor = Color(0xFF67BD5A);
  static const Color primaryDark = Color(0xFF5AAD4F);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color surfaceColor = Colors.white;
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color accentColor = Color(0xFFFF6B6B);

  // Animations
  late AnimationController _mainController;
  late AnimationController _waveController;
  late AnimationController _shineController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _waveAnimation;
  late Animation<double> _shineAnimation;

  bool _isInit = true;
  final PageController _packagesController = PageController(viewportFraction: 0.85);
  final ScrollController _scrollController = ScrollController();

  // متغير الفئة المختارة (للمنيو اليومي)
  String _selectedCategory = 'all'; 

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupSystemUI();
  }

  void _initializeAnimations() {
    _mainController = AnimationController(vsync: this, duration: Duration(milliseconds: 1500));
    _waveController = AnimationController(vsync: this, duration: Duration(milliseconds: 4000))..repeat(reverse: true);
    _shineController = AnimationController(vsync: this, duration: Duration(milliseconds: 2000))..repeat();

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: Interval(0.0, 0.7, curve: Curves.easeOutQuart)),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(parent: _mainController, curve: Interval(0.3, 1.0, curve: Curves.easeOutBack)),
    );
    _waveAnimation = Tween<double>(begin: -0.1, end: 0.1).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOutSine),
    );
    _shineAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(_shineController);

    Future.delayed(Duration(milliseconds: 400), () {
      if (mounted) _mainController.forward();
    });
  }

  void _setupSystemUI() {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: backgroundColor,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      _isInit = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          Provider.of<HomeProvider>(context, listen: false).fetchHomeData(authProvider.token, forceRefresh: false);
        }
      });
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _waveController.dispose();
    _shineController.dispose();
    _packagesController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showLoginPrompt(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (ctx) => LoginScreen(), fullscreenDialog: true));
  }

  void _addToCart(dynamic item, LanguageProvider lang) {
    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      
      // ✅ استخدام Helpers.translate لاسم الوجبة
      String itemName = Helpers.translate(context, item, 'name') ?? item['name']?.toString() ?? '';
      double price = 0.0;
      if (item['price'] is String) price = double.tryParse(item['price']) ?? 0.0;
      else if (item['price'] is num) price = (item['price'] as num).toDouble();

      cartProvider.addItem(item['id'].toString(), itemName, price);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${lang.getText('success')}: $itemName'),
        backgroundColor: primaryColor,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ));
    } catch (e) {
      print('${lang.getText('error')}: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final homeProvider = Provider.of<HomeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    
    final bool isGuest = !authProvider.isAuth;
    final String userName = authProvider.user?.name ?? lang.getText('guest');

    // 1. استخراج الفئات
    List<String> categories = ['all'];
    if (homeProvider.menuItems.isNotEmpty) {
      final uniqueCats = homeProvider.menuItems
          .map((item) => item['category']?.toString() ?? lang.getText('unknown'))
          .toSet()
          .toList();
      categories.addAll(uniqueCats);
    }

    // 2. فلترة الوجبات
    List<dynamic> displayedMeals = _selectedCategory == 'all'
        ? homeProvider.menuItems
        : homeProvider.menuItems.where((item) => (item['category']?.toString() ?? lang.getText('unknown')) == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: backgroundColor,
      body: RefreshIndicator(
        onRefresh: () async => await homeProvider.fetchHomeData(authProvider.token, forceRefresh: true),
        color: primaryColor,
        child: CustomScrollView(
          controller: _scrollController,
          physics: BouncingScrollPhysics(),
          slivers: [
            _buildPremiumAppBar(isGuest, lang),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  SizedBox(height: 16),
                  
                  // الترحيب
                  _buildHeroWelcomeSection(userName, isGuest, homeProvider.heroImage, lang),
                  
                  SizedBox(height: 32),
                  
                  // البانر
                  _buildPromoBanner(homeProvider.promoText, lang),
                  if (homeProvider.promoText.isNotEmpty) SizedBox(height: 32),
                  
                  // الباقات المميزة
                  _buildFeaturedPackagesSection(homeProvider.featuredPackages, isGuest, lang),
                  

                  SizedBox(height: 32),

                  // ✅ المنيو اليومي (مع الفئات)
                  if (homeProvider.isDailyMenuEnabled) ...[
                     Padding(
                       padding: EdgeInsets.symmetric(horizontal: 20),
                       child: Row(
                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
                         children: [
                           Text(lang.getText('daily_menu'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textPrimary)),
                           TextButton(
                             onPressed: () => isGuest ? _showLoginPrompt(context) : Navigator.of(context).push(MaterialPageRoute(builder: (_) => DailyMenuScreen())),
                             child: Row(mainAxisSize: MainAxisSize.min, children: [Text(lang.getText('view_all'), style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600, fontSize: 14)), SizedBox(width: 4), Icon(Icons.arrow_forward_ios_rounded, size: 14, color: primaryColor)])
                           )
                         ],
                       ),
                     ),
                     
                     if (categories.length > 1) 
                        _buildCategoryFilter(categories, lang),

                     SizedBox(height: 12),
                     
                     _buildDailyMenuSection(displayedMeals, isGuest, lang),
                  ],

                  SizedBox(height: 32),

                  // ✅✅✅ القسم الجديد: معرض وجبات الاشتراكات ✅✅✅
                  // يظهر تحت المنيو اليومي مباشرة
                  _buildSubscriptionMenuShowcase(lang),

                  SizedBox(height: 32),

                  if (!isGuest) ...[
                      SizedBox(height: 32),
                  ],
                  
                  _buildMotivationalSection(lang),
                  
                  SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅✅ ويدجت معرض وجبات الاشتراكات (الجديدة) ✅✅
  Widget _buildSubscriptionMenuShowcase(LanguageProvider lang) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            // بطاقة دعائية عريضة
            InkWell(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => MenuShowcaseScreen()));
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: Offset(0, 5))
                  ],
                  border: Border.all(color: primaryColor.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    // أيقونة كبيرة
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFFFF3E0), // لون برتقالي فاتح
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.menu_book_rounded, size: 32, color: Colors.orange),
                    ),
                    SizedBox(width: 16),
                    
                    // النصوص
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.getText('menu_title'),
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
                          ),
                          SizedBox(height: 4),
                          Text(
                            lang.getText('menu_note'),
                            style: TextStyle(fontSize: 12, color: textSecondary, height: 1.4),
                          ),
                        ],
                      ),
                    ),

                    // سهم
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: primaryColor),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(List<String> categories, LanguageProvider lang) {
    return Container(
      height: 45,
      margin: EdgeInsets.only(top: 10, bottom: 5),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = _selectedCategory == cat;
          String label = cat == 'all' ? lang.getText('all') : cat;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300),
              margin: EdgeInsets.only(right: 10),
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? primaryColor : Colors.grey.shade300),
                boxShadow: isSelected ? [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 8, offset: Offset(0, 4))] : [],
              ),
              child: Center(child: Text(label, style: TextStyle(color: isSelected ? Colors.white : textSecondary, fontWeight: FontWeight.bold, fontSize: 14))),
            ),
          );
        },
      )
    );
  }

  SliverAppBar _buildPremiumAppBar(bool isGuest, LanguageProvider lang) {
    return SliverAppBar(
      expandedHeight: 120,
      floating: true, pinned: true, elevation: 0,
      backgroundColor: surfaceColor, surfaceTintColor: surfaceColor,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(color: surfaceColor, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 2))]),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lang.getText('app_name'), style: TextStyle(color: primaryColor, fontSize: 28, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text(lang.getText('health_priority'), style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  Row(
                    children: [
                      SizedBox(width: 12),
                      Consumer<CartProvider>(
                        builder: (ctx, cart, child) => Stack(
                          children: [
                            _buildAppBarIcon(Icons.shopping_bag_outlined, () => isGuest ? _showLoginPrompt(context) : Navigator.of(context).pushNamed(CartScreen.routeName)),
                            if (cart.itemCount > 0 && !isGuest)
                              Positioned(right: -2, top: -2, child: CircleAvatar(radius: 10, backgroundColor: accentColor, child: Text(cart.itemCount > 9 ? '9+' : cart.itemCount.toString(), style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)))),
                          ],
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
    );
  }

  Widget _buildAppBarIcon(IconData icon, VoidCallback? onPressed) {
    return InkWell(
      borderRadius: BorderRadius.circular(30), 
      onTap: onPressed, 
      child: Container(
        padding: EdgeInsets.all(10), 
        decoration: BoxDecoration(
          color: backgroundColor, 
          shape: BoxShape.circle, 
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6)]
        ), 
        child: Icon(icon, size: 24, color: textPrimary)
      )
    );
  }

  Widget _buildPromoBanner(String text, LanguageProvider lang) {
    if (text.isEmpty) return SizedBox.shrink();
    return FadeTransition(
      opacity: _fadeAnimation, 
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20), 
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16), 
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [primaryColor, primaryDark]), 
          borderRadius: BorderRadius.circular(16), 
          boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 12, offset: Offset(0, 6))]
        ), 
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10), 
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2), 
                shape: BoxShape.circle
              ), 
              child: Icon(Icons.local_offer_rounded, color: Colors.white, size: 24)
            ), 
            SizedBox(width: 15), 
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Text(
                    lang.getText('special_offer'), 
                    style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12, fontWeight: FontWeight.bold)
                  ), 
                  SizedBox(height: 4), 
                  Text(
                    text, 
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, height: 1.3)
                  )
                ]
              )
            )
          ]
        )
      )
    );
  }

  Widget _buildHeroWelcomeSection(String userName, bool isGuest, String? heroImage, LanguageProvider lang) {
    String? imageUrl = heroImage;
    if (imageUrl != null && !imageUrl.startsWith('http')) {
       if (!imageUrl.startsWith('storage/')) imageUrl = 'storage/$imageUrl';
       imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }
    return FadeTransition(
      opacity: _fadeAnimation, 
      child: SlideTransition(
        position: _slideAnimation, 
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 20), 
          padding: EdgeInsets.all(28), 
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24), 
            boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 25, offset: Offset(0, 10))], 
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [primaryColor, primaryDark])
          ), 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween, 
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Text(
                      isGuest ? lang.getText('welcome_guest') : lang.getText('welcome_back'), 
                      style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16, fontWeight: FontWeight.w500)
                    ), 
                    SizedBox(height: 8), 
                    Text(
                      userName, 
                      style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, height: 1.2)
                    ), 
                    SizedBox(height: 12), 
                    Text(
                      isGuest ? lang.getText('join_journey') : lang.getText('continue_journey'), 
                      style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14, height: 1.4)
                    ), 
                    if (isGuest) ...[
                      SizedBox(height: 20), 
                      SizedBox(
                        width: double.infinity, 
                        child: ElevatedButton(
                          onPressed: () => _showLoginPrompt(context), 
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white, 
                            foregroundColor: primaryColor, 
                            padding: EdgeInsets.symmetric(vertical: 14), 
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ), 
                          child: Text(
                            lang.getText('start_now'), 
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                          )
                        )
                      )
                    ]
                  ]
                )
              ),
              SizedBox(width: 15),
              if (imageUrl != null) 
                Container(
                  width: 90, 
                  height: 90, 
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), 
                    borderRadius: BorderRadius.circular(20), 
                    border: Border.all(color: Colors.white.withOpacity(0.3), width: 1), 
                    image: DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.contain)
                  )
                ) 
              else 
                AnimatedBuilder(
                  animation: _waveAnimation, 
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, _waveAnimation.value * 5), 
                    child: Container(
                      width: 90, 
                      height: 90, 
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2), 
                        shape: BoxShape.circle
                      ), 
                      child: Icon(
                        isGuest ? Icons.person_outline : Icons.health_and_safety_rounded, 
                        color: Colors.white, 
                        size: 40
                      )
                    )
                  )
                ),
            ]
          )
        )
      )
    );
  }

  Widget _buildFeaturedPackagesSection(List<dynamic> packages, bool isGuest, LanguageProvider lang) {
    if (packages.isEmpty) return _buildEmptySection(Icons.card_giftcard_rounded, lang.getText('no_packages'), lang.getText('stay_tuned'), lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, 
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20), 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween, 
            children: [
              Text(
                lang.getText('featured_packages'), 
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textPrimary)
              ), 
              TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MealsScreen())), 
                child: Row(
                  mainAxisSize: MainAxisSize.min, 
                  children: [
                    Text(
                      lang.getText('view_all'), 
                      style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600, fontSize: 14)
                    ), 
                    SizedBox(width: 4), 
                    Icon(Icons.arrow_forward_ios_rounded, size: 14, color: primaryColor)
                  ]
                )
              )
            ]
          )
        ),
        SizedBox(height: 16),
        Container(
          height: 300, 
          child: PageView.builder(
            controller: _packagesController, 
            itemCount: packages.length, 
            itemBuilder: (context, index) => _buildPremiumPackageCard(packages[index], isGuest, index, lang)
          )
        ),
      ]
    );
  }

  Widget _buildPremiumPackageCard(dynamic package, bool isGuest, int index, LanguageProvider lang) {
    return AnimatedBuilder(
      animation: _packagesController, 
      builder: (context, child) {
        double page = _packagesController.position.haveDimensions ? _packagesController.page! - index : 0;
        final scale = (1 - page.abs() * 0.1).clamp(0.9, 1.0);
        String? imageUrl = package['image_url'];
        if (imageUrl != null && !imageUrl.startsWith('http')) {
          if (!imageUrl.startsWith('storage/')) imageUrl = 'storage/$imageUrl';
          imageUrl = '${AppConstants.baseUrl}/$imageUrl';
        }
        return Transform.scale(
          scale: scale, 
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8), 
            child: InkWell(
              borderRadius: BorderRadius.circular(20), 
              onTap: () => isGuest ? _showLoginPrompt(context) : Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PlanDetailsScreen(package: package))
              ), 
              child: Card(
                elevation: 8, 
                shadowColor: Colors.black.withOpacity(0.1), 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), 
                child: Container(
                  decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(20)), 
                  child: Column(
                    children: [
                      Expanded(
                        flex: 3, 
                        child: Container(
                          width: double.infinity, 
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)), 
                            color: primaryColor.withOpacity(0.1)
                          ), 
                          child: Stack(
                            fit: StackFit.expand, 
                            children: [
                              if (imageUrl != null) 
                                ClipRRect(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)), 
                                  child: Image.network(
                                    imageUrl, 
                                    fit: BoxFit.cover, 
                                    errorBuilder: (_,__,___) => Center(child: Icon(Icons.broken_image, color: Colors.grey))
                                  )
                                ) 
                              else 
                                Center(child: Icon(Icons.workspace_premium_rounded, color: primaryColor, size: 40)),
                              if (package['duration_in_days'] != null) 
                                Positioned(
                                  top: 12, 
                                  right: 12, 
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6), 
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.95), 
                                      borderRadius: BorderRadius.circular(12), 
                                      boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]
                                    ), 
                                    child: Text(
                                      '${package['duration_in_days']} ${lang.getText('day')}', 
                                      style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.bold)
                                    )
                                  )
                                ),
                            ]
                          )
                        )
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: context.width * 0.035, vertical: context.width * 0.02),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      Helpers.translate(context, package, 'name') ?? lang.getText('unnamed_package'),
                                      style: TextStyle(color: textPrimary, fontSize: context.width * 0.04, fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      Helpers.translate(context, package, 'description') ?? '...',
                                      style: TextStyle(color: textSecondary, fontSize: context.width * 0.028, height: 1.3),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis
                                    )
                                  ]
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${package['price'] ?? '--'} ${lang.getText('sar')}',
                                      style: TextStyle(color: primaryColor, fontSize: context.width * 0.042, fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    width: context.width * 0.085,
                                    height: context.width * 0.085,
                                    decoration: BoxDecoration(
                                      color: primaryColor,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 6, offset: Offset(0, 3))]
                                    ),
                                    child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: context.width * 0.045)
                                  )
                                ]
                              ),
                            ]
                          )
                        )
                      ),
                    ]
                  )
                )
              )
            )
          )
        );
      }
    );
  }

  Widget _buildDailyMenuSection(List<dynamic> menuItems, bool isGuest, LanguageProvider lang) {
    if (menuItems.isEmpty) return _buildEmptySection(Icons.restaurant_menu_rounded, lang.getText('no_menu'), lang.getText('stay_tuned'), lang);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20), 
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal, 
        physics: BouncingScrollPhysics(), 
        child: Row(
          children: menuItems.asMap().entries.map((e) => _buildMealCard(e.value, isGuest, e.key, lang)).toList()
        )
      )
    );
  }

  Widget _buildMealCard(dynamic item, bool isGuest, int index, LanguageProvider lang) {
    // ✅ استخدام Helpers.translate للترجمة الديناميكية
    String name = Helpers.translate(context, item, 'name') ?? item['name']?.toString() ?? lang.getText('meal');
    String price = item['price']?.toString() ?? '--';
    dynamic calories = item['calories'];
    String? imageUrl = item['image_url'];
    if (imageUrl != null && !imageUrl.startsWith('http')) {
      if (!imageUrl.startsWith('storage/')) imageUrl = 'storage/$imageUrl';
      imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }

    return Container(
      width: 140, 
      margin: EdgeInsets.only(right: index == 0 ? 0 : 12),
      child: Card(
        elevation: 4, 
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Container(
              height: 100, 
              width: double.infinity, 
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1), 
                borderRadius: BorderRadius.vertical(top: Radius.circular(16))
              ),
              child: imageUrl != null && imageUrl.isNotEmpty 
                  ? ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(16)), 
                      child: Image.network(
                        imageUrl, 
                        fit: BoxFit.cover, 
                        errorBuilder: (_,__,___) => Icon(Icons.broken_image, color: Colors.grey)
                      )
                    ) 
                  : Icon(Icons.restaurant_rounded, color: primaryColor, size: 30)
            ),
            Padding(
              padding: EdgeInsets.all(10), 
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Text(
                    name, 
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textPrimary), 
                    maxLines: 2, 
                    overflow: TextOverflow.ellipsis
                  ),
                  if (calories != null) ...[
                    SizedBox(height: 4), 
                    Text(
                      '$calories ${lang.getText('cal')}', 
                      style: TextStyle(fontSize: 11, color: textSecondary)
                    )
                  ],
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                    children: [
                      Text(
                        '$price ${lang.getText('sar')}', 
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryColor)
                      ),
                      InkWell(
                        onTap: () => isGuest ? _showLoginPrompt(context) : _addToCart(item, lang), 
                        child: CircleAvatar(
                          radius: 14, 
                          backgroundColor: primaryColor, 
                          child: Icon(Icons.add, size: 16, color: Colors.white)
                        )
                      ),
                    ]
                  ),
                ]
              )
            ),
          ]
        )
      )
    );
  }

  Widget _buildMotivationalSection(LanguageProvider lang) {
    return FadeTransition(
      opacity: _fadeAnimation, 
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20), 
        padding: EdgeInsets.all(24), 
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [primaryColor, primaryDark]), 
          borderRadius: BorderRadius.circular(20), 
          boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 20, offset: Offset(0, 8))]
        ), 
        child: Column(
          children: [
            Icon(Icons.health_and_safety_rounded, size: 35, color: Colors.white),
            SizedBox(height: 12),
            Text(lang.getText('invest_health'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 8),
            Text(lang.getText('invest_desc'), style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9), height: 1.4), textAlign: TextAlign.center),
          ]
        )
      )
    );
  }

  Widget _buildEmptySection(IconData icon, String title, String subtitle, LanguageProvider lang) {
    return FadeTransition(
      opacity: _fadeAnimation, 
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20), 
        padding: EdgeInsets.all(30), 
        decoration: BoxDecoration(
          color: surfaceColor, 
          borderRadius: BorderRadius.circular(20), 
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: Offset(0, 8))]
        ), 
        child: Column(
          children: [
            Icon(icon, size: 45, color: textLight),
            SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary)),
            SizedBox(height: 6),
            Text(subtitle, style: TextStyle(color: textSecondary, fontSize: 13), textAlign: TextAlign.center),
          ]
        )
      )
    );
  }
}