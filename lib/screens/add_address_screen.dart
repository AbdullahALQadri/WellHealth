// lib/screens/add_address_screen.dart - النسخة النهائية 100% مثالية
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/address_provider.dart';
import '../providers/auth_provider.dart';

class AddAddressScreen extends StatefulWidget {
  @override
  _AddAddressScreenState createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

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

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressLineController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = false;
  String? _selectedAddressType = 'home';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: Duration(milliseconds: 900));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    _slideAnimation = Tween<Offset>(begin: Offset(0, 0.15), end: Offset.zero).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressLineController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final addressData = {
      'name': _getAddressNameByType(),
      'address_line_1': _addressLineController.text.trim(),
      'city': _cityController.text.trim(),
      'phone_number': _phoneController.text.trim(),
    };

    final token = Provider.of<AuthProvider>(context, listen: false).token;
    if (token == null) {
      _showSnackBar('خطأ: يجب عليك تسجيل الدخول اولا.', Icons.error_outline_rounded, errorColor);
      setState(() => _isLoading = false);
      return;
    }

    try {
      final success = await Provider.of<AddressProvider>(context, listen: false).addAddress(token, addressData);
      if (!mounted) return;
      if (success) {
        await _showSuccessDialog();
        Navigator.of(context).pop();
      } else {
        _showSnackBar('فشل حفظ العنوان، حاول مرة أخرى', Icons.error_outline_rounded, errorColor);
      }
    } catch (e) {
      _showSnackBar('حدث خطأ: ${e.toString()}', Icons.error_outline_rounded, errorColor);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, IconData icon, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 20)),
        SizedBox(width: 12),
        Expanded(child: Text(message, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
      ]),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.all(20),
    ));
  }

  Future<void> _showSuccessDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Container(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.center, children: [
              Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [primaryColor.withOpacity(0.2), accentColor.withOpacity(0.2)]))),
              Container(width: 80, height: 80, decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryColor, primaryDark]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 20, offset: Offset(0, 8))]), child: Icon(Icons.check_rounded, color: Colors.white, size: 40)),
            ]),
            SizedBox(height: 24),
            Text('تم بنجاح!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textPrimary)),
            SizedBox(height: 12),
            Text('تمت إضافة العنوان الجديد\nبنجاح إلى قائمتك', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: textSecondary, height: 1.5)),
            SizedBox(height: 28),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: [primaryColor, primaryDark]), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 12, offset: Offset(0, 6))]),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, padding: EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text('رائع!', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  String _getAddressNameByType() {
    switch (_selectedAddressType) {
      case 'home': return 'المنزل';
      case 'work': return 'مكان العمل';
      case 'other': return _nameController.text.trim().isEmpty ? 'عنوان آخر' : _nameController.text.trim();
      default: return 'المنزل';
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned(top: -80, right: -80, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [primaryColor.withOpacity(0.08), Colors.transparent])))),
          Positioned(bottom: -100, left: -100, child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [accentColor.withOpacity(0.06), Colors.transparent])))),

          SafeArea(
            child: Column(
              children: [
                // الـ AppBar الثابت - تم إصلاحه تمامًا
                Container(
                  height: 140,
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryColor, primaryDark])),
                  child: Stack(
                    children: [
                      // دائرة ديكور
                      Positioned(top: -60, right: -60, child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.1)))),

                      // زر الرجوع
                      SafeArea(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: Row(
                            children: [
                              Container(
                                margin: EdgeInsets.all(4),
                                decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: Offset(0, 4))]),
                                child: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: textPrimary, size: 20), onPressed: () => Navigator.of(context).pop()),
                              ),
                              SizedBox(width: 16),
                              // العنوان في أعلى الشاشة (بجانب الزر)
                              Text('إضافة عنوان', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),

                      // النصوص الكبيرة تحت
                      Positioned(
                        bottom: 20,
                        left: 24,
                        right: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 8),
                            Text('أضف عنوان توصيل جديد', style: TextStyle(color: Colors.white.withOpacity(0.95), fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // الـ Form مع Scroll و Keyboard Padding
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20, 24, 20, keyboardHeight + 40),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: _buildFormCard(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // باقي الدوال (Form, TextFields, Save Button, etc.) نفسها تمامًا
  Widget _buildFormCard() {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: Offset(0, 8))]),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('معلومات العنوان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary)),
          SizedBox(height: 8),
          Text('املأ البيانات التالية بدقة لتسهيل عملية التوصيل', style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4)),
          SizedBox(height: 28),
          _buildAddressTypeSection(),
          SizedBox(height: 24),
          if (_selectedAddressType == 'other') ...[
            _buildModernTextField(controller: _nameController, label: 'اسم العنوان المخصص', icon: Icons.edit_rounded, validator: (v) => v!.trim().isEmpty ? 'الرجاء إدخال اسم العنوان' : null),
            SizedBox(height: 20),
          ],
          _buildModernTextField(controller: _addressLineController, label: 'تفاصيل العنوان', hint: 'الشارع، رقم المبنى، الحي', icon: Icons.location_on_rounded, keyboardType: TextInputType.streetAddress, validator: (v) => v!.trim().isEmpty ? 'الرجاء إدخال تفاصيل العنوان' : null),
          SizedBox(height: 20),
          _buildModernTextField(controller: _cityController, label: 'المدينة', icon: Icons.location_city_rounded, validator: (v) => v!.trim().isEmpty ? 'الرجاء إدخال المدينة' : null),
          SizedBox(height: 20),
          _buildModernTextField(controller: _phoneController, label: 'رقم الهاتف', icon: Icons.phone_android_rounded, keyboardType: TextInputType.phone,),
          SizedBox(height: 32),
          _buildSaveButton(),
        ]),
      ),
    );
  }

  Widget _buildAddressTypeSection() {
    final types = [
      {'type': 'home', 'icon': Icons.home_rounded, 'label': 'المنزل', 'color': accentColor},
      {'type': 'work', 'icon': Icons.work_rounded, 'label': 'العمل', 'color': Color(0xFFFFB020)},
      {'type': 'other', 'icon': Icons.location_on_rounded, 'label': 'آخر', 'color': primaryColor},
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('نوع العنوان', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textPrimary)),
      SizedBox(height: 12),
      Row(children: types.map((t) {
        final selected = _selectedAddressType == t['type'];
        final color = t['color'] as Color;
        return Expanded(child: Container(margin: EdgeInsets.symmetric(horizontal: 4), child: Material(color: Colors.transparent, child: InkWell(
          onTap: () => setState(() => _selectedAddressType = t['type'] as String),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? color.withOpacity(0.12) : backgroundColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? color : Colors.grey.shade200, width: selected ? 2 : 1.5),
              boxShadow: selected ? [BoxShadow(color: color.withOpacity(0.15), blurRadius: 12, offset: Offset(0, 4))] : [],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(selected ? 0.2 : 0.1), shape: BoxShape.circle), child: Icon(t['icon'] as IconData, color: color, size: 20)),
              SizedBox(height: 6),
              Text(t['label'] as String, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: selected ? color : textSecondary)),
            ]),
          ),
        ))));
      }).toList()),
    ]);
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    FormFieldValidator<String>? validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
      SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: Offset(0, 2))]),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: textSecondary.withOpacity(0.5), fontSize: 14),
            prefixIcon: Container(margin: EdgeInsets.all(12), padding: EdgeInsets.all(8), decoration: BoxDecoration(color: primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: primaryColor, size: 20)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: primaryColor, width: 2)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: errorColor, width: 1.5)),
            filled: true,
            fillColor: surfaceColor,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            errorStyle: TextStyle(fontSize: 12),
          ),
          validator: validator,
        ),
      ),
    ]);
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(colors: _isLoading ? [Colors.grey.shade300, Colors.grey.shade400] : [primaryColor, primaryDark]),
        boxShadow: _isLoading ? [] : [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 16, offset: Offset(0, 8))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isLoading ? null : _saveAddress,
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: _isLoading
                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation(Colors.white)))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.add_location_alt_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 10),
                  ]),
          ),
        ),
      ),
    );
  }
}