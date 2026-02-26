import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import 'login_screen.dart';
import '../models/user.dart';
import 'edit_profile_screen.dart';
import 'address_screen.dart';
import 'change_password_screen.dart';
import 'my_subscriptions_screen.dart';
import '../screens/orders_screen.dart';
import 'profile_pages/notifications_screen.dart';
import 'profile_pages/faq_screen.dart';
import 'profile_pages/support_screen.dart';
import 'profile_pages/about_app_screen.dart';

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  // Modern Color Palette
  static const Color primaryColor = Color(0xFF67BD5A);
  static const Color primaryDark = Color(0xFF4CAF50);
  static const Color accentColor = Color(0xFF45B5AA);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color surfaceColor = Colors.white;
  static const Color textPrimary = Color(0xFF1A1D2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color errorColor = Color(0xFFEF4444);

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 900),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ✅ تعديل دالة الخروج لتستقبل اللغة
  void _onLogout(LanguageProvider lang) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => _buildLogoutDialog(lang),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      
      await Provider.of<AuthProvider>(context, listen: false).logout();
      
      if (!context.mounted) return;
      
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LoginScreen()),
      );
    }
  }

  // ✅ نافذة تغيير اللغة
  void _showLanguageBottomSheet(BuildContext context, LanguageProvider lang) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(lang.getText('select_lang'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 20),
              
              // خيار العربية
              ListTile(
                leading: Text('🇸🇦', style: TextStyle(fontSize: 24)),
                title: Text('العربية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                trailing: lang.appLocale.languageCode == 'ar' 
                    ? Icon(Icons.check_circle, color: primaryColor) 
                    : null,
                onTap: () {
                  lang.changeLanguage(Locale('ar'));
                  Navigator.pop(ctx);
                },
              ),
              Divider(),
              
              // خيار الإنجليزية
              ListTile(
                leading: Text('🇺🇸', style: TextStyle(fontSize: 24)),
                title: Text('English', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                trailing: lang.appLocale.languageCode == 'en' 
                    ? Icon(Icons.check_circle, color: primaryColor) 
                    : null,
                onTap: () {
                  lang.changeLanguage(Locale('en'));
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogoutDialog(LanguageProvider lang) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: errorColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout_rounded, color: errorColor, size: 28),
            ),
            SizedBox(height: 20),
            Text(
              lang.getText('logout'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 12),
            Text(
              lang.getText('confirm_logout_msg'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: textSecondary,
                height: 1.5,
              ),
            ),
            SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      lang.getText('cancel'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: errorColor,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      lang.getText('logout'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    // ✅ استدعاء مزود اللغة
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          // Decorative Background Elements
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    primaryColor.withOpacity(0.08),
                    primaryColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -60,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accentColor.withOpacity(0.06),
                    accentColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: CustomScrollView(
              physics: BouncingScrollPhysics(),
              slivers: [
                _buildModernAppBar(lang),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            children: [
                              _buildProfileCard(user, lang),
                              SizedBox(height: 24),
                              
                              // ✅ قسم الحساب (مع زر اللغة)
                              _buildModernSection(
                                title: lang.getText('account_section'),
                                icon: Icons.person_rounded,
                                color: primaryColor,
                                items: [
                                  _MenuItem(
                                    icon: Icons.edit_rounded,
                                    title: lang.getText('edit_profile'),
                                    subtitle: lang.getText('update_info'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen())),
                                  ),
                                  _MenuItem(
                                    icon: Icons.location_on_rounded,
                                    title: lang.getText('addresses'),
                                    subtitle: lang.getText('manage_addresses'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddressScreen())),
                                  ),
                                  _MenuItem(
                                    icon: Icons.lock_rounded,
                                    title: lang.getText('change_pass'),
                                    subtitle: lang.getText('protect_account'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangePasswordScreen())),
                                  ),
                                  // ✅✅ زر اللغة الجديد ✅✅
                                  _MenuItem(
                                    icon: Icons.language_rounded,
                                    title: lang.getText('app_lang'),
                                    subtitle: lang.appLocale.languageCode == 'ar' ? 'العربية' : 'English',
                                    onTap: () => _showLanguageBottomSheet(context, lang),
                                  ),
                                ],
                              ),
                              
                              SizedBox(height: 20),
                              
                              // ✅ قسم الخدمات
                              _buildModernSection(
                                title: lang.getText('services_section'),
                                icon: Icons.shopping_bag_rounded,
                                color: accentColor,
                                items: [
                                  _MenuItem(
                                    icon: Icons.history_rounded,
                                    title: lang.getText('my_orders'),
                                    subtitle: lang.getText('prev_orders'),
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => OrdersScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                  _MenuItem(
                                    icon: Icons.subscriptions_rounded,
                                    title: lang.getText('my_subs'),
                                    subtitle: lang.getText('active_subs'),
                                    onTap: () => Navigator.pushNamed(context, MySubscriptionsScreen.routeName),
                                  ),
                                 
                                ],
                              ),
                              
                              SizedBox(height: 20),
                              
                              // ✅ قسم المساعدة
                              _buildModernSection(
                                title: lang.getText('help_section'),
                                icon: Icons.help_rounded,
                                color: Color(0xFFFFB020),
                                items: [
                                  _MenuItem(
                                    icon: Icons.quiz_rounded,
                                    title: lang.getText('faq'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FAQScreen())),
                                  ),
                                  _MenuItem(
                                    icon: Icons.headset_mic_rounded,
                                    title: lang.getText('support'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportScreen())),
                                  ),
                                  _MenuItem(
                                    icon: Icons.info_rounded,
                                    title: lang.getText('about_app'),
                                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AboutAppScreen())),
                                  ),
                                ],
                              ),
                              
                              SizedBox(height: 24),
                              _buildLogoutButton(lang),
                              SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernAppBar(LanguageProvider lang) {
    return SliverAppBar(
      expandedHeight: 140.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: backgroundColor,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor, primaryDark],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      lang.getText('profile_title'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      lang.getText('manage_account'),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(User? user, LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [primaryColor, primaryDark],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.2),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: surfaceColor, width: 3),
                  ),
                  child: Icon(
                    Icons.verified_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? lang.getText('guest'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.email_rounded, size: 14, color: textSecondary),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        user?.email ?? 'No Email',
                        style: TextStyle(
                          fontSize: 13,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primaryColor.withOpacity(0.15),
                        accentColor.withOpacity(0.15),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, size: 14, color: primaryColor),
                      SizedBox(width: 4),
                      Text(
                        lang.getText('vip_client'),
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<_MenuItem> items,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                SizedBox(width: 14),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            return Column(
              children: [
                if (index > 0)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(height: 1, color: Colors.grey.shade100),
                  ),
                _buildMenuItem(item, color),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildMenuItem(_MenuItem item, Color color) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: color, size: 20),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      SizedBox(height: 4),
                      Text(
                        item.subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: textSecondary.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(LanguageProvider lang) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: errorColor.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: errorColor.withOpacity(0.08),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading ? null : () => _onLogout(lang),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            alignment: Alignment.center,
            child: _isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(errorColor),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, color: errorColor, size: 22),
                      SizedBox(width: 10),
                      Text(
                        lang.getText('logout'),
                        style: TextStyle(
                          color: errorColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
}