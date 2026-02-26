import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/language_provider.dart'; // أضف هذا السطر
import 'checkout_screen.dart';

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class CartScreen extends StatelessWidget {
  static const routeName = '/cart';

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.getText('cart_title'), style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: secondaryColor,
        centerTitle: true,
      ),
      backgroundColor: backgroundColor,
      body: cart.items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey[300]),
                  SizedBox(height: 20),
                  Text(
                    lang.getText('cart_empty'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[700]),
                  ),
                  SizedBox(height: 10),
                  Text(
                    lang.getText('add_meals_message'),
                    style: TextStyle(fontSize: 15, color: Colors.grey[500]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: cart.items.length,
              itemBuilder: (ctx, index) {
                final cartItem = cart.items.values.toList()[index];
                final productId = cart.items.keys.toList()[index];
                return _buildCartItemCard(context, cartItem, productId, lang);
              },
            ),
      bottomNavigationBar: _buildCheckoutSection(context, cart, lang),
    );
  }

  Widget _buildCartItemCard(BuildContext context, CartItem cartItem, String productId, LanguageProvider lang) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.food_bank_outlined, color: primaryColor, size: 30),
            ),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cartItem.name,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: secondaryColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8),
                  Text(
                    '${cartItem.price.toStringAsFixed(0)} ${lang.getText('sar')} ${lang.getText('per_item')}',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            _buildQuantityControl(context, cartItem, productId, lang),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityControl(BuildContext context, CartItem cartItem, String productId, LanguageProvider lang) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.remove_rounded, size: 18, color: secondaryColor),
            onPressed: () {
              cart.removeSingleItem(productId);
            },
            splashRadius: 18,
            padding: EdgeInsets.zero,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              cartItem.quantity.toString(),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: secondaryColor),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add_rounded, size: 18, color: primaryColor),
            onPressed: () {
              cart.addItem(productId, cartItem.name, cartItem.price);
            },
            splashRadius: 18,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutSection(BuildContext context, CartProvider cart, LanguageProvider lang) {
    if (cart.items.isEmpty) return SizedBox.shrink();

    return Container(
      height: 140,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${lang.getText('total_items')} (${cart.itemCount} ${lang.getText('meals_count')}):',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[700]),
              ),
              Text(
                '${cart.totalAmount.toStringAsFixed(0)} ${lang.getText('sar')}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
            ],
          ),
          SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushNamed(CheckoutScreen.routeName);
            },
            child: Text(
              lang.getText('proceed_to_payment'),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: Size(double.infinity, 50),
            ),
          ),
        ],
      ),
    );
  }
}