import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/address_provider.dart';
import '../providers/order_provider.dart';
import '../providers/home_provider.dart';
import '../providers/language_provider.dart'; // أضف هذا
import '../screens/payment/payment_webview_screen.dart';
import '../utils/constants.dart';

class CheckoutScreen extends StatefulWidget {
  static const routeName = '/checkout';

  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  var _isLoading = false;
  int? _selectedAddressId;
  String _paymentMethod = 'cash';
  
  final TextEditingController _couponController = TextEditingController();
  late LanguageProvider _lang; // أضف هذا

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final isDeliveryEnabled = Provider.of<HomeProvider>(context, listen: false).isDeliveryEnabled;
      
      if (authProvider.token != null && isDeliveryEnabled) {
        Provider.of<AddressProvider>(context, listen: false).fetchAddresses(authProvider.token!);
      } else if (!isDeliveryEnabled) {
        setState(() {
          _selectedAddressId = 1; 
        });
      }
    });
  }
  
  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _handleCheckout() async {
    final isDeliveryEnabled = Provider.of<HomeProvider>(context, listen: false).isDeliveryEnabled;

    if (isDeliveryEnabled && _selectedAddressId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_lang.getText('select_address_message'))));
      return;
    }
    
    if (!isDeliveryEnabled && _selectedAddressId == null) {
        _selectedAddressId = 1; 
    }

    final cart = Provider.of<CartProvider>(context, listen: false);
    
    if (_paymentMethod == 'cash') {
      await _submitOrderToServer(
        paymentMethod: 'cash', 
        paymentStatus: 'pending' 
      );
    } else {
      await _processOnlinePayment(cart.totalAmount);
    }
  }

  Future<void> _submitOrderToServer({
    required String paymentMethod, 
    required String paymentStatus, 
    String? transactionId
  }) async {
    setState(() { _isLoading = true; });
    
    final cart = Provider.of<CartProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final url = Uri.parse('${AppConstants.apiUrl}/orders/create'); 

    try {
      final List<Map<String, dynamic>> cartItems = [];
      cart.items.forEach((key, cartItem) {
        cartItems.add({
          'id': key,
          'name': cartItem.name,
          'quantity': cartItem.quantity,
          'price': cartItem.price,
        });
      });

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${auth.token}',
        },
        body: json.encode({
          'address_id': _selectedAddressId,
          'total_price': cart.subTotal, 
          'delivery_fee': cart.deliveryFee, 
          'items': cartItems,
          'payment_method': paymentMethod, 
          'payment_status': paymentStatus, 
          'total_price': cart.totalAmount,
          'transaction_id': transactionId, 
          'coupon_id': cart.appliedCouponId,
          'discount_amount': cart.discountAmount
        }),
      );

      final responseData = json.decode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        cart.clearCart();
        _showSuccessDialog(responseData['order_id']);
      } else {
        throw Exception(responseData['message'] ?? _lang.getText('unknown_error'));
      }
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${_lang.getText('order_failed')}: $error')));
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  Future<void> _processOnlinePayment(double amount) async {
    setState(() { _isLoading = true; });
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);

      String? paymentUrl = await orderProvider.getPaymentUrl(
        authProvider.token!,
        amount,
        authProvider.user?.name ?? 'Client',
        authProvider.user?.email ?? 'email@test.com',
        authProvider.user?.phone ?? '0500000000',
      );

      if (paymentUrl != null) {
        final bool? paymentSuccess = await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (ctx) => PaymentWebViewScreen(paymentUrl: paymentUrl, totalAmount: amount),
          ),
        );

        if (paymentSuccess == true) {
          await _submitOrderToServer(
            paymentMethod: 'card', 
            paymentStatus: 'paid', 
            transactionId: 'ONLINE_PAYMENT_SUCCESS' 
          ); 
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_lang.getText('payment_cancelled')), backgroundColor: Colors.orange));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${_lang.getText('payment_error')}: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  void _showSuccessDialog(int orderId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_lang.getText('success')),
        content: Text('${_lang.getText('order_received')} #$orderId'),
        actions: [
          TextButton(
            child: Text(_lang.getText('ok')),
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false);
            },
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final addressProvider = Provider.of<AddressProvider>(context);
    final isDeliveryEnabled = Provider.of<HomeProvider>(context).isDeliveryEnabled;
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text(lang.getText('complete_order'))),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10), 
                    child: Text(lang.getText('delivery_address_title'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))
                  ),
                  
                  if (isDeliveryEnabled) ...[
                      addressProvider.isLoading 
                        ? Center(child: CircularProgressIndicator())
                        : addressProvider.addresses.isEmpty
                          ? Padding(
                              padding: EdgeInsets.all(15), 
                              child: Text(lang.getText('no_addresses_message'))
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              itemCount: addressProvider.addresses.length,
                              itemBuilder: (ctx, i) {
                                final address = addressProvider.addresses[i];
                                return RadioListTile(
                                  value: address.id, 
                                  groupValue: _selectedAddressId,
                                  title: Text(address.name),
                                  subtitle: Text('${address.city} - ${address.addressLine1}'), 
                                  activeColor: Color(0xFF67BD5A),
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedAddressId = val as int?;
                                    });

                                    if (address.latitude != null && address.longitude != null) {
                                      double lat = double.tryParse(address.latitude.toString()) ?? 0.0;
                                      double lng = double.tryParse(address.longitude.toString()) ?? 0.0;
                                      Provider.of<CartProvider>(context, listen: false).calculateDailyDeliveryFee(lat, lng);
                                    }
                                  },
                                );
                              },
                            ),
                  ] else ...[
                      Container(
                        width: double.infinity,
                        margin: EdgeInsets.all(15),
                        padding: EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orange.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.store_rounded, color: Colors.orange),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(lang.getText('delivery_disabled_title'), style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange[800])),
                                  Text(lang.getText('delivery_disabled_message'), style: TextStyle(fontSize: 12, color: Colors.orange[800])),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],

                  Divider(),
                  
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10), 
                    child: Text(lang.getText('coupon_title'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))
                  ),
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _couponController,
                            decoration: InputDecoration(
                              hintText: lang.getText('enter_coupon_hint'),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: () async {
                            if (_couponController.text.isEmpty) return;
                            
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.getText('checking_coupon')), duration: Duration(milliseconds: 500)));

                            try {
                              bool success = await Provider.of<CartProvider>(context, listen: false)
                                  .applyCoupon(_couponController.text);
                                  
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.getText('coupon_success')), backgroundColor: Colors.green));
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.getText('coupon_invalid')), backgroundColor: Colors.red));
                              }
                            } catch (e) {
                              String errorMsg = e.toString().replaceAll('Exception:', '');
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${lang.getText('error')}: $errorMsg'), backgroundColor: Colors.red));
                            }
                          },
                          child: Text(lang.getText('apply')),
                          style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF67BD5A), foregroundColor: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  if (cart.appliedCouponCode != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 16),
                          SizedBox(width: 5),
                          Text('${lang.getText('coupon_applied')}: ${cart.appliedCouponCode}', style: TextStyle(color: Colors.green)),
                          Spacer(),
                          TextButton(
                            onPressed: () {
                               Provider.of<CartProvider>(context, listen: false).removeCoupon();
                               _couponController.clear();
                            },
                            child: Text(lang.getText('remove'), style: TextStyle(color: Colors.red)),
                          )
                        ],
                      ),
                    ),

                  Divider(),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10), 
                    child: Text(lang.getText('payment_method_title'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))
                  ),
                  
                  RadioListTile(
                    value: 'cash',
                    groupValue: _paymentMethod,
                    title: Text(lang.getText('cash_payment')),
                    secondary: Icon(Icons.money),
                    activeColor: Color(0xFF67BD5A),
                    onChanged: (val) => setState(() => _paymentMethod = val.toString()),
                  ),
                  RadioListTile(
                    value: 'card',
                    groupValue: _paymentMethod,
                    title: Text(lang.getText('card_payment')),
                    secondary: Icon(Icons.credit_card),
                    activeColor: Color(0xFF67BD5A),
                    onChanged: (val) => setState(() => _paymentMethod = val.toString()),
                  ),

                  Card(
                    margin: EdgeInsets.all(15),
                    elevation: 2,
                    child: Padding(
                      padding: EdgeInsets.all(15),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.getText('subtotal'), style: TextStyle(color: Colors.grey[700])),
                              Text('${cart.subTotal.toStringAsFixed(2)} ${lang.getText('sar')}', style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          SizedBox(height: 5),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.getText('delivery'), style: TextStyle(color: Colors.grey[700])),
                              Text('${cart.deliveryFee.toStringAsFixed(2)} ${lang.getText('sar')}', style: TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          if (cart.discountAmount > 0)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.getText('discount'), style: TextStyle(color: Colors.red)),
                              Text('- ${cart.discountAmount.toStringAsFixed(2)} ${lang.getText('sar')}', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.getText('final_total'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text('${cart.totalAmount.toStringAsFixed(2)} ${lang.getText('sar')}', style: TextStyle(fontSize: 20, color: Color(0xFF67BD5A), fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          Container(
            padding: EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                child: _isLoading 
                    ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                    : Text(_paymentMethod == 'cash' 
                        ? lang.getText('confirm_cash_order') 
                        : '${lang.getText('pay_now')} (${cart.totalAmount.toStringAsFixed(2)} ${lang.getText('sar')})'),
                onPressed: (cart.totalAmount <= 0 || _isLoading || (isDeliveryEnabled && _selectedAddressId == null)) 
                    ? null 
                    : _handleCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF67BD5A),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}