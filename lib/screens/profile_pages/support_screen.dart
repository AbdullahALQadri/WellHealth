import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../utils/constants.dart';
import '../../providers/language_provider.dart';

class SupportScreen extends StatefulWidget {
  @override
  _SupportScreenState createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  bool _isLoading = true;
  
  // المتغيرات لحفظ البيانات القادمة من السيرفر
  Map<String, String> _contactInfo = {
    'phone': '',
    'whatsapp': '',
    'email': '',
  };

  // ✅ تأكد أن هذا الرابط صحيح ويشير إلى السيرفر الخاص بك
  final String _apiUrl = '${AppConstants.apiUrl}/app-settings';

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  // دالة جلب البيانات من الباك إند
  Future<void> _fetchSettings() async {
    try {
      final response = await http.get(
        Uri.parse(_apiUrl), 
        headers: {'Accept': 'application/json'}
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _contactInfo = {
                'phone': data['data']['support_phone']?.toString() ?? '',
                'whatsapp': data['data']['support_whatsapp']?.toString() ?? '',
                'email': data['data']['support_email']?.toString() ?? '',
              };
              _isLoading = false;
            });
          }
        }
      } else {
        // في حال فشل الجلب، نوقف التحميل
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching settings: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // دالة فتح الروابط (اتصال، واتساب، إيميل)
  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // محاولة بديلة إذا فشلت الطريقة الأولى
        await launchUrl(uri);
      }
    } catch (e) {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${lang.getText('unable_open_link')}: $e'), 
          backgroundColor: Colors.red
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          lang.getText('customer_service'), 
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF37474F))
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: Color(0xFF67BD5A)),
      ),
      backgroundColor: Color(0xFFF8F9FA), // لون خلفية هادئ
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFF67BD5A)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  SizedBox(height: 20),
                  // أيقونة تعبيرية
                  Icon(
                    Icons.support_agent_rounded, 
                    size: 100, 
                    color: Color(0xFF67BD5A).withOpacity(0.8)
                  ),
                  SizedBox(height: 30),
                  
                  Text(
                    lang.getText('we_are_here'), 
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF37474F))
                  ),
                  SizedBox(height: 10),
                  
                  Text(
                    lang.getText('contact_channels'), 
                    textAlign: TextAlign.center, 
                    style: TextStyle(color: Colors.grey[600], fontSize: 15, height: 1.5)
                  ),
                  SizedBox(height: 40),
                  
                  // ✅ عرض الأزرار فقط إذا كانت البيانات متوفرة
                  if (_contactInfo['phone'] != null && _contactInfo['phone']!.isNotEmpty)
                    _buildSupportButton(
                      icon: Icons.phone_rounded,
                      title: lang.getText('phone_call'),
                      subtitle: _contactInfo['phone']!,
                      color: Colors.blue,
                      onTap: () => _launchURL('tel:${_contactInfo['phone']}'),
                    ),
                  SizedBox(height: 16),
                  
                  if (_contactInfo['whatsapp'] != null && _contactInfo['whatsapp']!.isNotEmpty)
                    _buildSupportButton(
                      icon: Icons.message_rounded, // أيقونة واتساب أو رسالة
                      title: lang.getText('whatsapp'),
                      subtitle: _contactInfo['whatsapp']!,
                      color: Colors.green,
                      onTap: () {
                         // تنظيف الرقم من أي رموز زائدة للواتساب
                         String phone = _contactInfo['whatsapp']!.replaceAll(RegExp(r'[^\d]'), '');
                         _launchURL('https://wa.me/$phone');
                      },
                    ),
                  SizedBox(height: 16),
                  
                  if (_contactInfo['email'] != null && _contactInfo['email']!.isNotEmpty)
                    _buildSupportButton(
                      icon: Icons.email_rounded,
                      title: lang.getText('email'),
                      subtitle: _contactInfo['email']!,
                      color: Colors.redAccent,
                      onTap: () => _launchURL('mailto:${_contactInfo['email']}'),
                    ),
                    
                  if (_contactInfo['phone']!.isEmpty && _contactInfo['whatsapp']!.isEmpty && _contactInfo['email']!.isEmpty)
                     Text(
                       lang.getText('no_contact_info'), 
                       style: TextStyle(color: Colors.grey)
                     ),
                ],
              ),
            ),
    );
  }

  Widget _buildSupportButton({
    required IconData icon, 
    required String title, 
    required String subtitle, 
    required Color color, 
    required VoidCallback onTap
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1), 
                  shape: BoxShape.circle
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title, 
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF37474F))
                    ),
                    SizedBox(height: 4),
                    Text(
                      subtitle, 
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      textDirection: TextDirection.ltr, // لضمان ظهور الأرقام بشكل صحيح
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 18, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}