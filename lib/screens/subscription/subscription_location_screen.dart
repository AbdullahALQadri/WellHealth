import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'dart:async';
import 'package:location/location.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; 
import '../payment/payment_webview_screen.dart';
import '../../providers/subscription_filter_provider.dart';
import '../../services/auth_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/subscription_details_provider.dart';
import '../../utils/constants.dart';
import '../../providers/language_provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class SubscriptionLocationScreen extends StatefulWidget {
  static const routeName = '/subscription-location';

  final int planId;
  final int packageId;
  final int durationDays;

  const SubscriptionLocationScreen({
    Key? key,
    required this.planId,
    required this.packageId,
    required this.durationDays,
  }) : super(key: key);

  @override
  _SubscriptionLocationScreenState createState() => _SubscriptionLocationScreenState();
}

class _SubscriptionLocationScreenState extends State<SubscriptionLocationScreen> {
  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(24.7712576, 46.6206107), 
    zoom: 14.4746,
  );

  Completer<GoogleMapController> _controller = Completer();
  LatLng _pickedLocation = LatLng(24.7712576, 46.6206107);
  
  bool _isLoading = false;
  bool _isLocating = false;
  double? _deliveryPrice;
  String? _distanceText;
  String? _errorMessage;
  bool _isLocationPermissionGranted = false;
  int? _createdAddressId; 
  
  bool _isPickup = false; 

  final List<String> _timeSlots = ['10:00 AM - 06:00 PM'];
  String? _selectedTimeSlot;

  final TextEditingController _couponController = TextEditingController();
  double _discountAmount = 0.0;
  String? _appliedCouponCode;

  // ✅ محرك البحث
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  final String _googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = _timeSlots[0];
    _checkLocationPermission();
  }

  @override
  void dispose() {
    _couponController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    Location location = new Location();
    bool _serviceEnabled = await location.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await location.requestService();
      if (!_serviceEnabled) return;
    }

    PermissionStatus _permissionGranted = await location.hasPermission();
    if (_permissionGranted == PermissionStatus.denied) {
      _permissionGranted = await location.requestPermission();
      if (_permissionGranted != PermissionStatus.granted) return;
    }
    
    setState(() {
      _isLocationPermissionGranted = true;
    });
    
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    setState(() => _isLocating = true);
    try {
      Location location = new Location();
      final locData = await location.getLocation();
      
      if (locData.latitude != null && locData.longitude != null) {
         setState(() {
           _pickedLocation = LatLng(locData.latitude!, locData.longitude!);
         });
         final GoogleMapController controller = await _controller.future;
         controller.animateCamera(CameraUpdate.newLatLngZoom(_pickedLocation, 16));
      }
    } catch (e) {
      print("Error getting location: $e");
    } finally {
      setState(() => _isLocating = false);
    }
  }

  // ✅ دالة البحث عن الأماكن باستخدام Google Places API
  Future<List<Map<String, dynamic>>> _searchPlaces(String query) async {
    if (query.isEmpty) return [];

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=$_googleMapsApiKey&language=ar&components=country:sa'
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          List<Map<String, dynamic>> results = [];
          for (var prediction in data['predictions']) {
            results.add({
              'description': prediction['description'],
              'place_id': prediction['place_id'],
            });
          }
          return results;
        }
      }
    } catch (e) {
      print("Search error: $e");
    }
    
    return [];
  }

  // ✅ دالة الحصول على إحداثيات المكان
  Future<void> _getPlaceCoordinates(String placeId) async {
    setState(() => _isSearching = true);
    
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_googleMapsApiKey'
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final location = data['result']['geometry']['location'];
          final lat = location['lat'];
          final lng = location['lng'];
          
          setState(() {
            _pickedLocation = LatLng(lat, lng);
          });
          
          final GoogleMapController controller = await _controller.future;
          await controller.animateCamera(CameraUpdate.newLatLngZoom(_pickedLocation, 16));
          
          // ✅ تحديث نص البحث بالاسم الكامل للمكان
          _searchController.text = data['result']['formatted_address'] ?? data['result']['name'] ?? '';
        }
      }
    } catch (e) {
      print("Place details error: $e");
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<int?> _saveAddressToBackend() async {
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      final token = await AuthService.getToken();
      final url = Uri.parse('${AppConstants.apiUrl}/user/addresses');
      
      final body = {
        'name': user?.name ?? 'موقع الاشتراك',
        'address_line_1': _isPickup ? 'استلام من الفرع' : (_searchController.text.isNotEmpty ? _searchController.text : 'موقع محدد على الخريطة'),
        'city': 'Riyadh', 
        'phone_number': user?.phone ?? '0551234567',
        'latitude': _pickedLocation.latitude.toString(),
        'longitude': _pickedLocation.longitude.toString(),
      };

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(body),
      );

      final data = json.decode(response.body);
      if (response.statusCode == 201 || data['success'] == true) {
        return data['data']['id']; 
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  void _onConfirmPressed() {
    if (_isPickup) {
      setState(() {
        _deliveryPrice = 0.0;
        _distanceText = 'استلام من الفرع';
      });
      _showResultBottomSheet();
    } else {
      _calculateDeliveryPrice();
    }
  }

  Future<void> _calculateDeliveryPrice() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _deliveryPrice = null;
    });

    final url = Uri.parse('${AppConstants.apiUrl}/calculate-delivery');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({
          'user_lat': _pickedLocation.latitude,
          'user_lng': _pickedLocation.longitude,
          'type': 'subscription'
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        setState(() {
          _deliveryPrice = double.tryParse(responseData['delivery_price'].toString());
          _distanceText = responseData['distance_text'];
        });
        _showResultBottomSheet(); 
      } else {
        String msg = responseData['message'] ?? 'فشل حساب المسافة';
        setState(() { _errorMessage = msg; });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red)
        );
      }
    } catch (error) {
      setState(() => _errorMessage = 'خطأ في الاتصال');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل الاتصال'), backgroundColor: Colors.red)
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _processPayment(double totalPrice, int durationDays, String deliveryTime, List<String> deliveryDays) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => Center(child: CircularProgressIndicator()));
    
    int? newAddressId = await _saveAddressToBackend();
    Navigator.pop(context); 

    if (newAddressId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("فشل حفظ الموقع"), backgroundColor: Colors.red));
      return;
    }
    _createdAddressId = newAddressId; 

    try {
      final token = await AuthService.getToken();
      final url = Uri.parse('${AppConstants.apiUrl}/payment/create');
      
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'amount': totalPrice,
          'description': 'Plan: ${widget.planId}', 
        }),
      );

      final data = json.decode(response.body);

      if (data['success'] == true) {
        final bool? paymentSuccess = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (ctx) => PaymentWebViewScreen(
              paymentUrl: data['payment_url'],
              totalAmount: totalPrice,
            ),
          ),
        );

        if (paymentSuccess == true) {
          await _saveSubscription(totalPrice, durationDays, deliveryTime, deliveryDays);
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("لم تكتمل عملية الدفع"), backgroundColor: Colors.orange));
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? "فشل إنشاء رابط الدفع")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("حدث خطأ أثناء الدفع")));
    }
  }

  Future<void> _saveSubscription(double totalPrice, int durationDays, String deliveryTime, List<String> deliveryDays) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => Center(child: CircularProgressIndicator()));

    try {
      final token = await AuthService.getToken();
      final url = Uri.parse('${AppConstants.apiUrl}/subscriptions');
      
      final detailsProvider = Provider.of<SubscriptionDetailsProvider>(context, listen: false);
      final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
      String gramsSuffix = " (${filterProvider.selectedGrams ?? 150}g)";

      List<Map<String, dynamic>> selectedMealsData = [];

      detailsProvider.selectedDailyMeals.forEach((key, dailyMealsObject) {
        DateTime date = DateTime.fromMillisecondsSinceEpoch(key);
        String dateStr = date.toString().split(' ')[0];

        dailyMealsObject.items.forEach((slotKey, mealData) {
            String name = mealData['name'] ?? 'وجبة';
            String type = 'meal'; 

            if (slotKey == 'meal_1') type = 'breakfast';
            else if (slotKey == 'meal_2') type = 'lunch';
            else if (slotKey == 'meal_3') type = 'dinner';
            else if (slotKey.startsWith('meal_')) type = 'meal';
            else if (slotKey.startsWith('snack')) type = 'snack';

            selectedMealsData.add({
              'date': dateStr,
              'meal_name': "$name$gramsSuffix", 
              'meal_type': type
            });
        });
      });

      final Map<String, dynamic> requestBody = {
        'plan_id': widget.planId, 
        'subscription_package_id': (widget.packageId <= 1) ? null : widget.packageId,
        'address_id': _createdAddressId, 
        'start_date': DateTime.now().toString().split(' ')[0],
        'total_price': totalPrice,
        'duration_days': widget.durationDays,
        'payment_status': 'paid',
        'delivery_time': deliveryTime,
        'coupon_code': _appliedCouponCode, 
        'discount_amount': _discountAmount,
        'selected_meals': selectedMealsData,
        'delivery_fee': _isPickup ? 0 : (_deliveryPrice ?? 0),
        'delivery_days': _isPickup ? [] : deliveryDays
      };

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(requestBody),
      );
      
      Navigator.pop(context);

      final data = json.decode(response.body);
      
      if (response.statusCode == 201 || data['success'] == true) {
        final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
        final detailsProvider = Provider.of<SubscriptionDetailsProvider>(context, listen: false);
        filterProvider.clearFilters();
        detailsProvider.clearData();

        Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("تم الاشتراك بنجاح! 🎉"), backgroundColor: Colors.green)
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? "فشل حفظ الاشتراك"), backgroundColor: Colors.red));
      }
    } catch (e) {
      Navigator.pop(context);
      print("Save Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("خطأ في الاتصال"), backgroundColor: Colors.red));
    }
  }

  void _showResultBottomSheet() {
    _couponController.clear();
    _discountAmount = 0.0;
    _appliedCouponCode = null;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return _BottomSheetContent(
          distanceText: _distanceText,
          deliveryPrice: _deliveryPrice,
          timeSlots: _timeSlots,
          selectedTimeSlot: _selectedTimeSlot,
          durationDays: widget.durationDays,
          couponController: _couponController,
          discountAmount: _discountAmount,
          appliedCouponCode: _appliedCouponCode,
          isPickup: _isPickup,
          onTimeSlotChanged: (value) {
            setState(() {
              _selectedTimeSlot = value;
            });
          },
          onCouponDiscountChanged: (discount) {
            setState(() {
              _discountAmount = discount;
            });
          },
          onCouponCodeChanged: (code) {
            setState(() {
              _appliedCouponCode = code;
            });
          },
          onConfirmPayment: (totalPrice, deliveryTime, deliveryDays) {
            Navigator.pop(ctx);
            _processPayment(totalPrice, widget.durationDays, deliveryTime, deliveryDays);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(lang.appLocale.languageCode == 'ar' ? 'تحديد الموقع' : 'Select Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.9),
        elevation: 0,
        foregroundColor: secondaryColor,
      ),
      body: Stack(
        children: [
          // 1. الخريطة
          GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: _initialPosition,
            onMapCreated: (GoogleMapController controller) {
              _controller.complete(controller);
            },
            onCameraMove: (CameraPosition position) {
              _pickedLocation = position.target;
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false, 
            zoomControlsEnabled: false,
          ),
          
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 30.0),
              child: Icon(Icons.location_pin, size: 50, color: Colors.red),
            ),
          ),

          // ✅ محرك البحث (أعلى الخريطة)
          Positioned(
            top: 70,
            left: 20,
            right: 20,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: TypeAheadField(
                textFieldConfiguration: TextFieldConfiguration(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: lang.appLocale.languageCode == 'ar' 
                        ? 'ابحث عن عنوان أو مكان...' 
                        : 'Search for an address or place...',
                    border: InputBorder.none,
                    prefixIcon: _isSearching
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primaryColor,
                            ),
                          )
                        : Icon(Icons.search, color: primaryColor),
                    contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                            },
                          )
                        : null,
                  ),
                ),
                suggestionsCallback: (pattern) async {
                  return await _searchPlaces(pattern);
                },
                itemBuilder: (context, Map<String, dynamic> suggestion) {
                  return ListTile(
                    leading: Icon(Icons.location_on, color: primaryColor),
                    title: Text(suggestion['description'] ?? ''),
                  );
                },
                onSuggestionSelected: (Map<String, dynamic> suggestion) {
                  _searchController.text = suggestion['description'];
                  _getPlaceCoordinates(suggestion['place_id']);
                  FocusScope.of(context).unfocus();
                },
                noItemsFoundBuilder: (context) => Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    lang.appLocale.languageCode == 'ar' 
                        ? 'لا توجد نتائج' 
                        : 'No results found',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            ),
          ),

          // ✅ زر التبديل (تحت البحث)
          Positioned(
            top: 140,
            left: 40,
            right: 40,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isPickup = false),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        padding: EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: !_isPickup ? primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delivery_dining,
                              size: 18,
                              color: !_isPickup ? Colors.white : Colors.grey,
                            ),
                            SizedBox(width: 6),
                            Text(
                              lang.appLocale.languageCode == 'ar' ? 'توصيل' : 'Delivery',
                              style: TextStyle(
                                fontSize: 13,
                                color: !_isPickup ? Colors.white : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isPickup = true),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        padding: EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _isPickup ? primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 18,
                              color: _isPickup ? Colors.white : Colors.grey,
                            ),
                            SizedBox(width: 6),
                            Text(
                              lang.appLocale.languageCode == 'ar' ? 'استلام' : 'Pickup',
                              style: TextStyle(
                                fontSize: 13,
                                color: _isPickup ? Colors.white : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ✅ زر موقعي
          Positioned(
            bottom: 100,
            right: 20,
            child: FloatingActionButton(
              onPressed: _isLocating ? null : _getUserLocation,
              backgroundColor: Colors.white,
              child: _isLocating
                  ? Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        color: primaryColor,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(Icons.my_location, color: primaryColor),
            ),
          ),

          // زر التأكيد
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _onConfirmPressed,
              child: _isLoading
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text(
                      _isPickup
                          ? (lang.appLocale.languageCode == 'ar'
                              ? 'تأكيد الاستلام وحساب السعر'
                              : 'Confirm Pickup')
                          : (lang.appLocale.languageCode == 'ar'
                              ? 'تأكيد الموقع وحساب السعر'
                              : 'Confirm Location'),
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 5,
              ),
            ),
          ),
        ],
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
  final ValueChanged<String?> onTimeSlotChanged;
  final ValueChanged<double> onCouponDiscountChanged;
  final ValueChanged<String?> onCouponCodeChanged;
  final Function(double, String, List<String>) onConfirmPayment;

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
  
  Set<int> _selectedWeekDays = {6, 7, 1, 2, 3, 4};

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = widget.selectedTimeSlot;
    _localDiscountAmount = widget.discountAmount;
    _localAppliedCouponCode = widget.appliedCouponCode;
  }

  List<String> _generateDatesFromWeekDays() {
    List<String> dates = [];
    DateTime current = DateTime.now().add(Duration(days: 1));
    int count = 0;
    int safetyCounter = 0;
    
    while (count < widget.durationDays && safetyCounter < (widget.durationDays * 4)) {
       if (current.weekday != DateTime.friday) {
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

  Future<void> _applyCoupon() async {
    if (widget.couponController.text.isEmpty) return;
    setState(() { _isApplyingCoupon = true; _couponMessage = ''; });
    try {
      final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
      double basePrice = filterProvider.totalPrice;
      double deliveryPrice = widget.deliveryPrice ?? 0;
      double totalForCoupon = basePrice + deliveryPrice;
      final url = Uri.parse('${AppConstants.apiUrl}/coupons/validate');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: json.encode({'code': widget.couponController.text, 'total_amount': totalForCoupon}),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        double discount = double.parse(data['data']['discount_amount'].toString());
        String code = data['data']['code'];
        setState(() { _localDiscountAmount = discount; _localAppliedCouponCode = code; _couponMessage = 'تم الخصم بنجاح! 🎉'; _couponMessageColor = Colors.green; });
        widget.onCouponDiscountChanged(discount);
        widget.onCouponCodeChanged(code);
      } else {
        setState(() { _localDiscountAmount = 0.0; _localAppliedCouponCode = null; _couponMessage = data['message'] ?? 'الكوبون غير صالح ❌'; _couponMessageColor = Colors.red; });
        widget.onCouponDiscountChanged(0.0);
        widget.onCouponCodeChanged(null);
      }
    } catch (e) { setState(() { _couponMessage = 'خطأ في الاتصال'; _couponMessageColor = Colors.red; }); } 
    finally { setState(() { _isApplyingCoupon = false; }); }
  }
  
  Widget _buildPriceRow(String label, String value, {bool isTotal = false, Color? color}) {
    return Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: TextStyle(fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, color: color ?? Colors.black)), Text(value, style: TextStyle(fontSize: isTotal ? 18 : 14, fontWeight: FontWeight.bold, color: color ?? (isTotal ? Color(0xFF67BD5A) : Colors.black)))]));
  }

  Widget _buildDayCheckbox(String label, int weekDay, bool isAr) {
     return FilterChip(
       label: Text(label),
       selected: _selectedWeekDays.contains(weekDay),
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
       labelStyle: TextStyle(color: _selectedWeekDays.contains(weekDay) ? primaryColor : Colors.black87, fontWeight: FontWeight.bold),
       backgroundColor: Colors.grey[100],
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: _selectedWeekDays.contains(weekDay) ? primaryColor : Colors.transparent)),
     );
  }

  @override
  Widget build(BuildContext context) {
    final filterProvider = Provider.of<SubscriptionFilterProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    bool isAr = lang.appLocale.languageCode == 'ar';

    double basePrice = filterProvider.totalPrice;
    double deliveryPrice = widget.deliveryPrice ?? 0;
    double originalTotal = basePrice + deliveryPrice;
    double finalTotal = (originalTotal - _localDiscountAmount) < 0 ? 0 : (originalTotal - _localDiscountAmount);
    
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
              Text(isAr ? 'تأكيد الاشتراك' : 'Confirm Subscription', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF67BD5A))), 
              Divider(),
              _buildPriceRow(isAr ? 'سعر الباقة' : 'Package Price', '${basePrice.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}'),
              if (widget.isPickup) _buildPriceRow(isAr ? 'طريقة الاستلام' : 'Method', isAr ? 'استلام من الفرع' : 'Pickup', color: Colors.blue) else _buildPriceRow(isAr ? 'المسافة' : 'Distance', widget.distanceText ?? '--'),
              _buildPriceRow(widget.isPickup ? (isAr ? 'رسوم التوصيل' : 'Delivery Fee') : (isAr ? 'سعر التوصيل' : 'Delivery Price'), widget.isPickup ? (isAr ? 'مجاناً' : 'Free') : '${deliveryPrice.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}', color: widget.isPickup ? Colors.green : null),
              if (_localDiscountAmount > 0) _buildPriceRow(isAr ? 'الخصم' : 'Discount', '- ${_localDiscountAmount.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}', color: Colors.red),
              SizedBox(height: 10), 
              Divider(), 
              _buildPriceRow(isAr ? 'الإجمالي النهائي' : 'Total', '${finalTotal.toStringAsFixed(0)} ${isAr ? "ر.س" : "SAR"}', isTotal: true),
              SizedBox(height: 20), 
              
              Text(isAr ? 'وقت التوصيل / الاستلام:' : 'Time:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
                    items: widget.timeSlots.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(), 
                    onChanged: null
                  )
                )
              ), 
              Text(
                isAr ? 'قم بالتواصل مع المندوب لتحديد الموعد الدقيق' : 'contact your driver for exact time', 
                style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold)
              ),
              
              SizedBox(height: 20),

              if (!widget.isPickup) ...[
                Text(
                  isAr ? 'أيام التوصيل (لا يوجد توصيل يوم الجمعة):' : ' Delivery Days (friday off):', 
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
                  isAr ? '* سيتم تكرار الجدول حتى انتهاء مدة الاشتراك' : '* Schedule repeats until subscription ends', 
                  style: TextStyle(fontSize: 11, color: Colors.grey)
                ),
                SizedBox(height: 15),
              ],

              SizedBox(height: 15), 
              Text(isAr ? 'كود الخصم:' : 'Promo Code:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: widget.couponController, 
                      decoration: InputDecoration(
                        hintText: isAr ? 'أدخل الكود' : 'Enter Code', 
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
                      : Text(isAr ? 'تطبيق' : 'Apply'), 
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
                    if (_selectedWeekDays.isEmpty && !widget.isPickup) {
                         setState(() { 
                           _couponMessage = isAr ? 'الرجاء اختيار يوم واحد على الأقل' : 'Select at least one day'; 
                           _couponMessageColor = Colors.orange; 
                         });
                         return;
                    }
                    List<String> finalDates = _generateDatesFromWeekDays();
                    widget.onConfirmPayment(finalTotal, _selectedTimeSlot!, finalDates); 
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
              )
            ]
          )
        )
      )
    );
  }
}