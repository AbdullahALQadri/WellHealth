import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/address_provider.dart';
import '../providers/subscription_provider.dart';
import '../models/address_model.dart'; // سنحتاج موديل العنوان
import '../providers/subscription_filter_provider.dart';
import '../providers/subscription_details_provider.dart';

// استيراد الألوان الثابتة
const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);

class SubscriptionOptionsScreen extends StatefulWidget {
  final Map<String, dynamic> plan; // استقبال الخطة المختارة

  const SubscriptionOptionsScreen({Key? key, required this.plan}) : super(key: key);

  @override
  _SubscriptionOptionsScreenState createState() => _SubscriptionOptionsScreenState();
}

class _SubscriptionOptionsScreenState extends State<SubscriptionOptionsScreen> {
  int? _selectedPackageId;
  Address? _selectedAddress; // استخدام موديل Address هنا أفضل من ID
  final _couponController = TextEditingController();

  bool _isDataLoaded = false;
  String? _authToken;

  @override
  void initState() {
    super.initState();
    // جلب البيانات الأولية (الباقات والعناوين)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SubscriptionFilterProvider>(context, listen: false).clearFilters();
       Provider.of<SubscriptionDetailsProvider>(context, listen: false).clearData(); // تنظيف الوجبات المختارة أيضاً
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    _authToken = authProvider.token;
    
    if (_authToken == null) {
      // يجب ألا يحدث هذا إذا كانت الشاشة محمية
      print("خطأ: لا يوجد توكن!");
      return;
    }

    // جلب الباقات والعناوين في نفس الوقت
    await Future.wait([
      Provider.of<SubscriptionProvider>(context, listen: false).getPackages(_authToken!),
      Provider.of<AddressProvider>(context, listen: false).fetchAddresses(_authToken!),
    ]);
    
    if (mounted) {
      setState(() {
        _isDataLoaded = true;
      });
    }
  }
  
  // دالة لاستدعاء حساب السعر
  void _triggerPriceCalculation() {
    if (_selectedPackageId != null && _selectedAddress != null && _authToken != null) {
      Provider.of<SubscriptionProvider>(context, listen: false).calculatePrice(
        _authToken!,
        _selectedPackageId!,
        _selectedAddress!.id,
      );
    } else {
      // تصفير السعر إذا لم تكتمل الخيارات
       Provider.of<SubscriptionProvider>(context, listen: false).clearCalculatedPrice();
    }
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final planName = widget.plan['name'] ?? 'الخطة المختارة';
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text('إكمال الاشتراك', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: secondaryColor,
        centerTitle: true,
      ),
      backgroundColor: Color(0xFFF8F9FA),
      body: !_isDataLoaded
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : ListView(
              padding: EdgeInsets.all(16.0),
              children: [
                _buildSectionTitle(Icons.receipt_long_rounded, '1. الخطة المختارة'),
                _buildPlanSummaryCard(planName),
                SizedBox(height: 20),

                _buildSectionTitle(Icons.inventory_2_outlined, '2. اختر الباقة'),
                _buildPackagesList(),
                SizedBox(height: 20),

                _buildSectionTitle(Icons.location_on_outlined, '3. اختر عنوان التوصيل'),
                _buildAddressDropdown(),
                SizedBox(height: 20),
                
                _buildSectionTitle(Icons.discount_outlined, '4. لديك كوبون؟'),
                _buildCouponField(),
                SizedBox(height: 20),

                _buildSectionTitle(Icons.monetization_on_outlined, '5. ملخص السعر'),
                _buildPriceSummary(),
              ],
            ),
      // --- زر الدفع السفلي ---
      bottomNavigationBar: _buildPaymentButton(),
    );
  }

  // --- وجت لبناء العناوين الفرعية ---
  Widget _buildSectionTitle(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, color: secondaryColor, size: 20),
          SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: secondaryColor)),
        ],
      ),
    );
  }

  // --- وجت لعرض ملخص الخطة ---
  Widget _buildPlanSummaryCard(String planName) {
    return Card(
      elevation: 1,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        leading: CircleAvatar(
          backgroundColor: primaryColor.withOpacity(0.1),
          child: Icon(Icons.restaurant_menu_sharp, color: primaryColor, size: 22),
        ),
        title: Text('الخطة', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
        subtitle: Text(planName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
      ),
    );
  }
  
  // --- وجت لعرض قائمة الباقات ---
  Widget _buildPackagesList() {
    return Consumer<SubscriptionProvider>(
      builder: (context, provider, child) {
        if (provider.isLoadingPackages) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }
        if (provider.packages.isEmpty) {
          return Text('لا توجد باقات متاحة لهذه الخطة حالياً.');
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!)
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: provider.packages.length,
            itemBuilder: (context, index) {
              final package = provider.packages[index];
              final packageId = package['id']; // تأكد من أن ID هو integer
              final price = double.tryParse(package['price']?.toString() ?? '0')?.toStringAsFixed(0) ?? '0';

              return RadioListTile<int>(
                title: Text(package['name'] ?? 'باقة', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${package['duration_in_days']} يوم - $price ر.س (سعر أساسي)', style: TextStyle(color: Colors.grey[600])),
                value: packageId,
                groupValue: _selectedPackageId,
                onChanged: (value) {
                  setState(() {
                    _selectedPackageId = value;
                  });
                  _triggerPriceCalculation(); // استدعاء حساب السعر
                },
                activeColor: primaryColor,
                controlAffinity: ListTileControlAffinity.trailing, // جعل الراديو على اليسار
              );
            },
            separatorBuilder: (context, index) => Divider(height: 1, indent: 16, endIndent: 16),
          ),
        );
      },
    );
  }

  // --- وجت لعرض قائمة العناوين المنسدلة ---
  Widget _buildAddressDropdown() {
    return Consumer<AddressProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }
        if (provider.addresses.isEmpty) {
          return Text('الرجاء إضافة عنوان أولاً من شاشة حسابي.');
        }

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!)
          ),
          child: DropdownButtonFormField<Address>(
            value: _selectedAddress,
            hint: Text('اختر عنوان التوصيل'),
            isExpanded: true,
            decoration: InputDecoration(
              enabledBorder: InputBorder.none, // إخفاء الخط السفلي
              focusedBorder: InputBorder.none,
            ),
            items: provider.addresses.map((address) {
              return DropdownMenuItem<Address>(
                value: address,
                child: Text(
                  '${address.name} - ${address.addressLine1.substring(0, (address.addressLine1.length > 20 ? 20 : address.addressLine1.length))}...', // عرض اسم وعنوان مختصر
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedAddress = value;
              });
               _triggerPriceCalculation(); // استدعاء حساب السعر
            },
            validator: (value) => value == null ? 'الرجاء اختيار عنوان' : null,
          ),
        );
      },
    );
  }
  
  // --- وجت لحقل الكوبون ---
  Widget _buildCouponField() {
    // إعادة استخدام نفس تصميم حقول النص
    return TextFormField(
      controller: _couponController,
      decoration: InputDecoration(
        hintText: 'ادخل كود الكوبون (اختياري)',
        prefixIcon: Icon(Icons.local_offer_outlined, color: primaryColor, size: 22),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 1.5)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        // زر لتطبيق الكوبون
        suffixIcon: TextButton(
          onPressed: () { 
            // TODO: برمجة منطق التحقق من الكوبون
            print('تطبيق الكوبون: ${_couponController.text}'); 
          },
          child: Text('تطبيق', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  // --- وجت لعرض ملخص السعر ---
  Widget _buildPriceSummary() {
    return Consumer<SubscriptionProvider>(
      builder: (context, provider, child) {
        if (provider.isCalculatingPrice) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }
        if (provider.calculatedPrice == null) {
          return Card(
             elevation: 0,
             color: Colors.grey[100],
             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
             child: Padding(
               padding: const EdgeInsets.all(16.0),
               child: Center(child: Text('الرجاء اختيار الباقة وعنوان التوصيل لحساب السعر', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[700]))),
             ),
          );
        }

        // جلب الأسعار
        final basePrice = provider.calculatedPrice!['base_price']?.toString() ?? '0';
        final deliveryFee = provider.calculatedPrice!['delivery_fee']?.toString() ?? '0';
        final totalPrice = provider.calculatedPrice!['total_price']?.toString() ?? '0';
        
        return Card(
           elevation: 1,
           shadowColor: Colors.grey.withOpacity(0.1),
           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
           child: Padding(
             padding: const EdgeInsets.all(16.0),
             child: Column(
               children: [
                 _buildPriceRow('السعر الأساسي للباقة:', '$basePrice ر.س'),
                 Divider(height: 20, color: Colors.grey[200]),
                 _buildPriceRow('رسوم توصيل الاشتراك:', '$deliveryFee ر.س'),
                 Divider(height: 20, color: Colors.grey[200]),
                 // يمكنك إضافة سطر للخصم (الكوبون) هنا لاحقاً
                 _buildPriceRow('الإجمالي المطلوب:', '$totalPrice ر.س', isTotal: true),
               ],
             ),
           ),
        );
      },
    );
  }

  // وجت مساعد لعرض سطر في ملخص السعر
  Widget _buildPriceRow(String label, String value, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(
          fontSize: isTotal ? 17 : 15, 
          fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
          color: isTotal ? secondaryColor : Colors.grey[700],
        )),
        Text(value, style: TextStyle(
          fontSize: isTotal ? 18 : 16, 
          fontWeight: FontWeight.bold,
          color: isTotal ? primaryColor : secondaryColor,
        )),
      ],
    );
  }
  
  // --- وجت لزر الدفع السفلي ---
  Widget _buildPaymentButton() {
     return Consumer<SubscriptionProvider>( // اجعل الزر يعتمد على حالة السعر
       builder: (context, provider, child) {
         // تفعيل الزر فقط إذا تم حساب السعر
         final bool isEnabled = provider.calculatedPrice != null && !provider.isCalculatingPrice;

         return Container(
           height: 90,
           padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
           decoration: BoxDecoration(
             color: Colors.white,
             boxShadow: [ BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 10, offset: Offset(0, -5)) ],
             borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
           ),
           child: ElevatedButton(
             // تعطيل الزر إذا لم يتم حساب السعر
             onPressed: isEnabled ? () {
               // !! الخطوة القادمة: الربط مع Click Pay / Tabi / Tamara !!
               print('الانتقال للدفع بالمبلغ: ${provider.calculatedPrice!['total_price']}');
               ScaffoldMessenger.of(context).showSnackBar(
                 SnackBar(content: Text('قريباً... جاري انتظار مفاتيح API الخاصة بالدفع.')),
               );
             } : null, // <-- null لتعطيل الزر
             child: Text(
               'الانتقال للدفع',
               style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
             ),
             style: ElevatedButton.styleFrom(
               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
               minimumSize: Size(double.infinity, 50),
               // تغيير لون الزر عند تعطيله
               backgroundColor: isEnabled ? primaryColor : Colors.grey[400],
             ),
           ),
         );
       },
     );
  }

}