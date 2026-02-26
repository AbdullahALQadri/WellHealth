import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import 'login_screen.dart';
import 'dart:math' as math;

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> 
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final PageController _pageController = PageController();
  
  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  
  // States
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;
  int _currentStep = 0;
  
  // Validation
  Map<String, String> _fieldErrors = {};
  
  // Animation
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<Color?> _colorAnimation;
  
  // Colors
  final Color primaryColor = const Color(0xFF67BD5A);
  final Color secondaryColor = const Color(0xFF2C3E50);
  final Color accentColor = const Color(0xFFFF6B6B);
  final Color textFieldColor = const Color(0xFF1A1A1A); // ✅ لون داكن للحقول
  final Color hintTextColor = const Color(0xFFA0A0A0); // ✅ لون رمادي للنص المساعد

  @override
  void initState() {
    super.initState();
    
    // ✅ إخفاء System UI لجعل التطبيق يأخذ الشاشة كاملة
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
    
    _animController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut)
    );

    _slideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack)
    );

    _colorAnimation = ColorTween(
      begin: primaryColor.withOpacity(0.3),
      end: primaryColor,
    ).animate(_animController);

    // ✅ تأخير بدء الأنيميشن حتى يتم بناء الواجهة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animController.forward();
    });
  }

  @override
  void dispose() {
    // ✅ إعادة System UI إلى وضعه الطبيعي
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.dark,
    ));
    
    _animController.dispose();
    _pageController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearFieldErrors() {
    _fieldErrors.clear();
  }

  void _nextStep() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    _clearFieldErrors();
    
    if (_currentStep == 0) {
      bool hasError = false;
      
      // التحقق من الاسم
      if (_nameController.text.isEmpty) {
        _fieldErrors['name'] = '${lang.getText('required')} ${lang.getText('full_name')}';
        hasError = true;
      }
      
      // التحقق من البريد الإلكتروني
      if (_emailController.text.isEmpty) {
        _fieldErrors['email'] = '${lang.getText('required')} ${lang.getText('email')}';
        hasError = true;
      } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(_emailController.text)) {
        _fieldErrors['email'] = '${lang.getText('email')} ${lang.getText('error')}';
        hasError = true;
      }
      
      // التحقق من رقم الهاتف
      String cleanPhone = _phoneController.text.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
      if (_phoneController.text.isEmpty) {
        _fieldErrors['phone'] = '${lang.getText('required')} ${lang.getText('phone_number')}';
        hasError = true;
      } else if (!RegExp(r'^(?:\+966|00966|966|0)?5\d{8}$').hasMatch(cleanPhone)) {
        _fieldErrors['phone'] = lang.getText('phone_length_error');
        hasError = true;
      }

      if (hasError) {
        setState(() {});
        HapticFeedback.heavyImpact();
        return;
      }

    } else if (_currentStep == 1) {
      bool hasError = false;
      
      // التحقق من كلمة المرور
      if (_passwordController.text.isEmpty) {
        _fieldErrors['password'] = '${lang.getText('required')} ${lang.getText('password')}';
        hasError = true;
      } else if (_passwordController.text.length < 8) {
        _fieldErrors['password'] = lang.getText('password_min_length');
        hasError = true;
      } else if (!_validatePassword(_passwordController.text)) {
        _fieldErrors['password'] = lang.getText('passwords_not_match');
        hasError = true;
      }
      
      // التحقق من تأكيد كلمة المرور
      if (_confirmPasswordController.text.isEmpty) {
        _fieldErrors['confirmPassword'] = '${lang.getText('required')} ${lang.getText('confirm_new_password')}';
        hasError = true;
      } else if (_passwordController.text != _confirmPasswordController.text) {
        _fieldErrors['confirmPassword'] = lang.getText('passwords_not_match');
        hasError = true;
      }
      
      if (hasError) {
        setState(() {});
        HapticFeedback.heavyImpact();
        return;
      }
    }
    
    if (_currentStep < 2) {
      _animController.reset();
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
      _animController.forward();
      HapticFeedback.lightImpact();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _clearFieldErrors();
      _animController.reset();
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
      _animController.forward();
      HapticFeedback.lightImpact();
    }
  }

  bool _validatePassword(String password) {
    String pattern = r'^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9]).{8,}$';
    RegExp regExp = RegExp(pattern);
    return regExp.hasMatch(password);
  }

  void _showError(String message) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red[600],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline, color: Colors.red, size: 20),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check, color: primaryColor, size: 20),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(16),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _submitRegister() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    if (!_agreeToTerms) {
      _showError(lang.getText('required'));
      return;
    }
    
    setState(() => _isLoading = true);
    
    String cleanPhone = _phoneController.text.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    String finalPhone = cleanPhone;

    if (cleanPhone.startsWith('+966')) {
        finalPhone = '0' + cleanPhone.substring(4);
    } else if (cleanPhone.startsWith('00966')) {
        finalPhone = '0' + cleanPhone.substring(5);
    } else if (cleanPhone.startsWith('966')) {
        finalPhone = '0' + cleanPhone.substring(3);
    } else if (cleanPhone.startsWith('5')) {
        finalPhone = '0' + cleanPhone;
    }
    
    final result = await Provider.of<AuthProvider>(context, listen: false).register(
      _nameController.text,
      _emailController.text,
      finalPhone,
      _passwordController.text,
      _confirmPasswordController.text,
    );
    
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success']) {
      _showSuccess(lang.getText('success'));
      await Future.delayed(Duration(seconds: 2));
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => LoginScreen()),
      );
    } else {
      String errorMessage = lang.getText('error');
      if (result['errors'] != null) {
        errorMessage = result['errors'].entries.map((e) => "${e.value.join(', ')}").join('\n');
      }
      _showError(errorMessage);
    }
  }

  Widget _buildLanguageButton(LanguageProvider lang, bool isAr) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        lang.changeLanguage(isAr ? Locale('en') : Locale('ar'));
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              primaryColor.withOpacity(0.8),
              primaryColor.withOpacity(0.6)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_rounded,
              color: Colors.white,
              size: 18,
            ),
            SizedBox(width: 6),
            Text(
              isAr ? 'English' : 'العربية',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 3,
                    offset: Offset(1, 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final isAr = lang.appLocale.languageCode == 'ar';
    
    return Scaffold(
      extendBodyBehindAppBar: false,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/im1.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.1),
              BlendMode.darken,
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ✅ شريط الأدوات العلوي المخصص
              Container(
                color: Colors.transparent,
                padding: EdgeInsets.only(
                  top: 8,
                  left: 16,
                  right: 16,
                  bottom: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // زر العودة
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor.withOpacity(0.8), primaryColor],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.3),
                            blurRadius: 15,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    
                    // زر اللغة
                    _buildLanguageButton(lang, isAr),
                  ],
                ),
              ),
              
              // ✅ الهيدر الرئيسي
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.getText('create_account'),
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 10,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '${lang.getText('step')} ${_currentStep + 1} ${lang.getText('from')} 3',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.3)),
                      ),
                      child: Icon(Icons.person_add_alt_1, color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),
              
              // ✅ شريط التقدم
              _buildProgressBar(lang),
              
              // ✅ المحتوى الرئيسي مع Scroll
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: NeverScrollableScrollPhysics(),
                  children: [
                    _buildPersonalInfoStep(lang),
                    _buildPasswordStep(lang),
                    _buildConfirmationStep(lang),
                  ],
                ),
              ),
              
              // ✅ أزرار التنقل مع خلفية خضراء
              _buildNavigationButtons(lang),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(LanguageProvider lang) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Row(
            children: List.generate(3, (index) {
              bool isActive = index <= _currentStep;
              bool isCompleted = index < _currentStep;
              
              return Expanded(
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 500),
                  margin: EdgeInsets.symmetric(horizontal: 4),
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: isActive 
                      ? LinearGradient(
                          colors: isCompleted 
                            ? [primaryColor, primaryColor.withOpacity(0.8)]
                            : [primaryColor, Colors.white],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : null,
                    color: isActive ? null : Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: isActive ? [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ] : null,
                  ),
                  child: isCompleted
                      ? Icon(Icons.check, size: 12, color: Colors.white)
                      : null,
                ),
              );
            }),
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              lang.getText('personal_info'),
              lang.getText('password'),
              lang.getText('confirm')
            ].asMap()
                .entries
                .map((entry) => Text(
                      entry.value,
                      style: TextStyle(
                        color: _currentStep >= entry.key 
                            ? Colors.white 
                            : Colors.white.withOpacity(0.6),
                        fontSize: 12,
                        fontWeight: _currentStep >= entry.key 
                            ? FontWeight.bold 
                            : FontWeight.normal,
                      ),
                    ))
                .toList(),
          ),
        ],
      )
    );
  }

  Widget _buildPersonalInfoStep(LanguageProvider lang) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStepTitle(lang.getText('personal_info'), '👤', Icons.person_outline, lang),
                    SizedBox(height: 40),
                    _buildAnimatedTextField(
                      controller: _nameController,
                      label: lang.getText('full_name'),
                      hint: lang.getText('name_required'),
                      icon: Icons.person_outline,
                      index: 0,
                      errorText: _fieldErrors['name'],
                    ),
                    SizedBox(height: 25),
                    _buildAnimatedTextField(
                      controller: _emailController,
                      label: lang.getText('email'),
                      hint: 'example@email.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      index: 1,
                      errorText: _fieldErrors['email'],
                    ),
                    SizedBox(height: 25),
                    _buildAnimatedTextField(
                      controller: _phoneController,
                      label: lang.getText('phone_number'),
                      hint: '05xxxxxxxx',
                      icon: Icons.phone_iphone_outlined,
                      keyboardType: TextInputType.phone,
                      index: 2,
                      errorText: _fieldErrors['phone'],
                    ),
                    SizedBox(height: 30),
                    _buildStepHint(
                      lang.getText('fill_info'),
                      Icons.info_outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPasswordStep(LanguageProvider lang) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStepTitle(lang.getText('password_info'), '🔒', Icons.lock_outline, lang),
                    SizedBox(height: 40),
                    _buildAnimatedPasswordField(
                      controller: _passwordController,
                      label: lang.getText('new_password'),
                      hint: lang.getText('enter_new_password'),
                      obscure: _obscurePassword,
                      onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                      index: 0,
                      errorText: _fieldErrors['password'],
                    ),
                    SizedBox(height: 25),
                    _buildAnimatedPasswordField(
                      controller: _confirmPasswordController,
                      label: lang.getText('confirm_new_password'),
                      hint: lang.getText('confirm_password'),
                      obscure: _obscureConfirmPassword,
                      onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      index: 1,
                      errorText: _fieldErrors['confirmPassword'],
                    ),
                    SizedBox(height: 30),
                    _buildPasswordStrengthIndicator(lang),
                    SizedBox(height: 25),
                    _buildPasswordHints(lang),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConfirmationStep(LanguageProvider lang) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStepTitle(lang.getText('confirm'), '✓', Icons.verified_user_outlined, lang),
                    SizedBox(height: 40),
                    Text(
                      lang.getText('password_info_desc'),
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 30),
                    _buildAnimatedInfoCard(lang.getText('full_name'), _nameController.text, Icons.person, 0),
                    SizedBox(height: 15),
                    _buildAnimatedInfoCard(lang.getText('email'), _emailController.text, Icons.email, 1),
                    SizedBox(height: 15),
                    _buildAnimatedInfoCard(lang.getText('phone_number'), _phoneController.text, Icons.phone, 2),
                    SizedBox(height: 40),
                    _buildAnimatedTermsCheckbox(lang),
                    SizedBox(height: 20),
                    _buildSecurityTips(lang),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepTitle(String title, String emoji, IconData icon, LanguageProvider lang) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primaryColor.withOpacity(0.9), primaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.4),
                blurRadius: 15,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(
                emoji,
                style: TextStyle(fontSize: 24),
              ),
              SizedBox(width: 8),
              Icon(icon, color: Colors.white, size: 24),
            ],
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 4),
              Container(
                height: 4,
                width: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, primaryColor],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required int index,
    TextInputType? keyboardType,
    String? errorText,
  }) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOutBack,
      transform: Matrix4.translationValues(0, _animController.value * 20 * (2 - index), 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white, // ✅ نص أبيض
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                hintStyle: TextStyle(
                  color: hintTextColor, // ✅ رمادي للنص المساعد
                  fontWeight: FontWeight.w500,
                ),
                labelStyle: TextStyle(
                  color: Colors.white.withOpacity(0.95), // ✅ أبيض للعنوان
                  fontWeight: FontWeight.bold,
                ),
                prefixIcon: Container(
                  margin: EdgeInsets.all(12),
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryColor.withOpacity(0.8), primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: errorText != null ? Colors.red.withOpacity(0.6) : Colors.white.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: errorText != null ? Colors.red : Colors.white,
                    width: 2.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Colors.red.withOpacity(0.8),
                    width: 1.5,
                  ),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Colors.red,
                    width: 2.5,
                  ),
                ),
                filled: true,
                fillColor: textFieldColor.withOpacity(0.7), // ✅ خلفية داكنة
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              ),
              onChanged: (value) {
                if (errorText != null) {
                  _fieldErrors.remove(label.toLowerCase().contains('name') ? 'name' : 
                                     label.toLowerCase().contains('email') ? 'email' : 
                                     'phone');
                  setState(() {});
                }
              },
            ),
          ),
          if (errorText != null && errorText.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(left: 16, top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    errorText,
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAnimatedPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    required int index,
    String? errorText,
  }) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOutBack,
      transform: Matrix4.translationValues(0, _animController.value * 20 * (2 - index), 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: TextFormField(
              controller: controller,
              obscureText: obscure,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white, // ✅ نص أبيض
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                hintStyle: TextStyle(
                  color: hintTextColor, // ✅ رمادي للنص المساعد
                  fontWeight: FontWeight.w500,
                ),
                labelStyle: TextStyle(
                  color: Colors.white.withOpacity(0.95), // ✅ أبيض للعنوان
                  fontWeight: FontWeight.bold,
                ),
                prefixIcon: Container(
                  margin: EdgeInsets.all(12),
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryColor.withOpacity(0.8), primaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(Icons.lock_outline, color: Colors.white, size: 22),
                ),
                suffixIcon: Container(
                  margin: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                    onPressed: onToggle,
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: errorText != null ? Colors.red.withOpacity(0.6) : Colors.white.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: errorText != null ? Colors.red : Colors.white,
                    width: 2.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Colors.red.withOpacity(0.8),
                    width: 1.5,
                  ),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: Colors.red,
                    width: 2.5,
                  ),
                ),
                filled: true,
                fillColor: textFieldColor.withOpacity(0.7), // ✅ خلفية داكنة
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              ),
              onChanged: (value) {
                if (errorText != null) {
                  _fieldErrors.remove(label.toLowerCase().contains('new') ? 'password' : 'confirmPassword');
                  setState(() {});
                }
              },
            ),
          ),
          if (errorText != null && errorText.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(left: 16, top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    errorText,
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator(LanguageProvider lang) {
    int strength = _calculatePasswordStrength(_passwordController.text);
    String strengthText = '';
    Color strengthColor = Colors.grey;
    
    switch (strength) {
      case 0:
        strengthText = lang.getText('weak');
        strengthColor = Colors.red;
        break;
      case 1:
        strengthText = lang.getText('medium');
        strengthColor = Colors.orange;
        break;
      case 2:
        strengthText = lang.getText('good');
        strengthColor = Colors.yellow;
        break;
      case 3:
        strengthText = lang.getText('strong');
        strengthColor = Colors.green;
        break;
      case 4:
        strengthText = lang.getText('very_strong');
        strengthColor = primaryColor;
        break;
    }
    
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang.getText('password_strength'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                strengthText,
                style: TextStyle(
                  color: strengthColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: List.generate(4, (index) {
                return Expanded(
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: index < strength ? strengthColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(height: 8),
          Text(
            lang.getText('password_strength_tip'),
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  int _calculatePasswordStrength(String password) {
    int score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[a-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    return score - 1;
  }

  Widget _buildPasswordHints(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryColor.withOpacity(0.25), primaryColor.withOpacity(0.15)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryColor.withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.security_outlined, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text(
                lang.getText('security_tips'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildPasswordHintItem(lang.getText('password_min_length'), _passwordController.text.length >= 8),
          _buildPasswordHintItem(lang.getText('uppercase_lowercase'), 
              RegExp(r'[A-Z]').hasMatch(_passwordController.text) && 
              RegExp(r'[a-z]').hasMatch(_passwordController.text)),
          _buildPasswordHintItem(lang.getText('numbers'), RegExp(r'[0-9]').hasMatch(_passwordController.text)),
          _buildPasswordHintItem(lang.getText('special_chars'), 
              RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(_passwordController.text)),
        ],
      ),
    );
  }

  Widget _buildPasswordHintItem(String text, bool isMet) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          AnimatedContainer(
            duration: Duration(milliseconds: 300),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isMet ? primaryColor : Colors.white.withOpacity(0.25),
              shape: BoxShape.circle,
              border: Border.all(
                color: isMet ? primaryColor : Colors.white.withOpacity(0.6),
                width: 2,
              ),
            ),
            child: isMet
                ? Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: isMet ? Colors.white : Colors.white.withOpacity(0.8),
              fontSize: 14,
              fontWeight: isMet ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedInfoCard(String label, String value, IconData icon, int index) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + (index * 100)),
      curve: Curves.easeOutBack,
      transform: Matrix4.translationValues(0, _animController.value * 15 * (2 - index), 0),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryColor.withOpacity(0.8), primaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.check_circle_outline, color: Colors.white, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedTermsCheckbox(LanguageProvider lang) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      transform: Matrix4.translationValues(0, _animController.value * 20, 0),
      child: GestureDetector(
        onTap: () {
          setState(() => _agreeToTerms = !_agreeToTerms);
          HapticFeedback.lightImpact();
        },
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _agreeToTerms ? primaryColor : Colors.white.withOpacity(0.4),
              width: 2.5,
            ),
            boxShadow: _agreeToTerms ? [
              BoxShadow(
                color: primaryColor.withOpacity(0.4),
                blurRadius: 15,
                offset: Offset(0, 5),
              ),
            ] : null,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: 300),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: _agreeToTerms 
                      ? LinearGradient(
                          colors: [primaryColor, Colors.white],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: _agreeToTerms ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _agreeToTerms ? primaryColor : Colors.white.withOpacity(0.6),
                    width: 2.5,
                  ),
                ),
                child: _agreeToTerms
                    ? Icon(Icons.check, size: 20, color: Colors.white)
                    : null,
              ),
              SizedBox(width: 16),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 15, color: Colors.white, fontWeight: FontWeight.w500),
                    children: [
                      TextSpan(text: '${lang.getText('agree_to')} '),
                      TextSpan(
                        text: lang.getText('terms_conditions'),
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(text: ' ${lang.getText('and')} '),
                      TextSpan(
                        text: lang.getText('privacy_policy'),
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(text: ' ${lang.getText('app_terms')}'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityTips(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accentColor.withOpacity(0.25), accentColor.withOpacity(0.15)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.4), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, color: Colors.white, size: 26),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              lang.getText('protect_account'),
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHint(String text, IconData icon) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primaryColor.withOpacity(0.15),
            primaryColor.withOpacity(0.08)
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          top: BorderSide(
            color: primaryColor.withOpacity(0.3),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                child: ElevatedButton(
                  onPressed: _previousStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Colors.white.withOpacity(0.6),
                        width: 2.0,
                      ),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back_ios_new, size: 18),
                      SizedBox(width: 8),
                      Text(
                        lang.getText('back'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_currentStep > 0) SizedBox(width: 12),
          Expanded(
            flex: _currentStep > 0 ? 1 : 1,
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isLoading 
                      ? [Colors.grey[600]!, Colors.grey[500]!]
                      : [primaryColor, primaryColor.withOpacity(0.8)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: _isLoading ? null : [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.4),
                    blurRadius: 15,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : (_currentStep == 2 ? _submitRegister : _nextStep),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentStep == 2 ? lang.getText('create_account') : lang.getText('next'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (_currentStep < 2) ...[
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_ios, size: 18),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}