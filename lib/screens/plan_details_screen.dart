import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import '../utils/constants.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/address_provider.dart'; 
import '../screens/payment/payment_webview_screen.dart';
import '../../services/auth_service.dart';
import '../../providers/language_provider.dart';
import 'add_address_map_screen.dart';
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color secondaryColor = Color(0xFF37474F);
const Color surfaceColor = Colors.white;
const Color backgroundColor = Color(0xFFF8F9FA);

class PlanDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> package;

  const PlanDetailsScreen({Key? key, required this.package}) : super(key: key);

  @override
  _PlanDetailsScreenState createState() => _PlanDetailsScreenState();
}

class _PlanDetailsScreenState extends State<PlanDetailsScreen> {
  bool _isPaying = false;
  
  final List<String> _timeSlots = [
    '10:00 AM - 06:00 PM', 
  ];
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
        Provider.of<AddressProvider>(context, listen: false).fetchAddresses(token);
      }
    });
  }
  
  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<double> _calculateDeliveryFee(int addressId) async {
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final address = addressProvider.addresses.firstWhere((a) => a.id == addressId);

    if (address.latitude == null || address.longitude == null) return 0.0;

    final url = Uri.parse('${AppConstants.apiUrl}/calculate-delivery');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'user_lat': double.parse(address.latitude!),
          'user_lng': double.parse(address.longitude!),
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return double.tryParse(data['delivery_price'].toString()) ?? 0.0;
      }
    } catch (e) {
      print("Delivery Calc Error: $e");
    }
    return 0.0;
  }

  Future<void> _applyCoupon(double originalPrice, StateSetter setModalState, Function(String, Color) showMessage) async {
    if (_couponController.text.isEmpty) return;
    
    final url = Uri.parse('${AppConstants.apiUrl}/coupons/validate');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'code': _couponController.text,
          'total_amount': originalPrice,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        setModalState(() {
           _discountAmount = double.parse(data['data']['discount_amount'].toString());
           _appliedCouponCode = data['data']['code'];
        });
        showMessage(Provider.of<LanguageProvider>(context, listen: false).getText('coupon_applied_success'), Colors.green);
      } else {
        setModalState(() {
           _discountAmount = 0.0;
           _appliedCouponCode = null;
        });
        showMessage(data['message'] ?? Provider.of<LanguageProvider>(context, listen: false).getText('coupon_invalid'), Colors.red);
      }
    } catch (e) {
       showMessage(Provider.of<LanguageProvider>(context, listen: false).getText('connection_error'), Colors.red);
    }
  }

  void _selectAddressAndPay() {
    final addressProvider = Provider.of<AddressProvider>(context, listen: false);
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    bool isAr = lang.appLocale.languageCode == 'ar';

    _couponController.clear();
    _discountAmount = 0.0;
    _appliedCouponCode = null;
    int? _selectedAddressIdInSheet; 
    
    double _deliveryFeeInSheet = 0.0;
    bool _isCalculatingDelivery = false;
    String _couponMessage = '';
    Color _couponMessageColor = Colors.black;
    bool _isPickup = false; 

    double packagePrice = double.tryParse(widget.package['price'].toString()) ?? 0.0;
    int durationDays = int.tryParse(widget.package['duration_in_days'].toString()) ?? 24;
    
    if (addressProvider.addresses.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(lang.getText('alert')),
          content: Text(lang.getText('please_add_address_first')),
          actions: [
            TextButton(
              child: Text(lang.getText('cancel')), 
              onPressed: () => Navigator.pop(ctx)
            ),
            ElevatedButton(
              child: Text(lang.getText('add_address')),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor, 
                foregroundColor: Colors.white
              ),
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
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            
            double currentDeliveryFee = _isPickup ? 0.0 : _deliveryFeeInSheet;
            double totalBeforeDiscount = packagePrice + currentDeliveryFee;
            double finalPrice = (totalBeforeDiscount - _discountAmount) < 0 ? 0 : (totalBeforeDiscount - _discountAmount);

            return _BottomSheetContent(
              distanceText: null, 
              deliveryPrice: _deliveryFeeInSheet,
              timeSlots: _timeSlots,
              selectedTimeSlot: _selectedTimeSlot,
              durationDays: durationDays,
              couponController: _couponController,
              discountAmount: _discountAmount,
              appliedCouponCode: _appliedCouponCode,
              isPickup: _isPickup,
              
              packagePrice: packagePrice,
              basePrice: packagePrice,
              
              onTimeSlotChanged: (v) => setModalState(() => _selectedTimeSlot = v),
              onCouponDiscountChanged: (v) => setModalState(() => _discountAmount = v),
              onCouponCodeChanged: (v) => setModalState(() => _appliedCouponCode = v),
              
              onPickupChanged: (val) {
                  setModalState(() {
                      _isPickup = val;
                      if(val) _deliveryFeeInSheet = 0.0;
                  });
              },

              addressProvider: addressProvider,
              selectedAddressId: _selectedAddressIdInSheet,
              isCalculatingDelivery: _isCalculatingDelivery,
              onAddressSelected: (id) async {
                  setModalState(() { 
                    _selectedAddressIdInSheet = id; 
                    if(!_isPickup) _isCalculatingDelivery = true; 
                  });
                  if (!_isPickup) {
                     double fee = await _calculateDeliveryFee(id);
                     setModalState(() { 
                       _deliveryFeeInSheet = fee; 
                       _isCalculatingDelivery = false; 
                     });
                  }
              },

              onConfirmPayment: (total, time, days) {
                  if (!_isPickup && _selectedAddressIdInSheet == null) {
                       setModalState(() { 
                         _couponMessage = isAr ? 'الرجاء اختيار عنوان' : 'Select Address'; 
                         _couponMessageColor = Colors.orange; 
                       });
                       return;
                  }

                  int finalAddrId = _selectedAddressIdInSheet ?? (addressProvider.addresses.isNotEmpty ? addressProvider.addresses.first.id : 0);

                  Navigator.pop(ctx);
                  _processPayment(
                      finalAddrId, 
                      time, 
                      total, 
                      _isPickup ? 0 : _deliveryFeeInSheet,
                      days
                  );
              }, 
            );
          },
        );
      },
    );
  }

  Future<void> _processPayment(int addressId, String deliveryTime, double finalAmount, double deliveryFee, List<String> deliveryDays) async {
    setState(() { _isPaying = true; });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      final lang = Provider.of<LanguageProvider>(context, listen: false);

      if (finalAmount <= 0) throw lang.getText('invalid_price');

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
          await _saveSubscription(finalAmount, addressId, deliveryTime, deliveryFee, deliveryDays);
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.getText('payment_cancelled')), 
              backgroundColor: Colors.orange
            )
          );
        }
      }
    }catch (e) {
  final lang = Provider.of<LanguageProvider>(context, listen: false);
  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${lang.getText('payment_error')}: $e'), 
      backgroundColor: Colors.red
    )
  );
} finally {
      if (mounted) {
        setState(() { _isPaying = false; });
      }
    }
  }

  Future<void> _saveSubscription(double amount, int addressId, String deliveryTime, double deliveryFee, List<String> deliveryDays) async {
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
          'plan_id': widget.package['plan_id'] ?? 6, 
          'subscription_package_id': widget.package['id'], 
          'address_id': addressId, 
          'start_date': DateTime.now().toString().split(' ')[0],
          'total_price': amount, 
          'duration_days': widget.package['duration_in_days'], 
          'payment_status': 'paid',
          'delivery_time': deliveryTime,
          'coupon_code': _appliedCouponCode, 
          'discount_amount': _discountAmount,
          'delivery_fee': deliveryFee,
          'delivery_days': deliveryDays
        }),
      );
      
      final data = json.decode(response.body);

      if (response.statusCode == 201 || data['success'] == true) {
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text(lang.getText('subscription_successful')), 
               backgroundColor: Colors.green
             )
           );
           Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false);
         }
      } else {
         if (mounted) ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
             content: Text(data['message'] ?? lang.getText('save_failed')), 
             backgroundColor: Colors.red
           )
         );
      }
    } catch (e) { 
      print("Save Error: $e"); 
    }
  }

  Widget _buildPlaceholderImage(Color primaryColor) {
    return Container(
      color: primaryColor.withOpacity(0.1), 
      child: Center(
        child: Icon(
          Icons.card_giftcard_rounded, 
          color: primaryColor.withOpacity(0.5), 
          size: 100
        )
      )
    );
  }

  Widget _buildNutritionInfo(Map<String, dynamic> package, BuildContext context) {
     final lang = Provider.of<LanguageProvider>(context, listen: false);
     final calories = package['calories']?.toString();
     final protein = package['protein']?.toString();
     final carbs = package['carbs']?.toString();
     final fat = package['fat']?.toString();
     if (calories == null && protein == null) return SizedBox.shrink();

     return Container(
       margin: EdgeInsets.only(bottom: 20),
       padding: EdgeInsets.all(16),
       decoration: BoxDecoration(
         color: Colors.white, 
         borderRadius: BorderRadius.circular(16), 
         boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)], 
         border: Border.all(color: Colors.grey.shade100)
       ),
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.start, 
         children: [
           Text(
             lang.getText('nutritional_value_per_day'), 
             style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
           ),
           SizedBox(height: 12),
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceAround, 
             children: [
               if(calories != null) _buildMacroItem(
                 lang.getText('calories_label'), 
                 '$calories', 
                 Icons.local_fire_department_rounded, 
                 Colors.orange
               ),
               if(protein != null) _buildMacroItem(
                 lang.getText('protein_label'), 
                 '${protein}g', 
                 Icons.fitness_center_rounded, 
                 Colors.blue
               ),
               if(carbs != null) _buildMacroItem(
                 lang.getText('carbs_label'), 
                 '${carbs}g', 
                 Icons.rice_bowl_rounded, 
                 Colors.brown
               ),
               if(fat != null) _buildMacroItem(
                 lang.getText('fat_label'), 
                 '${fat}g', 
                 Icons.water_drop_rounded, 
                 Colors.yellow.shade800
               ),
             ],
           ),
       ]),
     );
  }

  Widget _buildMacroItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8), 
          decoration: BoxDecoration(
            color: color.withOpacity(0.1), 
            shape: BoxShape.circle
          ), 
          child: Icon(icon, color: color, size: 20)
        ),
        SizedBox(height: 4), 
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), 
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }

  Widget _buildPackageContents(Map<String, dynamic> package, BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final meals = package['meals_count'] ?? 1;
    final snacks = package['snacks_count'] ?? 0;
    
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16), 
            decoration: BoxDecoration(
              color: Color(0xFFE8F5E8), 
              borderRadius: BorderRadius.circular(12)
            ), 
            child: Row(
              children: [
                Icon(Icons.restaurant_menu, color: primaryColor), 
                SizedBox(width: 8), 
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Text('$meals ${lang.getText("meal")}', style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)), 
                    Text(lang.getText('daily_meals'), style: TextStyle(fontSize: 11, color: Colors.grey[600]))
                  ]
                )
              ]
            )
          )
        ),
        SizedBox(width: 10),
        if (snacks > 0) Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16), 
            decoration: BoxDecoration(
              color: Color(0xFFFFF3E0), 
              borderRadius: BorderRadius.circular(12)
            ), 
            child: Row(
              children: [
                Icon(Icons.cookie_outlined, color: Colors.orange), 
                SizedBox(width: 8), 
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Text('$snacks ${lang.getText("snack")}', style: TextStyle(fontWeight: FontWeight.bold, color: secondaryColor)), 
                    Text(lang.getText('daily_snacks'), style: TextStyle(fontSize: 11, color: Colors.grey[600]))
                  ]
                )
              ]
            )
          )
        ),
    ]);
  }
  
  Widget _buildInfoRow(String duration, BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    return Row(
      mainAxisAlignment: MainAxisAlignment.start, 
      children: [
        _buildDetailItem(
          Icons.calendar_today_rounded, 
          primaryColor, 
          duration, 
          lang.getText('duration_days')
        )
      ]
    );
  }

  Widget _buildDetailItem(IconData icon, Color color, String value, String label) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10), 
          decoration: BoxDecoration(
            color: color.withOpacity(0.1), 
            borderRadius: BorderRadius.circular(12)
          ), 
          child: Icon(icon, color: color, size: 24)
        ),
        SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start, 
          children: [
            Text(
              value, 
              style: TextStyle(
                fontSize: 16, 
                fontWeight: FontWeight.bold, 
                color: secondaryColor
              )
            ), 
            Text(
              label, 
              style: TextStyle(fontSize: 13, color: Colors.grey[600])
            )
          ]
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final String name = widget.package['name'] ?? lang.getText('unnamed_package');
    final String description = widget.package['description'] ?? '';
    final String priceStr = '${double.tryParse(widget.package['price']?.toString() ?? '')?.toStringAsFixed(0) ?? '--'} ${lang.getText('sar')}';
    final String duration = widget.package['duration_in_days']?.toString() ?? '--';
    String? imageUrl = widget.package['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
        if (!imageUrl.startsWith('storage/')) imageUrl = 'storage/$imageUrl';
        imageUrl = '${AppConstants.baseUrl}/$imageUrl';
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      body: CustomScrollView(
        physics: BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 300.0,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                name, 
                style: TextStyle(color: secondaryColor, fontSize: 16, fontWeight: FontWeight.bold)
              ),
              background: Hero(
                tag: 'package_image_${widget.package['id']}',
                child: (imageUrl != null)
                    ? Image.network(
                        imageUrl, 
                        fit: BoxFit.cover, 
                        loadingBuilder: (context, child, progress) { 
                          if (progress == null) return child; 
                          return Center(
                            child: CircularProgressIndicator(color: primaryColor)
                          ); 
                        }, 
                        errorBuilder: (context, error, stackTrace) => _buildPlaceholderImage(primaryColor)
                      )
                    : _buildPlaceholderImage(primaryColor),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                    children: [
                      Expanded(
                        child: Text(
                          name, 
                          style: TextStyle(
                            fontSize: 26, 
                            fontWeight: FontWeight.bold, 
                            color: secondaryColor, 
                            height: 1.3
                          )
                        )
                      ),
                      SizedBox(width: 10),
                      Text(
                        priceStr, 
                        style: TextStyle(
                          fontSize: 24, 
                          fontWeight: FontWeight.bold, 
                          color: primaryColor
                        )
                      ),
                    ]
                  ),
                  SizedBox(height: 10),
                  _buildPackageContents(widget.package, context),
                  SizedBox(height: 20),
                  _buildNutritionInfo(widget.package, context),
                  _buildInfoRow(duration, context),
                  SizedBox(height: 30),
                  Text(
                    lang.getText('about_package'), 
                    style: TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold, 
                      color: secondaryColor
                    )
                  ),
                  SizedBox(height: 12),
                  Text(
                    description, 
                    style: TextStyle(
                      fontSize: 15, 
                      color: Colors.grey[700], 
                      height: 1.6
                    )
                  ),
                  SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 90,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white, 
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15), 
              blurRadius: 10, 
              offset: Offset(0, -5)
            )
          ], 
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))
        ),
        child: ElevatedButton(
          onPressed: _isPaying ? null : _selectAddressAndPay,
          child: _isPaying 
            ? SizedBox(
                height: 24, 
                width: 24, 
                child: CircularProgressIndicator(
                  color: Colors.white, 
                  strokeWidth: 2
                )
              ) 
            : Text(
                lang.getText('subscribe_now'), 
                style: TextStyle(
                  fontSize: 17, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.white
                )
              ),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor, 
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)
            ), 
            minimumSize: Size(double.infinity, 50)
          ),
        ),
      ),
    );
  }
}

class _BottomSheetContent extends StatefulWidget {
  final String? distanceText;
  final double? deliveryPrice;
  final List<String> timeSlots;
  final String? selectedTimeSlot;
  final int durationDays;
  final TextEditingController couponController;
  final double discountAmount;
  final String? appliedCouponCode;
  final bool isPickup;
  
  final AddressProvider? addressProvider;
  final int? selectedAddressId;
  final bool isCalculatingDelivery;
  final ValueChanged<int>? onAddressSelected;
  final ValueChanged<bool>? onPickupChanged;

  final ValueChanged<String?> onTimeSlotChanged;
  final ValueChanged<double> onCouponDiscountChanged;
  final ValueChanged<String?> onCouponCodeChanged;
  final Function(double, String, List<String>) onConfirmPayment; 

  final double packagePrice;
  final double basePrice; 

  const _BottomSheetContent({
    required this.distanceText,
    required this.deliveryPrice,
    required this.timeSlots,
    required this.selectedTimeSlot,
    required this.durationDays,
    required this.couponController,
    required this.discountAmount,
    required this.appliedCouponCode,
    required this.isPickup,
    required this.onTimeSlotChanged,
    required this.onCouponDiscountChanged,
    required this.onCouponCodeChanged,
    required this.onConfirmPayment,
    this.addressProvider,
    this.selectedAddressId,
    this.isCalculatingDelivery = false,
    this.onAddressSelected,
    this.onPickupChanged,
    required this.packagePrice,
    required this.basePrice,
  });

  @override
  __BottomSheetContentState createState() => __BottomSheetContentState();
}

class __BottomSheetContentState extends State<_BottomSheetContent> {
  String? _selectedTimeSlot;
  String _couponMessage = '';
  Color _couponMessageColor = Colors.black;
  bool _isApplyingCoupon = false;
  double _localDiscountAmount = 0.0;
  String? _localAppliedCouponCode;
  
  // ✅✅ أيام التوصيل الثابتة (السبت - الخميس)
  Set<String> _selectedDeliveryDays = {'saturday', 'sunday', 'monday', 'tuesday', 'wednesday', 'thursday'};

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = widget.selectedTimeSlot;
    _localDiscountAmount = widget.discountAmount;
    _localAppliedCouponCode = widget.appliedCouponCode;
  }

  Future<void> _applyCoupon() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    if (widget.couponController.text.isEmpty) return;
    setState(() { 
      _isApplyingCoupon = true; 
      _couponMessage = ''; 
    });
    try {
      double totalForCoupon = widget.basePrice + (widget.deliveryPrice ?? 0);
      final url = Uri.parse('${AppConstants.apiUrl}/coupons/validate');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'code': widget.couponController.text, 
          'total_amount': totalForCoupon
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        double discount = double.parse(data['data']['discount_amount'].toString());
        String code = data['data']['code'];
        setState(() { 
          _localDiscountAmount = discount; 
          _localAppliedCouponCode = code; 
          _couponMessage = lang.getText('coupon_applied_success'); 
          _couponMessageColor = Colors.green; 
        });
        widget.onCouponDiscountChanged(discount);
        widget.onCouponCodeChanged(code);
      } else {
        setState(() { 
          _localDiscountAmount = 0.0; 
          _localAppliedCouponCode = null; 
          _couponMessage = data['message'] ?? lang.getText('coupon_invalid'); 
          _couponMessageColor = Colors.red; 
        });
        widget.onCouponDiscountChanged(0.0);
        widget.onCouponCodeChanged(null);
      }
    } catch (e) { 
      setState(() { 
        _couponMessage = lang.getText('connection_error'); 
        _couponMessageColor = Colors.red; 
      }); 
    } 
    finally { 
      setState(() { 
        _isApplyingCoupon = false; 
      }); 
    }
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

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    bool isAr = lang.appLocale.languageCode == 'ar';
    double deliveryPrice = widget.deliveryPrice ?? 0;
    double originalTotal = widget.basePrice + deliveryPrice;
    double finalTotal = (originalTotal - _localDiscountAmount) < 0 ? 0 : (originalTotal - _localDiscountAmount);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom), 
      child: Container(
        padding: EdgeInsets.all(20), 
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9
        ), 
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min, 
            crossAxisAlignment: CrossAxisAlignment.start, 
            children: [
              Text(
                lang.getText('complete_subscription'), 
                style: TextStyle(
                  fontSize: 20, 
                  fontWeight: FontWeight.bold, 
                  color: secondaryColor
                )
              ),
              SizedBox(height: 20),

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
                        onTap: () => widget.onPickupChanged?.call(false), 
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300), 
                          padding: EdgeInsets.symmetric(vertical: 10), 
                          decoration: BoxDecoration(
                            color: !widget.isPickup ? primaryColor : Colors.transparent, 
                            borderRadius: BorderRadius.circular(10)
                          ), 
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center, 
                            children: [
                              Icon(
                                Icons.delivery_dining, 
                                size: 18, 
                                color: !widget.isPickup ? Colors.white : Colors.grey
                              ), 
                              SizedBox(width: 6), 
                              Text(
                                lang.getText('delivery_option'), 
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: !widget.isPickup ? Colors.white : Colors.grey, 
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
                        onTap: () => widget.onPickupChanged?.call(true), 
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300), 
                          padding: EdgeInsets.symmetric(vertical: 10), 
                          decoration: BoxDecoration(
                            color: widget.isPickup ? primaryColor : Colors.transparent, 
                            borderRadius: BorderRadius.circular(10)
                          ), 
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center, 
                            children: [
                              Icon(
                                Icons.store_rounded, 
                                size: 18, 
                                color: widget.isPickup ? Colors.white : Colors.grey
                              ), 
                              SizedBox(width: 6), 
                              Text(
                                lang.getText('pickup_option'), 
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: widget.isPickup ? Colors.white : Colors.grey, 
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

              if (widget.addressProvider != null && !widget.isPickup) ...[
                Text(
                  lang.getText('delivery_address'), 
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
                    itemCount: widget.addressProvider!.addresses.length, 
                    itemBuilder: (ctx, i) {
                      final address = widget.addressProvider!.addresses[i];
                      final isSelected = widget.selectedAddressId == address.id;
                      return InkWell(
                        onTap: () => widget.onAddressSelected?.call(address.id), 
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
                            trailing: widget.isCalculatingDelivery && isSelected 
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

              _buildPriceRow(
                lang.getText('package_price'), 
                '${widget.packagePrice.toStringAsFixed(0)} ${lang.getText('sar')}'
              ),
              _buildPriceRow(
                widget.isPickup ? lang.getText('delivery_fee_label') : lang.getText('delivery_price'), 
                widget.isPickup ? lang.getText('pickup_fee') : '${deliveryPrice.toStringAsFixed(0)} ${lang.getText('sar')}', 
                color: widget.isPickup ? Colors.green : null
              ),
              if (_localDiscountAmount > 0) _buildPriceRow(
                lang.getText('discount'), 
                '- ${_localDiscountAmount.toStringAsFixed(0)} ${lang.getText('sar')}', 
                color: Colors.red
              ),
              SizedBox(height: 10), 
              Divider(), 
              _buildPriceRow(
                lang.getText('total_price'), 
                '${finalTotal.toStringAsFixed(0)} ${lang.getText('sar')}', 
                isTotal: true
              ),
              
              SizedBox(height: 20),

              Text(
                lang.getText('delivery_time_label'), 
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
                lang.getText('contact_driver_for_time'), 
                style: TextStyle(
                  fontSize: 11, 
                  color: Colors.orange, 
                  fontWeight: FontWeight.bold
                )
              ),

              if (!widget.isPickup) ...[
                SizedBox(height: 20),
                Text(
                  '${lang.getText('select_delivery_days')}${lang.getText('friday_no_delivery')}', 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: [
                    // السبت
                    FilterChip(
                      label: Text(isAr ? 'السبت' : 'Sat'),
                      selected: _selectedDeliveryDays.contains('saturday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('saturday');
                          } else {
                            _selectedDeliveryDays.remove('saturday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('saturday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('saturday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                    // الأحد
                    FilterChip(
                      label: Text(isAr ? 'الأحد' : 'Sun'),
                      selected: _selectedDeliveryDays.contains('sunday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('sunday');
                          } else {
                            _selectedDeliveryDays.remove('sunday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('sunday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('sunday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                    // الاثنين
                    FilterChip(
                      label: Text(isAr ? 'الاثنين' : 'Mon'),
                      selected: _selectedDeliveryDays.contains('monday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('monday');
                          } else {
                            _selectedDeliveryDays.remove('monday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('monday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('monday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                    // الثلاثاء
                    FilterChip(
                      label: Text(isAr ? 'الثلاثاء' : 'Tue'),
                      selected: _selectedDeliveryDays.contains('tuesday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('tuesday');
                          } else {
                            _selectedDeliveryDays.remove('tuesday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('tuesday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('tuesday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                    // الأربعاء
                    FilterChip(
                      label: Text(isAr ? 'الأربعاء' : 'Wed'),
                      selected: _selectedDeliveryDays.contains('wednesday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('wednesday');
                          } else {
                            _selectedDeliveryDays.remove('wednesday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('wednesday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('wednesday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                    // الخميس
                    FilterChip(
                      label: Text(isAr ? 'الخميس' : 'Thu'),
                      selected: _selectedDeliveryDays.contains('thursday'),
                      onSelected: (bool selected) {
                        setState(() {
                          if (selected) {
                            _selectedDeliveryDays.add('thursday');
                          } else {
                            _selectedDeliveryDays.remove('thursday');
                          }
                        });
                      },
                      selectedColor: primaryColor.withOpacity(0.2),
                      checkmarkColor: primaryColor,
                      labelStyle: TextStyle(
                        color: _selectedDeliveryDays.contains('thursday') ? primaryColor : Colors.black87,
                        fontWeight: FontWeight.bold
                      ),
                      backgroundColor: Colors.grey[100],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _selectedDeliveryDays.contains('thursday') ? primaryColor : Colors.transparent
                        )
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5), 
               
              ],
              
              SizedBox(height: 15), 
              Text(
                lang.getText('promo_code'), 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: widget.couponController, 
                      decoration: InputDecoration(
                        hintText: lang.getText('enter_coupon_hint'), 
                        isDense: true, 
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), 
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)
                      )
                    )
                  ), 
                  SizedBox(width: 10), 
                  ElevatedButton(
                    onPressed: _isApplyingCoupon ? null : _applyCoupon, 
                    child: _isApplyingCoupon 
                      ? SizedBox(
                          width: 20, 
                          height: 20, 
                          child: CircularProgressIndicator(
                            strokeWidth: 2, 
                            color: Colors.white
                          )
                        ) 
                      : Text(lang.getText('apply_coupon')), 
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor, 
                      foregroundColor: Colors.white, 
                      disabledBackgroundColor: Colors.grey[400]
                    )
                  )
                ]
              ),
              if (_couponMessage.isNotEmpty) Padding(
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
                    if (!widget.isPickup && widget.selectedAddressId == null) { 
                      setState(() { 
                        _couponMessage = isAr ? 'الرجاء اختيار عنوان' : 'Select Address'; 
                        _couponMessageColor = Colors.orange; 
                      }); 
                      return;
                    }
                    widget.onConfirmPayment(
                      finalTotal, 
                      _selectedTimeSlot!, 
                      _selectedDeliveryDays.toList()
                    ); 
                  }, 
                  child: Padding(
                    padding: const EdgeInsets.all(12.0), 
                    child: Text(
                      lang.getText('confirm_and_pay'), 
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                    )
                  ), 
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF67BD5A), 
                    foregroundColor: Colors.white, 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                  )
                )
              )
            ]
          )
        )
      )
    );
  }
}