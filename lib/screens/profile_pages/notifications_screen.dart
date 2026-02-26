import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
// تعريف الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class NotificationsScreen extends StatefulWidget {
  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> _notifications = [];
  bool _isLoading = true;
  
  // ✅ تأكد أن هذا الرابط صحيح (عنوان السيرفر)
  final String _baseUrl = AppConstants.apiUrl; 

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    final token = Provider.of<AuthProvider>(context, listen: false).token;
    final url = Uri.parse('$_baseUrl/notifications');

    try {
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json'
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _notifications = data['data']; // Laravel يرسل الإشعارات داخل 'data'
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
        print('Error: ${response.statusCode}');
      }
    } catch (e) {
      print("Error fetching notifications: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الإشعارات', 
          style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: IconThemeData(color: primaryColor),
      ),
      backgroundColor: backgroundColor,
      body: _isLoading 
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _notifications.isEmpty 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey[300]),
                      SizedBox(height: 10),
                      Text('لا توجد إشعارات حالياً', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  itemBuilder: (ctx, i) {
                    final notif = _notifications[i];
                    // Laravel Database Notification يخزن البيانات المخصصة داخل حقل 'data'
                    // إذا كنت ترسل إشعارات بسيطة قد تكون الحقول مباشرة، عدل حسب رد الـ API
                    final data = notif['data'] ?? {}; 
                    final String title = data['title'] ?? 'إشعار جديد';
                    final String body = data['body'] ?? data['message'] ?? '...';
                    
                    // تنسيق التاريخ البسيط
                    final String date = notif['created_at'] != null 
                        ? notif['created_at'].toString().substring(0, 10) 
                        : '';

                    return Card(
                      margin: EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.notifications, color: primaryColor),
                        ),
                        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(body, style: TextStyle(color: Colors.grey[600])),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(date, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
