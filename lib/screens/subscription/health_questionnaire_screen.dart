import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/auth_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/language_provider.dart';
import 'plan_selection_screen.dart';
import '../../utils/constants.dart';

class HealthQuestionnaireScreen extends StatefulWidget {
  @override
  _HealthQuestionnaireScreenState createState() =>
      _HealthQuestionnaireScreenState();
}

class _HealthQuestionnaireScreenState extends State<HealthQuestionnaireScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  static const Color primaryColor = Color(0xFF67BD5A);
  static const Color primaryDark = Color(0xFF4CAF50);
  static const Color primaryLight = Color(0xFFE8F5E8);
  static const Color secondaryColor = Color(0xFF1E293B);
  static const Color accentColor = Color(0xFFFF6B6B);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color surfaceColor = Colors.white;
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textLight = Color(0xFF94A3B8);

  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _diseasesController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  String _adminPhone = '';
  String _adminWhatsapp = '';

  final String _baseUrl = AppConstants.apiUrl;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _fetchContactSettings();
  }

  Future<void> _fetchContactSettings() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/app-settings'), headers: {'Accept': 'application/json'});
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _adminPhone = data['data']['nutritionist_phone']?.toString() ?? '';
              _adminWhatsapp = data['data']['nutritionist_whatsapp']?.toString() ?? '';
            });
          }
        }
      }
    } catch (e) {
      print("Error fetching contact settings: $e");
    }
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    Future.delayed(Duration(milliseconds: 200), () {
      if (mounted) _animationController.forward();
    });
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _diseasesController.dispose();
    _notesController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        final lang = Provider.of<LanguageProvider>(context, listen: false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.getText('unable_open_link'))));
      }
    }
  }

  void _showContactOptions(LanguageProvider lang) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 20),
              Text(
                lang.getText('contact_nutritionist'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              SizedBox(height: 10),
              Text(
                lang.getText('choose_contact_method'),
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 20),
              
              if (_adminPhone.isNotEmpty)
              _buildContactOption(
                icon: Icons.phone_rounded,
                title: lang.getText('phone_call'),
                subtitle: _adminPhone,
                color: primaryColor,
                onTap: () {
                  Navigator.pop(context);
                  _launchURL('tel:$_adminPhone');
                },
                lang: lang,
              ),
              
              SizedBox(height: 12),
              
              if (_adminWhatsapp.isNotEmpty)
              _buildContactOption(
                icon: Icons.chat_rounded,
                title: lang.getText('whatsapp'),
                subtitle: lang.getText('open_direct_chat'),
                color: Color(0xFF25D366),
                onTap: () {
                  Navigator.pop(context);
                  _openWhatsApp();
                },
                lang: lang,
              ),

              if (_adminPhone.isEmpty && _adminWhatsapp.isEmpty)
                Text(lang.getText('loading_contact_data'), style: TextStyle(color: Colors.grey)),

              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    required LanguageProvider lang,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: textSecondary),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: textLight),
      ),
    );
  }

  void _openWhatsApp() {
    String cleanPhone = _adminWhatsapp.replaceAll(RegExp(r'[^\d]'), '');
    String url = 'https://wa.me/$cleanPhone';
    _launchURL(url);
  }

  Future<void> _submitForm(LanguageProvider lang) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final healthProvider = Provider.of<HealthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null) {
      setState(() {
        _isLoading = false;
        _error = lang.getText('login_required_error');
      });
      return;
    }

    List<String> allergyList = [];
    if (healthProvider.avoidsNuts) allergyList.add(lang.getText('nuts'));
    if (healthProvider.avoidsGluten) allergyList.add(lang.getText('gluten'));
    if (healthProvider.avoidsLactose) allergyList.add(lang.getText('lactose'));
    
    String allergyString = allergyList.isNotEmpty ? allergyList.join('، ') : lang.getText('none');

    final Map<String, dynamic> data = {
      'age': _ageController.text,
      'weight': _weightController.text,
      'height': _heightController.text,
      'diseases': _diseasesController.text.isEmpty ? lang.getText('none') : _diseasesController.text,
      'notes': _notesController.text,
      'allergies': allergyString,
    };
    
    healthProvider.setHealthData(
      age: _ageController.text,
      weight: _weightController.text,
      height: _heightController.text,
      diseases: _diseasesController.text,
      allergiesText: allergyString,
      notes: _notesController.text,
    );

    try {
      final url = Uri.parse('$_baseUrl/user/health-info');
      
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode(data),
      );

      if (!mounted) return;

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PlanSelectionScreen(),
          ),
        );
      } else {
        setState(() {
          _error = responseData['message'] ?? lang.getText('unknown_error');
          _isLoading = false;
        });
      }
    } catch (e) {
      print('خطأ في الاتصال: $e');
      if (mounted) {
        setState(() {
          _error = lang.getText('server_connection_error');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final healthProvider = Provider.of<HealthProvider>(context);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [primaryColor, primaryDark],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Text(
                                lang.getText('health_questionnaire'),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                            FadeTransition(
                              opacity: _fadeAnimation,
                              child: Text(
                                lang.getText('plan_health_journey'),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              _buildInfoCard(
                                icon: Icons.person_rounded,
                                title: lang.getText('personal_info'),
                                children: [
                                  SizedBox(height: 16),
                                  Text(
                                    lang.getText('age_weight_height'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildCircularInput(
                                          controller: _ageController,
                                          label: lang.getText('age'),
                                          unit: lang.getText('years'),
                                          icon: Icons.cake_rounded,
                                          maxLength: 3,
                                          lang: lang,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: _buildCircularInput(
                                          controller: _weightController,
                                          label: lang.getText('weight'),
                                          unit: lang.getText('kg'),
                                          icon: Icons.monitor_weight_rounded,
                                          maxLength: 3,
                                          lang: lang,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: _buildCircularInput(
                                          controller: _heightController,
                                          label: lang.getText('height'),
                                          unit: lang.getText('cm'),
                                          icon: Icons.height_rounded,
                                          maxLength: 3,
                                          lang: lang,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 8),
                                ],
                              ),
                              SizedBox(height: 20),

                              _buildInfoCard(
                                icon: Icons.health_and_safety_rounded,
                                title: lang.getText('health_condition'),
                                children: [
                                  SizedBox(height: 12),
                                  _buildTextArea(
                                    controller: _diseasesController,
                                    label: lang.getText('existing_diseases'),
                                    hint: lang.getText('diseases_hint'),
                                    icon: Icons.coronavirus_rounded,
                                    lang: lang,
                                  ),
                                ],
                              ),
                              SizedBox(height: 20),

                              _buildInfoCard(
                                icon: Icons.no_food_rounded,
                                title: lang.getText('food_allergies'),
                                children: [
                                  SizedBox(height: 12),
                                  Text(
                                    lang.getText('select_allergies'),
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 14,
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  _buildAllergySwitch(
                                    title: lang.getText('nuts_allergy'),
                                    value: healthProvider.avoidsNuts,
                                    onChanged: (val) => healthProvider.setNutsAllergy(val),
                                    icon: Icons.egg_alt_rounded,
                                  ),
                                  _buildAllergySwitch(
                                    title: lang.getText('gluten_allergy'),
                                    value: healthProvider.avoidsGluten,
                                    onChanged: (val) => healthProvider.setGlutenAllergy(val),
                                    icon: Icons.bakery_dining_rounded,
                                  ),
                                  _buildAllergySwitch(
                                    title: lang.getText('lactose_allergy'),
                                    value: healthProvider.avoidsLactose,
                                    onChanged: (val) => healthProvider.setLactoseAllergy(val),
                                    icon: Icons.local_drink_rounded,
                                  ),
                                ],
                              ),
                              SizedBox(height: 20),

                              _buildInfoCard(
                                icon: Icons.support_agent_rounded,
                                title: lang.getText('immediate_help'),
                                children: [
                                  SizedBox(height: 12),
                                  Text(
                                    lang.getText('need_help_package'),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    lang.getText('contact_nutritionist_desc'),
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 50,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _showContactOptions(lang),
                                      icon: Icon(Icons.chat_rounded, size: 20),
                                      label: Text(
                                        lang.getText('contact_us'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Color(0xFF25D366),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 20),

                              _buildInfoCard(
                                icon: Icons.note_alt_rounded,
                                title: lang.getText('additional_notes'),
                                children: [
                                  SizedBox(height: 12),
                                  _buildTextArea(
                                    controller: _notesController,
                                    label: lang.getText('notes'),
                                    hint: lang.getText('notes_hint'),
                                    icon: Icons.edit_note_rounded,
                                    maxLines: 4,
                                    lang: lang,
                                  ),
                                ],
                              ),
                              SizedBox(height: 20),

                              if (_error != null)
                                Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: accentColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: accentColor.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.error_outline_rounded, color: accentColor),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: TextStyle(color: accentColor, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (_error != null) SizedBox(height: 20),

                              _buildSubmitButton(lang),
                              SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: primaryColor, size: 20),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularInput({
    required TextEditingController controller,
    required String label,
    required String unit,
    required IconData icon,
    int maxLength = 5,
    required LanguageProvider lang,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: primaryColor, size: 24),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textSecondary,
            ),
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: IntrinsicWidth(
                  child: TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(maxLength),
                    ],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '0',
                      hintStyle: TextStyle(color: textLight),
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return '';
                      }
                      double? val = double.tryParse(value);
                      if (val == null || val <= 0) {
                        return '';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 12,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 3,
    required LanguageProvider lang,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: textSecondary,
            fontSize: 14,
          ),
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(icon, color: primaryColor, size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    maxLines: maxLines,
                    style: TextStyle(
                      fontSize: 14,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: TextStyle(color: textLight),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAllergySwitch({
    required String title,
    required bool value,
    required Function(bool) onChanged,
    required IconData icon,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(LanguageProvider lang) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: primaryColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _isLoading ? null : () => _submitForm(lang),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  _isLoading ? lang.getText('processing') : lang.getText('continue_to_subscription'),
                  style: TextStyle(
                    color: Colors.white,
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