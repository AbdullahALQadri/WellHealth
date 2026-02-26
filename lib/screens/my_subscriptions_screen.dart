import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart'; 
import 'subscription/edit_subscription_meals_screen.dart';
import 'subscription/subscription_choice_screen.dart';

// الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF475569);

class MySubscriptionsScreen extends StatefulWidget {
  static const routeName = '/my-subscriptions';

  @override
  _MySubscriptionsScreenState createState() => _MySubscriptionsScreenState();
}

class _MySubscriptionsScreenState extends State<MySubscriptionsScreen> {
  bool _isLoading = true;
  List<dynamic> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _fetchSubscriptions());
  }

  Future<void> _fetchSubscriptions() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) {
        setState(() => _isLoading = false);
        return;
    }

    final result = await authProvider.getMySubscriptions();
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _subscriptions = result['subscriptions'];
        }
      });
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return '';
    try {
      final DateTime date = DateTime.parse(dateString);
      return DateFormat('yyyy/MM/dd', 'en').format(date);
    } catch (e) {
      return dateString;
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر الاتصال')));
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    String cleanPhone = phoneNumber.replaceAll(RegExp(r'[+\s\-()]'), '');
    final url = Uri.parse('https://wa.me/$cleanPhone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر فتح واتساب')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        // ✅ العنوان مترجم
        title: Text(lang.getText('my_subs'), style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded),
            onPressed: _fetchSubscriptions,
          )
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : RefreshIndicator(
              onRefresh: _fetchSubscriptions,
              color: primaryColor,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  // ✅✅ 1. رسالة التنبيه الجديدة (ملاحظة السفر/الإيقاف) ✅✅
                  Container(
                    margin: EdgeInsets.only(bottom: 20),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, color: Colors.orange, size: 24),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.appLocale.languageCode == 'ar' ? 'تنبيه هام' : 'Important Note',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange[900]),
                              ),
                              SizedBox(height: 4),
                              Text(
                                lang.appLocale.languageCode == 'ar' 
                                    ? 'عزيزي العميل، في حال رغبتك بتوقيف الاشتراك أو السفر، يرجى التواصل معنا عبر خدمة العملاء قبل 24 ساعة.'
                                    : 'Dear customer, if you wish to pause your subscription or travel, please contact customer service 24 hours in advance.',
                                style: TextStyle(color: Colors.orange[800], fontSize: 13, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. القائمة أو الحالة الفارغة
                  if (_subscriptions.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 50.0),
                        child: Column(
                          children: [
                            Container(
                              padding: EdgeInsets.all(30),
                              decoration: BoxDecoration(color: primaryColor.withOpacity(0.1), shape: BoxShape.circle),
                              child: Icon(Icons.playlist_remove_rounded, size: 80, color: primaryColor.withOpacity(0.6)),
                            ),
                            SizedBox(height: 20),
                            Text(
                              lang.appLocale.languageCode == 'ar' ? 'لا يوجد اشتراكات نشطة' : 'No Active Subscriptions',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                            ),
                            SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SubscriptionChoiceScreen())),
                              child: Text(lang.getText('start_now')), // أو start_subscription
                              style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white),
                            )
                          ],
                        ),
                      ),
                    )
                  else
                    ..._subscriptions.map((sub) => _buildSubscriptionCard(sub, lang)).toList(),
                ],
              ),
            ),
    );
  }

  // ✅ تصميم الكرت المحسن مع الأزرار والترجمة
  Widget _buildSubscriptionCard(dynamic sub, LanguageProvider lang) {
    bool isAr = lang.appLocale.languageCode == 'ar';
    Color statusColor = Colors.grey;
    String statusText = sub['status'] ?? 'unknown';
    
    // ترجمة الحالة
    if (statusText == 'active') { statusColor = primaryColor; statusText = isAr ? 'نشط' : 'Active'; }
    else if (statusText == 'expired') { statusColor = Colors.red; statusText = isAr ? 'منتهي' : 'Expired'; }
    else if (statusText == 'pending_payment') { statusColor = Colors.orange; statusText = isAr ? 'بانتظار الدفع' : 'Pending Payment'; }

    // حساب نسبة التقدم
    double progress = (double.tryParse(sub['progress_percentage']?.toString() ?? '0') ?? 0) / 100;

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#${sub['id']}', style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(20)),
                  child: Text(statusText, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          
          // Body
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.card_membership_rounded, color: secondaryColor, size: 28),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sub['package_name'] ?? sub['plan_name'] ?? 'Plan',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary),
                          ),
                          SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 14, color: textSecondary),
                              SizedBox(width: 4),
                              Text(
                                '${_formatDate(sub['start_date'])} -> ${_formatDate(sub['end_date'])}',
                                style: TextStyle(fontSize: 12, color: textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: 16),
                
                // Progress Bar
                if (sub['status'] == 'active') ...[
                   Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                        Text(isAr ? 'التقدم' : 'Progress', style: TextStyle(fontSize: 12, color: textSecondary)),
                        Text('${(progress * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryColor)),
                     ],
                   ),
                   SizedBox(height: 6),
                   ClipRRect(
                     borderRadius: BorderRadius.circular(3),
                     child: LinearProgressIndicator(
                       value: progress,
                       backgroundColor: backgroundColor,
                       color: primaryColor,
                       minHeight: 6,
                     ),
                   ),
                   SizedBox(height: 16),
                   Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text('${sub['remaining_days'] ?? 0} ${isAr ? "يوم متبقي" : "Days Left"}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange)),
                         Text('${sub['remaining_meals'] ?? 0} ${isAr ? "وجبة متبقية" : "Meals Left"}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primaryColor)),
                      ],
                   )
                ]
              ],
            ),
          ),
          
          Divider(height: 1),

          // ✅✅ أزرار التحكم (التعديل + المندوب) ✅✅
          if (sub['status'] == 'active')
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // زر تعديل الوجبات
                if (sub['can_modify'] == true)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditSubscriptionMealsScreen(subscriptionId: sub['id']),
                          ),
                        );
                    },
                    icon: Icon(Icons.edit, size: 18),
                    label: Text(isAr ? 'تعديل الوجبات' : 'Edit Meals', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryColor,
                      side: BorderSide(color: primaryColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (sub['can_modify'] == true) SizedBox(width: 10),
                
                // زر المندوب
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showDriverContactDialog(sub, isAr),
                    icon: Icon(Icons.delivery_dining, size: 18),
                    label: Text(isAr ? 'المندوب' : 'Driver', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  void _showDriverContactDialog(Map<String, dynamic> subscription, bool isAr) {
    final driverName = subscription['driver_name'] ?? (isAr ? 'غير محدد' : 'Unknown');
    final driverPhone = subscription['driver_phone'] ?? '';
    final zoneName = subscription['zone_name'] ?? (isAr ? 'منطقتك' : 'Your Zone');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.contact_phone_rounded, color: primaryColor),
            SizedBox(width: 10),
            Text(isAr ? 'التواصل مع المندوب' : 'Contact Driver'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr ? 'المندوب المسؤول في ($zoneName):' : 'Driver in ($zoneName):',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: primaryColor.withOpacity(0.1), child: Icon(Icons.person, color: primaryColor)),
              title: Text(driverName, style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(driverPhone),
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                 if(driverPhone.isNotEmpty)
                 IconButton(
                   onPressed: () => _makePhoneCall(driverPhone),
                   icon: Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle), child: Icon(Icons.phone, color: Colors.white, size: 20)),
                 ),
                 if(driverPhone.isNotEmpty)
                 IconButton(
                   onPressed: () => _openWhatsApp(driverPhone),
                   icon: Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: Color(0xFF25D366), shape: BoxShape.circle), child: Icon(Icons.chat, color: Colors.white, size: 20)),
                 ),
              ],
            )
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إغلاق' : 'Close', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}