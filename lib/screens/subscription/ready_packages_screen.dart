import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/address_provider.dart';
import '../payment/payment_webview_screen.dart';
import '../../services/auth_service.dart';
import '../../utils/constants.dart';
import '../../providers/language_provider.dart';
import '../../utils/helpers.dart'; // ✅ استيراد الملف المساعد
import '../add_address_map_screen.dart';

const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class ReadyPackagesScreen extends StatefulWidget {
  @override
  _ReadyPackagesScreenState createState() => _ReadyPackagesScreenState();
}

class _ReadyPackagesScreenState extends State<ReadyPackagesScreen> {
  bool _isPaying = false;
  final List<String> _timeSlots = ['10:00 AM - 06:00 PM'];
  String? _selectedTimeSlot;
  final TextEditingController _couponController = TextEditingController();
  double _discountAmount = 0.0;
  String? _appliedCouponCode;

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = _timeSlots[0];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) {
        Provider.of<SubscriptionProvider>(context, listen: false).getPackages(token);
        Provider.of<AddressProvider>(context, listen: false).fetchAddresses(token);
      }
    });
  }
  
  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _selectAddressAndPay(Map<String, dynamic> package) {
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    bool isAr = lang.appLocale.languageCode == 'ar';

    _couponController.clear();
    _discountAmount = 0.0;
    _appliedCouponCode = null;
    
    double packagePrice = double.tryParse(package['price'].toString()) ?? 0.0;
    int durationDays = int.tryParse(package['duration_in_days'].toString()) ?? 24;
    
    if (addressProvider.addresses.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(lang.getText('address_alert_title')),
          content: Text(isAr ? 'الرجاء إضافة عنوان لاستخدامه في الفاتورة.' : 'Please add an address first.'),
          actions: [
            TextButton(child: Text(lang.getText('cancel')), onPressed: () => Navigator.pop(ctx)),
            ElevatedButton(
              child: Text(isAr ? 'إضافة عنوان' : 'Add Address'),
              onPressed: () { 
                Navigator.pop(ctx); 
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddAddressMapScreen())); 
              },
            ),
          ],
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return _SubscriptionCheckoutSheet(
          package: package,
          packagePrice: packagePrice,
          basePrice: packagePrice,
          durationDays: durationDays,
          timeSlots: _timeSlots,
          initialTimeSlot: _selectedTimeSlot,
          
          onConfirmPayment: (totalPrice, deliveryTime, deliveryDays, addressId, deliveryFee, couponCode, discount) {
             Navigator.pop(ctx);
             _processPaymentForPackage(
               package, addressId, deliveryTime, totalPrice, deliveryFee, deliveryDays, couponCode, discount
             );
          },
        );
      },
    );
  }

  Future<void> _processPaymentForPackage(
      Map<String, dynamic> package, 
      int addressId, 
      String deliveryTime, 
      double finalAmount, 
      double deliveryFee, 
      List<String> deliveryDays,
      String? couponCode,
      double discountAmount
  ) async {
    setState(() { _isPaying = true; });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);

      if (finalAmount <= 0) throw 'السعر غير صالح';

      String? paymentUrl = await orderProvider.getPaymentUrl(
        authProvider.token!, 
        finalAmount, 
        authProvider.user?.name ?? 'Client', 
        authProvider.user?.email ?? 'email@test.com', 
        authProvider.user?.phone ?? '0500000000'
      );

      if (paymentUrl != null) {
        final bool? paymentSuccess = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (ctx) => PaymentWebViewScreen(
              paymentUrl: paymentUrl, 
              totalAmount: finalAmount,
            ),
          ),
        );

        if (paymentSuccess == true) {
          await _saveSubscription(package, finalAmount, addressId, deliveryTime, deliveryFee, deliveryDays, couponCode, discountAmount);
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إلغاء عملية الدفع'), backgroundColor: Colors.orange));
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() { _isPaying = false; });
    }
  }

  Future<void> _saveSubscription(
      Map<String, dynamic> package, 
      double amount, 
      int addressId, 
      String deliveryTime, 
      double deliveryFee, 
      List<String> deliveryDays,
      String? couponCode,
      double discountAmount
  ) async {
    try {
      final token = await AuthService.getToken();
      final url = Uri.parse('${AppConstants.apiUrl}/subscriptions');
      final lang = Provider.of<LanguageProvider>(context, listen: false);

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'plan_id': 6, 
          'subscription_package_id': package['id'], 
          'address_id': addressId, 
          'start_date': DateTime.now().toString().split(' ')[0],
          'total_price': amount, 
          'duration_days': package['duration_in_days'], 
          'payment_status': 'paid',
          'delivery_time': deliveryTime,
          'coupon_code': couponCode, 
          'discount_amount': discountAmount,
          'delivery_fee': deliveryFee,
          'delivery_days': deliveryDays 
        }),
      );
      
      final data = json.decode(response.body);

      if (response.statusCode == 201 || data['success'] == true) {
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.getText('success')), backgroundColor: Colors.green));
           Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false);
         }
      } else {
         if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? 'فشل الحفظ'), backgroundColor: Colors.red));
      }
    } catch (e) { print("Save Error: $e"); }
  }

  @override
  Widget build(BuildContext context) {
    final packageProvider = Provider.of<SubscriptionProvider>(context);
    final packages = packageProvider.packages;
    final isLoading = packageProvider.isLoadingPackages;
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.getText('ready_packages'), style: TextStyle(fontWeight: FontWeight.bold)), 
        centerTitle: true
      ),
      body: Stack(
        children: [
          isLoading 
            ? Center(child: CircularProgressIndicator(color: primaryColor)) 
            : packages.isEmpty 
              ? Center(child: Text(lang.getText('no_packages'))) 
              : ListView.builder(
                  padding: EdgeInsets.all(16.0),
                  itemCount: packages.length,
                  itemBuilder: (ctx, index) {
                    final package = packages[index] as Map<String, dynamic>;
                    return _buildPackageCard(context, package, lang);
                  },
                ),
          if (_isPaying) 
            Container(
              color: Colors.black.withOpacity(0.5), 
              child: Center(child: CircularProgressIndicator(color: primaryColor))
            ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(BuildContext context, Map<String, dynamic> package, LanguageProvider lang) {
    // ✅ استخدام Helpers.translate للترجمة الديناميكية
    String name = Helpers.translate(context, package, 'name') ?? lang.getText('package');
    String description = Helpers.translate(context, package, 'description') ?? '';
    
    String price = double.tryParse(package['price'].toString())?.toStringAsFixed(0) ?? '--';
    String duration = package['duration_in_days'].toString();
    String? imageUrl = package['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
        String cleanPath = imageUrl.replaceAll('public/', '');
        if (!cleanPath.startsWith('storage/')) cleanPath = 'storage/$cleanPath';
        imageUrl = '${AppConstants.baseUrl}/$cleanPath';
    }

    return Card(
      elevation: 3, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), 
      margin: EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: _isPaying ? null : () => _selectAddressAndPay(package),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(20)
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, 
            children: [
              Container(
                height: 150, 
                width: double.infinity, 
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)), 
                  color: primaryColor.withOpacity(0.1)
                ), 
                child: (imageUrl != null) 
                  ? ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)), 
                      child: Image.network(
                        imageUrl, 
                        fit: BoxFit.cover, 
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Icon(Icons.broken_image, size: 50, color: Colors.grey)
                        )
                      )
                    ) 
                  : Center(
                      child: Icon(Icons.card_giftcard, size: 50, color: primaryColor)
                    )
              ),
              Padding(
                padding: const EdgeInsets.all(20.0), 
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                      children: [
                        Text(
                          name, 
                          style: TextStyle(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold, 
                            color: secondaryColor
                          )
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5), 
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1), 
                            borderRadius: BorderRadius.circular(10)
                          ), 
                          child: Text(
                            lang.getText('instant_sub'), 
                            style: TextStyle(
                              color: primaryColor, 
                              fontSize: 12, 
                              fontWeight: FontWeight.bold
                            )
                          )
                        )
                      ]
                    ),
                    SizedBox(height: 10), 
                    Text(
                      description, 
                      style: TextStyle(
                        fontSize: 14, 
                        color: Colors.grey[600]
                      ), 
                      maxLines: 2, 
                      overflow: TextOverflow.ellipsis
                    ),
                    SizedBox(height: 16), 
                    Divider(color: Colors.grey[200]), 
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                      children: [
                        Text(
                          '$price ${lang.getText('sar')}', 
                          style: TextStyle(
                            fontSize: 20, 
                            fontWeight: FontWeight.bold, 
                            color: primaryDark
                          )
                        ), 
                        Text(
                          '$duration ${lang.getText('day')}', 
                          style: TextStyle(
                            fontSize: 16, 
                            fontWeight: FontWeight.bold, 
                            color: secondaryColor
                          )
                        )
                      ]
                    ),
                  ]
                )
              ),
            ]
          ),
        ),
      ),
    );
  }
}

// ✅✅ الـ BottomSheet (النسخة النهائية مع أيام الأسبوع) ✅✅
class _SubscriptionCheckoutSheet extends StatefulWidget {
  final Map<String, dynamic> package;
  final double packagePrice;
  final double basePrice;
  final int durationDays;
  final List<String> timeSlots;
  final String? initialTimeSlot;
  final Function(double, String, List<String>, int, double, String?, double) onConfirmPayment;

  const _SubscriptionCheckoutSheet({
    required this.package,
    required this.packagePrice,
    required this.basePrice,
    required this.durationDays,
    required this.timeSlots,
    this.initialTimeSlot,
    required this.onConfirmPayment,
  });

  @override
  __SubscriptionCheckoutSheetState createState() => __SubscriptionCheckoutSheetState();
}

class __SubscriptionCheckoutSheetState extends State<_SubscriptionCheckoutSheet> {
  bool _isPickup = false;
  bool _isCalculatingDelivery = false;
  bool _isApplyingCoupon = false;
  
  String? _selectedTimeSlot;
  int? _selectedAddressId;
  double _deliveryFee = 0.0;
  
  final TextEditingController _couponController = TextEditingController();
  double _discountAmount = 0.0;
  String? _appliedCouponCode;
  String _couponMessage = '';
  Color _couponMessageColor = Colors.black;

  // ✅✅ متغيرات أيام الأسبوع الثابتة ✅✅
  // 6=السبت، 7=الأحد، 1=الاثنين...
  Set<int> _selectedWeekDays = {6, 7, 1, 2, 3, 4}; 

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = widget.initialTimeSlot;
  }

  // ✅✅ الخوارزمية السحرية لتحويل الأيام إلى تواريخ ✅✅
  List<String> _generateDatesFromWeekDays() {
    List<String> dates = [];
    DateTime current = DateTime.now().add(Duration(days: 1)); // نبدأ من غد
    int count = 0;
    // نضع حد أقصى للبحث (مثلاً 100 يوم) لتجنب اللانهاية
    int safetyCounter = 0;
    
    while (count < widget.durationDays && safetyCounter < 100) {
       // استبعاد الجمعة دائماً
       if (current.weekday != DateTime.friday) {
           // هل هذا اليوم (سبت/أحد..) مختار؟
           if (_selectedWeekDays.contains(current.weekday)) {
               dates.add(DateFormat('yyyy-MM-dd').format(current));
               count++;
           }
       }
       current = current.add(Duration(days: 1));
       safetyCounter++;
    }
    return dates;
  }

  Future<void> _calculateDeliveryFee(int addressId) async {
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final address = addressProvider.addresses.firstWhere((a) => a.id == addressId);
    if (address.latitude == null || address.longitude == null) return;

    setState(() => _isCalculatingDelivery = true);

    try {
      final url = Uri.parse('${AppConstants.apiUrl}/calculate-delivery');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'user_lat': double.parse(address.latitude!),
          'user_lng': double.parse(address.longitude!),
          'type': 'subscription'
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          _deliveryFee = double.tryParse(data['delivery_price'].toString()) ?? 0.0;
        });
      }
    } catch (e) { print(e); } 
    finally { setState(() => _isCalculatingDelivery = false); }
  }

  Future<void> _applyCoupon(double total) async {
    if (_couponController.text.isEmpty) return;
    setState(() { _isApplyingCoupon = true; _couponMessage = ''; });
    try {
      final url = Uri.parse('${AppConstants.apiUrl}/coupons/validate');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({'code': _couponController.text, 'total_amount': total}),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        double discount = double.parse(data['data']['discount_amount'].toString());
        String code = data['data']['code'];
        setState(() { 
          _localDiscountAmount = discount; 
          _appliedCouponCode = code; 
          _couponMessage = Provider.of<LanguageProvider>(context, listen: false).appLocale.languageCode == 'ar' 
            ? 'تم الخصم بنجاح! 🎉' 
            : 'Discount applied successfully! 🎉'; 
          _couponMessageColor = Colors.green; 
        });
      } else {
        setState(() { 
          _localDiscountAmount = 0.0; 
          _appliedCouponCode = null; 
          _couponMessage = data['message'] ?? (Provider.of<LanguageProvider>(context, listen: false).appLocale.languageCode == 'ar' 
            ? 'الكوبون غير صالح ❌' 
            : 'Coupon is invalid ❌'); 
          _couponMessageColor = Colors.red; 
        });
      }
    } catch (e) { 
      setState(() { 
        _couponMessage = Provider.of<LanguageProvider>(context, listen: false).appLocale.languageCode == 'ar' 
          ? 'خطأ اتصال' 
          : 'Connection error'; 
        _couponMessageColor = Colors.red; 
      }); 
    } 
    finally { setState(() => _isApplyingCoupon = false); }
  }

  double get _localDiscountAmount => _discountAmount;
  
  double? get finalTotal => null;
  set _localDiscountAmount(double val) => _discountAmount = val;

  // ويدجت زر اليوم
  Widget _buildDayCheckbox(String label, int weekDay, bool isAr) {
     final isSelected = _selectedWeekDays.contains(weekDay);
     return FilterChip(
       label: Text(label),
       selected: isSelected,
       onSelected: (bool selected) {
         setState(() {
           if (selected) {
             _selectedWeekDays.add(weekDay);
           } else {
             _selectedWeekDays.remove(weekDay);
           }
         });
       },
       selectedColor: primaryColor.withOpacity(0.2),
       checkmarkColor: primaryColor,
       labelStyle: TextStyle(
           color: isSelected ? primaryColor : Colors.black87, 
           fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
           fontSize: 12
       ),
       backgroundColor: Colors.grey[100],
       shape: RoundedRectangleBorder(
         borderRadius: BorderRadius.circular(8), 
         side: BorderSide(color: isSelected ? primaryColor : Colors.transparent)
       ),
     );
  }

  @override
  Widget build(BuildContext context) {
    final addressProvider = Provider.of<AddressProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    bool isAr = lang.appLocale.languageCode == 'ar';

    double deliveryPrice = _deliveryFee;
    double currentDeliveryFee = _isPickup ? 0.0 : deliveryPrice;
    double totalBeforeDiscount = widget.basePrice + currentDeliveryFee;
    double finalPrice = (totalBeforeDiscount - _discountAmount) < 0 ? 0 : (totalBeforeDiscount - _discountAmount);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: EdgeInsets.all(20),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'تأكيد الاشتراك' : 'Confirm Subscription', 
                style: TextStyle(
                  fontSize: 20, 
                  fontWeight: FontWeight.bold, 
                  color: secondaryColor
                )
              ),
              SizedBox(height: 20),

              // زر التبديل
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey[100], 
                  borderRadius: BorderRadius.circular(12)
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() { _isPickup = false; }), 
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300), 
                          padding: EdgeInsets.symmetric(vertical: 10), 
                          decoration: BoxDecoration(
                            color: !_isPickup ? primaryColor : Colors.transparent, 
                            borderRadius: BorderRadius.circular(10)
                          ), 
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center, 
                            children: [
                              Icon(
                                Icons.delivery_dining, 
                                size: 18, 
                                color: !_isPickup ? Colors.white : Colors.grey
                              ), 
                              SizedBox(width: 6), 
                              Text(
                                isAr ? 'توصيل' : 'Delivery', 
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: !_isPickup ? Colors.white : Colors.grey, 
                                  fontWeight: FontWeight.bold
                                )
                              )
                            ]
                          )
                        )
                      )
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() { _isPickup = true; }), 
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300), 
                          padding: EdgeInsets.symmetric(vertical: 10), 
                          decoration: BoxDecoration(
                            color: _isPickup ? primaryColor : Colors.transparent, 
                            borderRadius: BorderRadius.circular(10)
                          ), 
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center, 
                            children: [
                              Icon(
                                Icons.store_rounded, 
                                size: 18, 
                                color: _isPickup ? Colors.white : Colors.grey
                              ), 
                              SizedBox(width: 6), 
                              Text(
                                isAr ? 'استلام' : 'Pickup', 
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: _isPickup ? Colors.white : Colors.grey, 
                                  fontWeight: FontWeight.bold
                                )
                              )
                            ]
                          )
                        )
                      )
                    ),
                  ]
                ),
              ),

              SizedBox(height: 15),

              // قائمة العناوين (فقط إذا توصيل)
              if (!_isPickup) ...[
                 Text(
                   isAr ? 'عنوان التوصيل:' : 'Address:', 
                   style: TextStyle(fontWeight: FontWeight.bold)
                 ),
                 SizedBox(height: 8),
                 Container(
                   height: 120, 
                   decoration: BoxDecoration(
                     border: Border.all(color: Colors.grey[200]!), 
                     borderRadius: BorderRadius.circular(10)
                   ), 
                   child: ListView.builder(
                     shrinkWrap: true, 
                     itemCount: addressProvider.addresses.length, 
                     itemBuilder: (ctx, i) {
                       final address = addressProvider.addresses[i];
                       final isSelected = _selectedAddressId == address.id;
                       return InkWell(
                         onTap: () async {
                           setState(() => _selectedAddressId = address.id);
                           await _calculateDeliveryFee(address.id);
                         }, 
                         child: Container(
                           color: isSelected ? primaryColor.withOpacity(0.1) : Colors.transparent, 
                           child: ListTile(
                             dense: true, 
                             leading: Icon(
                               Icons.location_on, 
                               color: isSelected ? primaryColor : Colors.grey
                             ), 
                             title: Text(address.name), 
                             subtitle: Text(address.city), 
                             trailing: _isCalculatingDelivery && isSelected 
                               ? SizedBox(
                                   width: 20, 
                                   height: 20, 
                                   child: CircularProgressIndicator(strokeWidth: 2)
                                 ) 
                               : (isSelected 
                                   ? Icon(Icons.check_circle, color: primaryColor) 
                                   : Icon(Icons.circle_outlined, color: Colors.grey)
                                 )
                           )
                         )
                       );
                     }
                   )
                 ),
                 Divider(height: 30),
              ],

              // الفاتورة
              _buildPriceRow(
                isAr ? 'سعر الباقة' : 'Price', 
                '${widget.basePrice.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}'
              ),
              _buildPriceRow(
                isAr ? 'التوصيل' : 'Delivery', 
                _isPickup ? (isAr ? 'مجاناً (استلام)' : 'Free') : '${deliveryPrice.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}', 
                color: _isPickup ? Colors.green : null
              ),
              if (_discountAmount > 0) 
                _buildPriceRow(
                  isAr ? 'الخصم' : 'Discount', 
                  '- ${_discountAmount.toStringAsFixed(0)}', 
                  color: Colors.red
                ),
              Divider(),
              _buildPriceRow(
                isAr ? 'الإجمالي' : 'Total', 
                '${finalPrice.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}', 
                isTotal: true
              ),

              SizedBox(height: 20),
              
              Text(
                isAr ? 'وقت التوصيل / الاستلام:' : 'Time:', 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
              ),
              Container(
                margin: EdgeInsets.symmetric(vertical: 5), 
                padding: EdgeInsets.symmetric(horizontal: 12), 
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!), 
                  borderRadius: BorderRadius.circular(10)
                ), 
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true, 
                    value: _selectedTimeSlot, 
                    items: widget.timeSlots.map((t) => DropdownMenuItem(
                      value: t, 
                      child: Text(t)
                    )).toList(), 
                    onChanged: null
                  )
                )
              ),
              Text(
                isAr ? 'قم بالتواصل مع المندوب لتحديد الموعد الدقيق' : 'Contact your driver for time', 
                style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold)
              ),

              // ✅✅ قائمة أيام الأسبوع (السبت - الخميس) ✅✅
              if (!_isPickup) ...[
                  SizedBox(height: 20),
                  Text(
                    isAr ? 'أيام التوصيل (لا يوجد توصيل يوم الجمعة):' : ' Delivery Days:', 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: [
                      _buildDayCheckbox(isAr ? 'السبت' : 'Sat', DateTime.saturday, isAr),
                      _buildDayCheckbox(isAr ? 'الأحد' : 'Sun', DateTime.sunday, isAr),
                      _buildDayCheckbox(isAr ? 'الاثنين' : 'Mon', DateTime.monday, isAr),
                      _buildDayCheckbox(isAr ? 'الثلاثاء' : 'Tue', DateTime.tuesday, isAr),
                      _buildDayCheckbox(isAr ? 'الأربعاء' : 'Wed', DateTime.wednesday, isAr),
                      _buildDayCheckbox(isAr ? 'الخميس' : 'Thu', DateTime.thursday, isAr),
                    ],
                  ),
                  SizedBox(height: 5),
                  Text(
                    isAr ? '* سيتم تكرار هذا الجدول حتى انتهاء مدة الاشتراك' : '* Schedule repeats until end', 
                    style: TextStyle(fontSize: 11, color: Colors.grey)
                  ),
                  SizedBox(height: 15),
              ],

              SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponController, 
                      decoration: InputDecoration(
                        hintText: isAr ? 'كود الخصم' : 'Code', 
                        isDense: true, 
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))
                      )
                    )
                  ), 
                  SizedBox(width: 10), 
                  ElevatedButton(
                    onPressed: _isApplyingCoupon ? null : () => _applyCoupon(totalBeforeDiscount), 
                    child: _isApplyingCoupon 
                      ? SizedBox(
                          width: 20, 
                          height: 20, 
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                        ) 
                      : Text(isAr ? 'تطبيق' : 'Apply'), 
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor, 
                      foregroundColor: Colors.white
                    )
                  )
                ]
              ),
              if (_couponMessage.isNotEmpty) 
                Padding(
                  padding: const EdgeInsets.only(top: 8.0), 
                  child: Text(
                    _couponMessage, 
                    style: TextStyle(
                      color: _couponMessageColor, 
                      fontSize: 13, 
                      fontWeight: FontWeight.bold
                    )
                  )
                ),
              
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity, 
                child: ElevatedButton(
                  onPressed: () { 
                    // التحقق من العنوان إذا توصيل
                    if (!_isPickup && _selectedAddressId == null) { 
                      setState(() { 
                        _couponMessage = isAr ? 'الرجاء اختيار عنوان' : 'Select Address'; 
                        _couponMessageColor = Colors.orange; 
                      }); 
                      return; 
                    }
                    
                    // التحقق من اختيار الأيام
                    if (!_isPickup && _selectedWeekDays.isEmpty) {
                      setState(() { 
                        _couponMessage = isAr ? 'الرجاء اختيار يوم واحد على الأقل' : 'Select at least one day'; 
                        _couponMessageColor = Colors.orange; 
                      }); 
                      return;
                    }

                    int finalAddr = _selectedAddressId ?? (addressProvider.addresses.isNotEmpty ? addressProvider.addresses.first.id : 0);
                    
                    // تحويل الأيام إلى تواريخ
                    List<String> finalDates = _generateDatesFromWeekDays();

                    widget.onConfirmPayment(
                      finalPrice, 
                      _selectedTimeSlot!, 
                      finalDates, 
                      finalAddr, 
                      _isPickup ? 0 : _deliveryFee, 
                      _appliedCouponCode, 
                      _localDiscountAmount
                    );
                  }, 
                  child: Padding(
                    padding: const EdgeInsets.all(12.0), 
                    child: Text(
                      isAr ? 'تأكيد والدفع' : 'Confirm & Pay', 
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                    )
                  ), 
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF67BD5A), 
                    foregroundColor: Colors.white, 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                  )
                )
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isTotal = false, Color? color}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, 
        children: [
          Text(
            label, 
            style: TextStyle(
              fontSize: isTotal ? 16 : 14, 
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, 
              color: color ?? Colors.black
            )
          ), 
          Text(
            value, 
            style: TextStyle(
              fontSize: isTotal ? 18 : 14, 
              fontWeight: FontWeight.bold, 
              color: color ?? (isTotal ? Color(0xFF67BD5A) : Colors.black)
            )
          )
        ]
      )
    );
  }
}