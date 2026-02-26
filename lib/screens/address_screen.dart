import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/address_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../models/address_model.dart';
import 'add_address_map_screen.dart';

class AddressScreen extends StatefulWidget {
  @override
  _AddressScreenState createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> with SingleTickerProviderStateMixin {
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

  bool _isInit = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: Duration(milliseconds: 900));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Interval(0.0, 0.6, curve: Curves.easeOut)),
    );

    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.15), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Interval(0.2, 1.0, curve: Curves.easeOutCubic)),
    );

    _animationController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      _isInit = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchAddresses();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchAddresses() async {
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    if (token == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      await Provider.of<AddressProvider>(context, listen: false).fetchAddresses(token);
    } catch (e) {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      _showSnackBar(lang.getText('fetch_addresses_failed'), Icons.error_outline_rounded, errorColor);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAddress(int id) async {
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    if (token == null) return;
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final success = await Provider.of<AddressProvider>(context, listen: false).deleteAddress(token, id);
    _showSnackBar(
      success ? lang.getText('address_deleted') : lang.getText('delete_address_failed'),
      success ? Icons.check_circle_rounded : Icons.error_outline_rounded,
      success ? Color(0xFF10B981) : errorColor,
    );
  }

  void _showSnackBar(String message, IconData icon, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 20)),
        SizedBox(width: 12),
        Expanded(child: Text(message, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
      ]),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.all(20),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          Positioned(top: -100, left: -100, child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [primaryColor.withOpacity(0.08), Colors.transparent])))),
          Positioned(bottom: -80, right: -80, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [accentColor.withOpacity(0.06), Colors.transparent])))),

          SafeArea(
            child: CustomScrollView(
              physics: BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(lang),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  sliver: SliverToBoxAdapter(
                    child: Consumer<AddressProvider>(
                      builder: (ctx, addressProvider, child) {
                        final addresses = addressProvider.addresses;
                        return FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: _isLoading
                                ? _buildLoadingState(lang)
                                : addresses.isEmpty
                                    ? _buildEmptyState(lang)
                                    : _buildAddressesList(addresses, lang),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildModernFAB(lang),
    );
  }

  Widget _buildAppBar(LanguageProvider lang) {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: backgroundColor,
      automaticallyImplyLeading: false,
      title: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 4, right: 8),
          child: Row(
            children: [
              Container(
                margin: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, 
                    color: Colors.white, 
                    size: 18),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              SizedBox(width: 12),
              Text(
                lang.getText('addresses'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      titleSpacing: 0,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor, primaryDark],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -40,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
              ),
              Positioned(
                right: 24,
                left: 24,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 50),
                    Text(
                      lang.getText('manage_addresses'),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernFAB(LanguageProvider lang) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20), 
        gradient: LinearGradient(colors: [primaryColor, primaryDark]), 
        boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.4), blurRadius: 20, offset: Offset(0, 10))]
      ),
      child: Material(
        color: Colors.transparent, 
        child: InkWell(
          borderRadius: BorderRadius.circular(20), 
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => AddAddressMapScreen())
          ), 
          child: Icon(Icons.add_location_alt_rounded, color: Colors.white, size: 28)
        )
      ),
    );
  }

  Widget _buildLoadingState(LanguageProvider lang) {
    return Column(children: [
      SizedBox(height: 80),
      Stack(alignment: Alignment.center, children: [
        Container(width: 120, height: 120, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [primaryColor.withOpacity(0.2), accentColor.withOpacity(0.2)]))),
        Container(width: 90, height: 90, decoration: BoxDecoration(color: surfaceColor, shape: BoxShape.circle, boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.15), blurRadius: 20, offset: Offset(0, 8))]), child: Icon(Icons.location_on_rounded, color: primaryColor, size: 45)),
      ]),
      SizedBox(height: 24),
      Text(lang.getText('loading_addresses'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary)),
      SizedBox(height: 8),
      Text(lang.getText('please_wait'), style: TextStyle(fontSize: 14, color: textSecondary)),
    ]);
  }

  Widget _buildEmptyState(LanguageProvider lang) {
    return Column(children: [
      SizedBox(height: 60),
      Container(width: 160, height: 160, decoration: BoxDecoration(color: primaryColor.withOpacity(0.08), shape: BoxShape.circle), child: Center(child: Container(width: 120, height: 120, decoration: BoxDecoration(color: surfaceColor, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 20, offset: Offset(0, 8))]), child: Icon(Icons.location_off_rounded, color: primaryColor.withOpacity(0.5), size: 60)))),
      SizedBox(height: 32),
      Text(lang.getText('no_addresses'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textPrimary)),
      SizedBox(height: 12),
      Padding(padding: EdgeInsets.symmetric(horizontal: 40), child: Text(lang.getText('add_address_message'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: textSecondary, height: 1.6))),
      SizedBox(height: 40),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: [primaryColor, primaryDark]), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 16, offset: Offset(0, 8))]),
        child: ElevatedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddAddressMapScreen())),
          icon: Icon(Icons.add_rounded, size: 22),
          label: Text(lang.getText('add_new_address'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, padding: EdgeInsets.symmetric(horizontal: 32, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        ),
      ),
    ]);
  }

  Widget _buildAddressesList(List<Address> addresses, LanguageProvider lang) {
    final homeCount = addresses.where((a) => _getAddressType(a.name) == 'home').length;
    final workCount = addresses.where((a) => _getAddressType(a.name) == 'work').length;

    return Column(children: [
      _buildStatsCard(addresses.length, homeCount, workCount, lang),
      SizedBox(height: 24),
      ...addresses.asMap().entries.map((e) => _buildAddressCard(e.value, e.key, lang)).toList(),
    ]);
  }

  Widget _buildStatsCard(int total, int home, int work, LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: Offset(0, 8))]),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        Flexible(child: _buildStatItem(Icons.location_on_rounded, '$total', lang.getText('all'), primaryColor)),
        Container(width: 1, height: 40, color: Colors.grey.shade200),
        Flexible(child: _buildStatItem(Icons.home_rounded, '$home', lang.getText('home'), accentColor)),
        Container(width: 1, height: 40, color: Colors.grey.shade200),
        Flexible(child: _buildStatItem(Icons.work_rounded, '$work', lang.getText('work'), Color(0xFFFFB020))),
      ]),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(padding: EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 22)),
      SizedBox(height: 8),
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary)),
      SizedBox(height: 2),
      Text(label, style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
    ]);
  }

  Widget _buildAddressCard(Address address, int index, LanguageProvider lang) {
    final type = _getAddressType(address.name);
    final color = _getAddressColor(type);
    final icon = _getAddressIcon(type);

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Dismissible(
        key: ValueKey(address.id),
        direction: DismissDirection.endToStart,
        background: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [errorColor.withOpacity(0.8), errorColor]), borderRadius: BorderRadius.circular(20)), alignment: Alignment.centerRight, padding: EdgeInsets.only(right: 28), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.delete_rounded, color: Colors.white, size: 32), SizedBox(height: 4), Text(lang.getText('delete'), style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))])),
        confirmDismiss: (_) => _showDeleteDialog(lang),
        onDismissed: (_) => _deleteAddress(address.id),
        child: Container(
          decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.2), width: 1.5), boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 15, offset: Offset(0, 6))]),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {},
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Row(children: [
                  Container(width: 60, height: 60, decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withOpacity(0.2), color.withOpacity(0.1)]), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: color, size: 28)),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(address.name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textPrimary)),
                      SizedBox(height: 6),
                      Text(address.addressLine1, style: TextStyle(fontSize: 14, color: textSecondary, height: 1.4), maxLines: 1, overflow: TextOverflow.ellipsis),
                      SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.location_city_rounded, size: 14, color: textSecondary),
                        SizedBox(width: 4),
                        Text(address.city, style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w500)),
                        SizedBox(width: 12),
                        Icon(Icons.phone_rounded, size: 14, color: textSecondary),
                        SizedBox(width: 4),
                        Text(address.phoneNumber, style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w500)),
                      ]),
                    ]),
                  ),
                  Container(padding: EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_forward_ios_rounded, color: color, size: 16)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _showDeleteDialog(LanguageProvider lang) {
    return showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 70, height: 70, decoration: BoxDecoration(color: errorColor.withOpacity(0.12), shape: BoxShape.circle), child: Icon(Icons.warning_rounded, color: errorColor, size: 36)),
            SizedBox(height: 20),
            Text(lang.getText('confirm_delete'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textPrimary)),
            SizedBox(height: 12),
            Text(lang.getText('delete_address_confirmation'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: textSecondary, height: 1.5)),
            SizedBox(height: 28),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.of(context).pop(false), style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), side: BorderSide(color: Colors.grey.shade300, width: 1.5)), child: Text(lang.getText('cancel'), style: TextStyle(color: textSecondary, fontSize: 15, fontWeight: FontWeight.w600)))),
              SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: () => Navigator.of(context).pop(true), style: ElevatedButton.styleFrom(backgroundColor: errorColor, padding: EdgeInsets.symmetric(vertical: 16), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: Text(lang.getText('delete'), style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)))),
            ]),
          ]),
        ),
      ),
    );
  }

  String _getAddressType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('منزل') || lower.contains('بيت') || lower.contains('home')) return 'home';
    if (lower.contains('عمل') || lower.contains('مكتب') || lower.contains('work') || lower.contains('office')) return 'work';
    return 'other';
  }

  IconData _getAddressIcon(String type) => type == 'home' ? Icons.home_rounded : type == 'work' ? Icons.work_rounded : Icons.location_on_rounded;
  Color _getAddressColor(String type) => type == 'home' ? accentColor : type == 'work' ? Color(0xFFFFB020) : primaryColor;
}