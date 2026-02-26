import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../utils/constants.dart';
import '../../providers/language_provider.dart';

// الألوان (نفس نسق التطبيق)
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class FAQScreen extends StatefulWidget {
  @override
  _FAQScreenState createState() => _FAQScreenState();
}

class _FAQScreenState extends State<FAQScreen> {
  List<dynamic> _faqs = [];
  bool _isLoading = true;
  String? _error;
  LanguageProvider? _lang; // <-- تخزين LanguageProvider كمتغير

  // ✅ تأكد أن هذا الرابط يطابق IP جهازك والسيرفر
  final String _baseUrl = AppConstants.apiUrl; 

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchFaqs();
    });
  }

  Future<void> _fetchFaqs() async {
    if (_lang == null) return; // <-- تحقق من أن _lang غير null
    
    final url = Uri.parse('$_baseUrl/faqs');
    try {
      final response = await http.get(url, headers: {'Accept': 'application/json'});
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
           if (mounted) {
             setState(() {
               _faqs = data['data']; // Laravel يرسل البيانات داخل مصفوفة data
               _isLoading = false;
             });
           }
        } else {
             if (mounted) setState(() { 
               _error = _lang!.getText('fetch_data_error');
               _isLoading = false; 
             });
        }
      } else {
         if (mounted) setState(() { 
           _error = '${_lang!.getText('server_error')}: ${response.statusCode}'; 
           _isLoading = false; 
         });
      }
    } catch (e) {
      print("Error fetching FAQs: $e");
      if (mounted) setState(() { 
        _error = _lang!.getText('connection_error'); 
        _isLoading = false; 
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _lang = Provider.of<LanguageProvider>(context); // <-- تعيين _lang هنا
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _lang!.getText('frequently_questions'), 
          style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
      ),
      backgroundColor: backgroundColor,
      body: _isLoading 
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _error != null 
             ? Center(
                 child: Column(
                   mainAxisAlignment: MainAxisAlignment.center,
                   children: [
                     Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
                     SizedBox(height: 10),
                     Text(_error!, style: TextStyle(color: Colors.grey[700])),
                     SizedBox(height: 20),
                     ElevatedButton(
                       onPressed: _fetchFaqs,
                       child: Text(_lang!.getText('retry')),
                       style: ElevatedButton.styleFrom(
                         backgroundColor: primaryColor, 
                         foregroundColor: Colors.white
                       ),
                     )
                   ],
                 ),
               )
             : _faqs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.help_outline_rounded, size: 80, color: Colors.grey[300]),
                        SizedBox(height: 10),
                        Text(
                          _lang!.getText('no_faqs'), 
                          style: TextStyle(color: Colors.grey[600])
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: _faqs.length,
                    itemBuilder: (ctx, i) {
                      final faq = _faqs[i];
                      return Card(
                        margin: EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                        child: Theme(
                          // لإزالة الخط الفاصل الافتراضي عند الفتح
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            leading: Icon(Icons.question_answer_rounded, color: primaryColor),
                            iconColor: primaryColor,
                            title: Text(
                              faq['question'] ?? _lang!.getText('frequently_questions'), 
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                color: secondaryColor, 
                                fontSize: 15
                              )
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(8)
                                  ),
                                  child: Text(
                                    faq['answer'] ?? _lang!.getText('no_answer'), 
                                    style: TextStyle(
                                      color: Colors.grey[800], 
                                      height: 1.5, 
                                      fontSize: 14
                                    )
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
    );
  }
}