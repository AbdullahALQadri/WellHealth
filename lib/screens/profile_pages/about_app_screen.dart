import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart'; // تأكد من وجود هذه المكتبة في pubspec.yaml
import '../../utils/constants.dart';
import '../../providers/language_provider.dart';

// الألوان (نفس ستايلك)
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class AboutAppScreen extends StatefulWidget {
  @override
  _AboutAppScreenState createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String _aboutText = '';
  String _version = '';
  String? _logoUrl;
  
  // ✅ قائمة الميزات الديناميكية
  List<dynamic> _features = [];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // تأكد من الرابط
  final String _apiUrl = '${AppConstants.apiUrl}/app-settings';
  final String _serverBaseUrl = AppConstants.baseUrl;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _fetchSettings();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchSettings() async {
    try {
      final response = await http.get(
        Uri.parse(_apiUrl), 
        headers: {'Accept': 'application/json'}
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _aboutText = data['data']['about_text'] ?? '';
              _version = data['data']['app_version'] ?? '1.0.0';
              
              // ✅ جلب الميزات من الـ API
              _features = data['data']['features'] ?? [];

              // معالجة اللوجو
              String? rawLogo = data['data']['app_logo'];
              if (rawLogo != null && rawLogo.isNotEmpty) {
                 if (!rawLogo.startsWith('http')) {
                    if (!rawLogo.startsWith('storage/')) rawLogo = 'storage/$rawLogo';
                    _logoUrl = '$_serverBaseUrl/$rawLogo';
                 } else {
                    _logoUrl = rawLogo;
                 }
              }
              _isLoading = false;
              _animationController.forward();
            });
          }
        }
      } else {
         if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching settings: $e");
      if (mounted) setState(() { 
        _isLoading = false; 
        _animationController.forward(); 
      });
    }
  }

  // دالة مساعدة لتحويل اسم الأيقونة النصي إلى أيقونة Flutter
  IconData _getIcon(String? iconName) {
      switch (iconName) {
          case 'restaurant_menu': return Icons.restaurant_menu_rounded;
          case 'delivery_dining': return Icons.delivery_dining_rounded;
          case 'favorite': return Icons.favorite_rounded;
          default: return Icons.check_circle_rounded;
      }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          lang.getText('about_app'),
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              primaryColor.withOpacity(0.05),
              Colors.white,
            ],
          ),
        ),
        child: _isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: primaryColor,
                      strokeWidth: 3,
                    ),
                    SizedBox(height: 16),
                    Text(
                      lang.getText('loading_data'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            : FadeTransition(
                opacity: _fadeAnimation,
                child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32),
                    child: Column(
                      children: [
                        // ✅ اللوجو المحسّن
                        _buildLogo(),

                        SizedBox(height: 20),

                        // العنوان
                        Text(
                          lang.getText('wellhealth'),
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                            letterSpacing: 1,
                          ),
                        ),

                        SizedBox(height: 8),

                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            lang.getText('healthy_meals_system'),
                            style: TextStyle(
                              fontSize: 15,
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        SizedBox(height: 40),

                        // النص التعريفي
                        Container(
                          padding: EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.1),
                                blurRadius: 20,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: primaryColor,
                                size: 32,
                              ),
                              SizedBox(height: 16),
                              Text(
                                _aboutText.isNotEmpty ? _aboutText : lang.getText('no_description'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.8,
                                  color: secondaryColor,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 32),

                        // ✅ عرض الميزات الديناميكية (بنفس ستايلك)
                        if (_features.isNotEmpty)
                          Text(
                            lang.getText('features'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: secondaryColor,
                            ),
                          ),
                        
                        if (_features.isNotEmpty)
                          SizedBox(height: 16),

                        if (_features.isNotEmpty)
                          ..._features.map((feature) {
                              return Column(
                                  children: [
                                      _buildFeatureRow(
                                          _getIcon(feature['icon']),
                                          feature['title'] ?? '',
                                          feature['desc'] ?? ''
                                      ),
                                      SizedBox(height: 16),
                                  ]
                              );
                          }).toList(),

                        SizedBox(height: 40),

                        // معلومات الإصدار والحقوق
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primaryColor.withOpacity(0.15),
                                primaryColor.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified_rounded, color: primaryColor, size: 18),
                              SizedBox(width: 8),
                              Text(
                                '${lang.getText('app_version')} $_version',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 20),

                        Text(
                          '© 2025 ${lang.getText('wellhealth')}. ${lang.getText('all_rights_reserved')}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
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

  // ودجت اللوجو (مع الكاش السريع)
  Widget _buildLogo() {
    return Hero(
      tag: 'app_logo',
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 25,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: _logoUrl != null
            ? ClipOval(
                child: CachedNetworkImage(
                  imageUrl: _logoUrl!,
                  fit: BoxFit.cover,
                  width: 120,
                  height: 120,
                  // تحميل سريع
                  memCacheWidth: 240,
                  memCacheHeight: 240,
                  placeholder: (context, url) => Container(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(
                      color: primaryColor,
                      strokeWidth: 2,
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    padding: EdgeInsets.all(25),
                    child: Icon(
                      Icons.health_and_safety_rounded,
                      size: 60,
                      color: primaryColor,
                    ),
                  ),
                ),
              )
            : Container(
                padding: EdgeInsets.all(25),
                child: Icon(
                  Icons.health_and_safety_rounded,
                  size: 60,
                  color: primaryColor,
                ),
              ),
      ),
    );
  }

  // ودجت الميزات (بنفس ستايلك الأصلي)
  Widget _buildFeatureRow(IconData icon, String title, String subtitle) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withOpacity(0.1)),
        boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: Offset(0, 2))
        ]
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 24),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: secondaryColor,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}