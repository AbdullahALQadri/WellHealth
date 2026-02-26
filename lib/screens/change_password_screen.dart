import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';

class ChangePasswordScreen extends StatefulWidget {
  @override
  _ChangePasswordScreenState createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> with SingleTickerProviderStateMixin {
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

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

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
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _savePassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await Provider.of<AuthProvider>(context, listen: false).changePassword(
        _currentPasswordController.text,
        _newPasswordController.text,
        _confirmPasswordController.text,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final lang = Provider.of<LanguageProvider>(context, listen: false);
        await _showSuccessDialog(lang);
        Navigator.of(context).pop();
      } else {
        final lang = Provider.of<LanguageProvider>(context, listen: false);
        String errorMessage = result['message'] ?? lang.getText('unknown_error');
        if (result['errors'] != null && result['errors'] is Map && result['errors'].isNotEmpty) {
          final firstErrorList = result['errors'].values.first;
          if (firstErrorList is List && firstErrorList.isNotEmpty) {
            errorMessage = firstErrorList[0];
          }
        }
        _showSnackBar(errorMessage, Icons.error_outline_rounded, errorColor, lang);
      }
    } catch (error) {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      if (mounted) _showSnackBar('${lang.getText('error_occurred')}: ${error.toString()}', Icons.error_outline_rounded, errorColor, lang);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, IconData icon, Color color, LanguageProvider lang) {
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

  Future<void> _showSuccessDialog(LanguageProvider lang) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Container(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.center, children: [
              Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [primaryColor.withOpacity(0.2), accentColor.withOpacity(0.2)]))),
              Container(width: 80, height: 80, decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryColor, primaryDark]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 20, offset: Offset(0, 8))]), child: Icon(Icons.verified_user_rounded, color: Colors.white, size: 40)),
            ]),
            SizedBox(height: 24),
            Text(lang.getText('change_success'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textPrimary)),
            SizedBox(height: 12),
            Text(lang.getText('change_password_message'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: textSecondary, height: 1.5)),
            SizedBox(height: 28),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: [primaryColor, primaryDark]), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 12, offset: Offset(0, 6))]),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, padding: EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text(lang.getText('great'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        leading: Container(
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: Offset(0, 4))]),
          child: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: textPrimary, size: 20), onPressed: () => Navigator.of(context).pop()),
        ),
        title: Text(lang.getText('change_password'), style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        centerTitle: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryColor, primaryDark])),
        ),
      ),
      body: Stack(
        children: [
          Positioned(top: -80, left: -80, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [primaryColor.withOpacity(0.08), Colors.transparent])))),
          Positioned(bottom: -100, right: -100, child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [accentColor.withOpacity(0.06), Colors.transparent])))),

          SafeArea(
            child: SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 20, 20, keyboardHeight + 40),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(children: [
                    _buildSecurityInfoCard(lang),
                    SizedBox(height: 24),
                    _buildFormCard(lang),
                    SizedBox(height: 40),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityInfoCard(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [primaryColor.withOpacity(0.1), accentColor.withOpacity(0.1)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.2), width: 1.5),
        boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.08), blurRadius: 15, offset: Offset(0, 6))],
      ),
      child: Row(children: [
        Container(padding: EdgeInsets.all(14), decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryColor.withOpacity(0.2), accentColor.withOpacity(0.2)]), shape: BoxShape.circle), child: Icon(Icons.shield_rounded, color: primaryColor, size: 28)),
        SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(lang.getText('security_tips'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textPrimary)),
          SizedBox(height: 6),
          Text(lang.getText('password_strength_tip'), style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4)),
        ])),
      ]),
    );
  }

  Widget _buildFormCard(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(color: surfaceColor, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: Offset(0, 8))]),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(lang.getText('password_info'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary)),
          SizedBox(height: 8),
          Text(lang.getText('password_info_desc'), style: TextStyle(fontSize: 13, color: textSecondary, height: 1.4)),
          SizedBox(height: 28),
          _buildModernPasswordField(
            controller: _currentPasswordController, 
            label: lang.getText('current_password'), 
            icon: Icons.lock_open_rounded, 
            obscureText: _obscureCurrent, 
            toggleObscure: () => setState(() => _obscureCurrent = !_obscureCurrent), 
            validator: (v) => v!.isEmpty ? lang.getText('enter_current_password') : null
          ),
          SizedBox(height: 20),
          _buildModernPasswordField(
            controller: _newPasswordController, 
            label: lang.getText('new_password'), 
            icon: Icons.lock_rounded, 
            obscureText: _obscureNew, 
            toggleObscure: () => setState(() => _obscureNew = !_obscureNew), 
            validator: (v) => v!.isEmpty ? lang.getText('enter_new_password') : v!.length < 8 ? lang.getText('password_min_length') : null
          ),
          SizedBox(height: 20),
          _buildModernPasswordField(
            controller: _confirmPasswordController, 
            label: lang.getText('confirm_new_password'), 
            icon: Icons.verified_user_rounded, 
            obscureText: _obscureConfirm, 
            toggleObscure: () => setState(() => _obscureConfirm = !_obscureConfirm), 
            validator: (v) => v!.isEmpty ? lang.getText('confirm_password') : v != _newPasswordController.text ? lang.getText('passwords_not_match') : null
          ),
          SizedBox(height: 32),
          _buildSaveButton(lang),
        ]),
      ),
    );
  }

  Widget _buildModernPasswordField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool obscureText,
    required VoidCallback toggleObscure,
    required FormFieldValidator<String> validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
      SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: Offset(0, 2))]),
        child: TextFormField(
          controller: controller,
          obscureText: obscureText,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textPrimary),
          decoration: InputDecoration(
            prefixIcon: Container(margin: EdgeInsets.all(12), padding: EdgeInsets.all(8), decoration: BoxDecoration(color: primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: primaryColor, size: 20)),
            suffixIcon: IconButton(icon: Icon(obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: textSecondary, size: 20), onPressed: toggleObscure),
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

  Widget _buildSaveButton(LanguageProvider lang) {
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
          onTap: _isLoading ? null : _savePassword,
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: _isLoading
                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation(Colors.white)))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.shield_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 10),
                    Text(lang.getText('update_password'), style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  ]),
          ),
        ),
      ),
    );
  }
}