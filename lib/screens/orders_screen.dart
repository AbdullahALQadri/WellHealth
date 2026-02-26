import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';

// Premium Color Palette
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color primaryLight = Color(0xFFE8F5E8);
const Color secondaryColor = Color(0xFF1E293B);
const Color accentColor = Color(0xFFFF6B6B);
const Color backgroundColor = Color(0xFFF8FAFC);
const Color surfaceColor = Colors.white;
const Color textPrimary = Color(0xFF0F172A);
const Color textSecondary = Color(0xFF475569);
const Color textLight = Color(0xFF94A3B8);

class OrdersScreen extends StatefulWidget {
  static const routeName = '/orders';

  @override
  _OrdersScreenState createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  List<String> _filterOptions = [];
  String _selectedFilter = '';

  // دالة مساعدة لترجمة حالة الطلب وتلوينها
  Map<String, dynamic> _getStatusInfo(String status, LanguageProvider lang) {
    switch (status) {
      case 'pending_preparation':
        return {
          'text': lang.getText('waiting_preparation'), 
          'color': Color(0xFFFFA726),
          'icon': Icons.access_time_rounded,
        };
      case 'preparing':
        return {
          'text': lang.getText('preparing'), 
          'color': Color(0xFF42A5F5),
          'icon': Icons.restaurant_rounded,
        };
      case 'ready_for_pickup':
        return {
          'text': lang.getText('ready_for_pickup'), 
          'color': Color(0xFF7E57C2),
          'icon': Icons.local_shipping_rounded,
        };
      case 'out_for_delivery':
        return {
          'text': lang.getText('out_for_delivery'), 
          'color': Color(0xFFAB47BC),
          'icon': Icons.delivery_dining_rounded,
        };
      case 'delivered':
        return {
          'text': lang.getText('delivered'), 
          'color': primaryColor,
          'icon': Icons.check_circle_rounded,
        };
      case 'canceled':
        return {
          'text': lang.getText('canceled'), 
          'color': Color(0xFFEF5350),
          'icon': Icons.cancel_rounded,
        };
      default:
        return {
          'text': status, 
          'color': textLight,
          'icon': Icons.help_rounded,
        };
    }
  }

  List<OrderItem> _getFilteredOrders(List<OrderItem> orders) {
    if (_selectedFilter == _filterOptions[0]) return orders;
    
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    switch (_selectedFilter) {
      case 'قيد التجهيز':
      case 'In Preparation':
        return orders.where((order) => 
          order.status == 'pending_preparation' || order.status == 'preparing').toList();
      case 'جاري التوصيل':
      case 'In Delivery':
        return orders.where((order) => 
          order.status == 'ready_for_pickup' || order.status == 'out_for_delivery').toList();
      case 'مكتمل':
      case 'Completed':
        return orders.where((order) => order.status == 'delivered').toList();
      case 'ملغي':
      case 'Canceled':
        return orders.where((order) => order.status == 'canceled').toList();
      default:
        return orders;
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadOrders();
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(Duration(milliseconds: 200), () {
      if (mounted) _controller.forward();
    });
  }

  void _loadOrders() {
    Future.delayed(Duration.zero).then((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if(auth.token != null) {
        Provider.of<OrderProvider>(context, listen: false).fetchOrders(auth.token!);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final orderData = Provider.of<OrderProvider>(context);
    
    // تحديث قائمة التصفية بناءً على اللغة
    if (_filterOptions.isEmpty || _selectedFilter.isEmpty) {
      _filterOptions = [
        lang.getText('all'),
        lang.getText('in_preparation'),
        lang.getText('in_delivery'),
        lang.getText('completed'),
        lang.getText('canceled'),
      ];
      _selectedFilter = _filterOptions[0];
    }
    
    final filteredOrders = _getFilteredOrders(orderData.orders);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Column(
            children: [
              // Premium App Bar
              _buildAppBar(orderData.orders.length, lang),
              
              // Filter Section
              _buildFilterSection(lang),
              
              // Orders Content
              Expanded(
                child: orderData.orders.isEmpty
                    ? _buildEmptyState(lang)
                    : filteredOrders.isEmpty
                        ? _buildNoResultsState(lang)
                        : _buildOrdersList(filteredOrders, lang),
              ),
            ],
          );
        },
      ),
    );
  }

  // ========== PREMIUM APP BAR ==========
  Widget _buildAppBar(int ordersCount, LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16, 
        left: 20, 
        right: 20, 
        bottom: 16
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            // ✅✅ التعديل هنا: العودة للصفحة الرئيسية إجبارياً ✅✅
            onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: backgroundColor,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back_ios_rounded, size: 18, color: textPrimary),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.getText('my_orders'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '$ordersCount ${lang.getText('orders_count')}',
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.shopping_bag_rounded, color: primaryColor, size: 20),
          ),
        ],
      ),
    );
  }

  // ========== FILTER SECTION ==========
  Widget _buildFilterSection(LanguageProvider lang) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      color: surfaceColor,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filterOptions.map((filter) {
            final isSelected = _selectedFilter == filter;
            return Padding(
              padding: EdgeInsets.only(left: 8),
              child: FilterChip(
                label: Text(
                  filter,
                  style: TextStyle(
                    color: isSelected ? Colors.white : textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
                backgroundColor: backgroundColor,
                selectedColor: primaryColor,
                checkmarkColor: Colors.white,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: isSelected ? primaryColor : Colors.grey[300]!,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ========== EMPTY STATE ==========
  Widget _buildEmptyState(LanguageProvider lang) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.shopping_bag_outlined, size: 50, color: primaryColor),
            ),
            SizedBox(height: 24),
            Text(
              lang.getText('no_orders'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 12),
            Text(
              lang.getText('no_orders_message'),
              style: TextStyle(
                fontSize: 15,
                color: textSecondary,
              ),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/main-layout', (route) => false),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(lang.getText('browse_meals')),
            ),
          ],
        ),
      ),
    );
  }

  // ========== NO RESULTS STATE ==========
  Widget _buildNoResultsState(LanguageProvider lang) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 70, color: textLight),
          SizedBox(height: 16),
          Text(
            lang.getText('no_matching_orders'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            lang.getText('try_changing_filter'),
            style: TextStyle(
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ========== ORDERS LIST ==========
  Widget _buildOrdersList(List<OrderItem> orders, LanguageProvider lang) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (ctx, index) {
          final order = orders[index];
          final statusInfo = _getStatusInfo(order.status, lang);
          
          final orderDate = order.createdAt ?? order.date;
          DateTime parsedDate;
          
          try {
            parsedDate = DateTime.parse(orderDate); 
          } catch (e) {
            parsedDate = DateTime.now();
          }

          return Container(
            margin: EdgeInsets.only(bottom: 12),
            child: Card(
              elevation: 4,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      // يمكن إضافة تفاصيل الطلب لاحقاً
                    },
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: statusInfo['color'].withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(statusInfo['icon'], color: statusInfo['color'], size: 18),
                                  ),
                                  SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${lang.getText('order_id')}${order.id}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: textPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        DateFormat('dd/MM/yyyy').format(parsedDate),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: statusInfo['color'].withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  statusInfo['text'],
                                  style: TextStyle(
                                    color: statusInfo['color'],
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          
                          // Order Details
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.getText('total'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  
                                  if (order.discountAmount != null && order.discountAmount! > 0)
                                    Text(
                                      '${((order.totalPrice ?? 0) + order.discountAmount!).toStringAsFixed(0)} ${lang.getText('sar')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  
                                  Text(
                                    '${(order.totalPrice ?? 0).toStringAsFixed(0)} ${lang.getText('sar')}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              if (order.deliveryFee != null && order.deliveryFee! > 0)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      lang.getText('delivery_fee'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      '${order.deliveryFee!.toStringAsFixed(0)} ${lang.getText('sar')}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: textLight,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}