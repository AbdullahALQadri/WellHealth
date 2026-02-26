import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/home_provider.dart';
import '../providers/language_provider.dart'; // أضف هذا
import 'plan_details_screen.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';

class MealsScreen extends StatefulWidget {
  @override
  _MealsScreenState createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> with SingleTickerProviderStateMixin {
  static const Color primaryColor = Color(0xFF67BD5A);
  static const Color primaryDark = Color(0xFF4CAF50);
  static const Color accentColor = Color(0xFF45B5AA);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color surfaceColor = Colors.white;
  static const Color textPrimary = Color(0xFF1A1D2E);
  static const Color textSecondary = Color(0xFF6B7280);

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late LanguageProvider _lang; // أضف هذا

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: Duration(milliseconds: 800));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Interval(0.0, 0.6, curve: Curves.easeOut)),
    );

    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Interval(0.2, 1.0, curve: Curves.easeOutCubic)),
    );

    _animationController.forward();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    return Consumer<HomeProvider>(
      builder: (context, homeProvider, child) {
        final packages = homeProvider.featuredPackages;
        final isLoading = homeProvider.isLoading;

        return Scaffold(
          backgroundColor: backgroundColor,
          body: Stack(
            children: [
              Positioned(
                top: -100,
                right: -100,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [primaryColor.withOpacity(0.08), Colors.transparent]),
                  ),
                ),
              ),
              Positioned(
                bottom: -80,
                left: -80,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [accentColor.withOpacity(0.06), Colors.transparent]),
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
                      sliver: isLoading && packages.isEmpty
                          ? SliverFillRemaining(child: _buildLoadingState())
                          : packages.isEmpty
                              ? SliverFillRemaining(child: _buildEmptyState(lang))
                              : SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (ctx, index) {
                                      final package = packages[index] as Map<String, dynamic>;
                                      return FadeTransition(
                                        opacity: _fadeAnimation,
                                        child: SlideTransition(
                                          position: _slideAnimation,
                                          child: _buildPackageCard(context, package, index, lang),
                                        ),
                                      );
                                    },
                                    childCount: packages.length,
                                  ),
                                ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModernAppBar(LanguageProvider lang) {
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: backgroundColor,
      leading: Padding(
        padding: EdgeInsets.only(right: 12, top: 8),
        child: Container(
          margin: EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: textPrimary, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: EdgeInsetsDirectional.only(start: 20, bottom: 16),
        title: Text(
          lang.getText('available_packages'),
          style: TextStyle(
            color: textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(child: CircularProgressIndicator(color: primaryColor));
  }

  Widget _buildEmptyState(LanguageProvider lang) {
    return Center(child: Text(lang.getText('no_packages_available'), style: TextStyle(color: textSecondary, fontSize: 16)));
  }

  Widget _buildPackageCard(BuildContext context, Map<String, dynamic> package, int index, LanguageProvider lang) {
    String? imageUrl = package['image_url'];
    if (imageUrl != null && !imageUrl.startsWith('http')) {
       if (!imageUrl.startsWith('storage/')) {
           imageUrl = 'storage/$imageUrl';
       }
       imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }

    return Container(
      margin: EdgeInsets.only(bottom: 20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlanDetailsScreen(package: package))),
          child: Container(
            constraints: BoxConstraints(minHeight: 220),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    color: primaryColor.withOpacity(0.1),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                        if (imageUrl != null)
                          ClipRRect(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => 
                                  Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                            ),
                          )
                        else
                          Center(child: Icon(Icons.card_giftcard_rounded, color: primaryColor, size: 50)),

                        if (package['duration_in_days'] != null)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: surfaceColor.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.calendar_today_rounded, color: primaryColor, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    '${package['duration_in_days']} ${lang.getText('day')}',
                                    style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),

                Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              package['name'] ?? lang.getText('unnamed_package'),
                              style: TextStyle(color: textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: accentColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              lang.getText('featured'),
                              style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        package['description'] ?? lang.getText('no_description'),
                        style: TextStyle(color: textSecondary, fontSize: 14, height: 1.5),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 16),
                      Divider(color: Colors.grey[200]),
                      SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lang.getText('price'), style: TextStyle(color: textSecondary, fontSize: 12)),
                              SizedBox(height: 2),
                              Text(
                                '${double.tryParse(package['price']?.toString() ?? '0')?.toStringAsFixed(0) ?? '--'} ${lang.getText('sar')}',
                                style: TextStyle(color: primaryColor, fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 10, offset: Offset(0, 4))],
                            ),
                            child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
                          ),
                        ],
                      ),
                    ],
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