import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/subscription_filter_provider.dart';
import '../../providers/subscription_details_provider.dart';
import '../../providers/language_provider.dart'; // أضف هذا
import 'subscription_calendar_screen.dart'; 

// تعريف الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class SubscriptionFilterScreen extends StatefulWidget {
  static const routeName = '/subscription-filter';
  
  final Map<String, dynamic> plan;

  const SubscriptionFilterScreen({Key? key, required this.plan}) : super(key: key);

  @override
  _SubscriptionFilterScreenState createState() => _SubscriptionFilterScreenState();
}

class _SubscriptionFilterScreenState extends State<SubscriptionFilterScreen> {
  late LanguageProvider _lang; // أضف هذا

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا
      final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
      final detailsProvider = Provider.of<SubscriptionDetailsProvider>(context, listen: false);
      
      filterProvider.clearFilters();
      detailsProvider.clearData();

      if (widget.plan['id'] != null) {
        filterProvider.setPlan(widget.plan['id'], widget.plan['name'] ?? _lang.getText('custom_plan'));
        filterProvider.checkPlanAvailability(widget.plan['id']);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filterProvider = Provider.of<SubscriptionFilterProvider>(context);
    _lang = Provider.of<LanguageProvider>(context, listen: false); // تأكيد الحصول على lang

    // تعريف قوائم الاختيارات باستخدام الترجمة
    final Map<int, String> durationOptions = {
      5: _lang.getText('days_option_5'),
      12: _lang.getText('days_option_12'),
      20: _lang.getText('days_option_20'),
      24: _lang.getText('days_option_24'),
    };

    final Map<int, String> mealsOptions = {
      1: _lang.getText('meals_option_1'),
      2: _lang.getText('meals_option_2'),
      3: _lang.getText('meals_option_3'),
      4: _lang.getText('meals_option_4'),
      5: _lang.getText('meals_option_5'),
    };

    final Map<int, String> snacksOptions = {
      0: _lang.getText('snacks_option_0'),
      1: _lang.getText('snacks_option_1'),
      2: _lang.getText('snacks_option_2'),
      3: _lang.getText('snacks_option_3'),
    };

    final Map<int, String> gramsOptions = {
      100: _lang.getText('grams_option_100'),
      150: _lang.getText('grams_option_150'),
      200: _lang.getText('grams_option_200'),
    };

    bool canSubmit = filterProvider.canSubmit && 
                     !filterProvider.isCalculatingPrice &&
                     filterProvider.totalPrice > 0;
                     
    if (filterProvider.hasSnacks && filterProvider.selectedSnacksCount == null) {
        canSubmit = false;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${_lang.getText('customize_plan')}: ${widget.plan['name']}', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: secondaryColor,
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              filterProvider.clearFilters();
            },
            child: Text(
              _lang.getText('reset_filters'),
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      body: filterProvider.isLoadingAvailability 
        ? Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
                CircularProgressIndicator(color: primaryColor),
                SizedBox(height: 10),
                Text(_lang.getText('checking_plan'))
            ],
          ))
        : SingleChildScrollView(
            padding: EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 1. اختيار عدد الأيام ---
                _buildSectionTitle(_lang.getText('choose_days')),
                SizedBox(height: 12),
                _buildOptionGrid(
                  options: durationOptions,
                  selectedValue: filterProvider.selectedDurationDays,
                  onSelected: (value) {
                    filterProvider.selectDuration(value as int);
                  },
                ),
                SizedBox(height: 24),

                // --- 2. اختيار عدد الوجبات ---
                _buildSectionTitle(_lang.getText('choose_meals')),
                SizedBox(height: 12),
                _buildOptionGrid(
                  options: mealsOptions,
                  selectedValue: filterProvider.selectedMealsCount,
                  onSelected: (value) {
                    filterProvider.selectMealsCount(value as int);
                  },
                ),
                SizedBox(height: 24),

                // ✅✅ 3. قسم السناكس (الذكي) ✅✅
                if (filterProvider.hasSnacks) ...[
                    _buildSectionTitle(_lang.getText('choose_snacks')),
                    SizedBox(height: 12),
                    _buildOptionGrid(
                      options: snacksOptions,
                      selectedValue: filterProvider.selectedSnacksCount,
                      onSelected: (value) {
                        filterProvider.selectSnacks(value as int);
                      },
                    ),
                    SizedBox(height: 24),
                ] else ...[
                    Container(
                      padding: EdgeInsets.all(12),
                      width: double.infinity,
                      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.orange),
                          SizedBox(width: 10),
                          Text(_lang.getText('no_snacks_message'), style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    SizedBox(height: 24),
                ],

                // --- 4. اختيار الكمية (غرام) ---
                _buildSectionTitle(_lang.getText('choose_grams')),
                SizedBox(height: 12),
                _buildOptionGrid(
                  options: gramsOptions,
                  selectedValue: filterProvider.selectedGrams,
                  onSelected: (value) {
                    filterProvider.selectGrams(value as int);
                  },
                ),
              ],
            ),
          ),

      bottomNavigationBar: Container( 
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, -5)),
          ]
        ),
        child: Column( 
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPriceDisplay(
              isLoading: filterProvider.isCalculatingPrice,
              price: filterProvider.totalPrice,
              error: filterProvider.priceError,
              lang: _lang,
            ),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: canSubmit ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SubscriptionCalendarScreen()),
                );
              } : null,
              child: Text(
                _lang.getText('proceed_to_meals'), 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey[300],
                minimumSize: Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: secondaryColor,
      ),
    );
  }

  Widget _buildOptionGrid({
    required Map<dynamic, String> options,
    required dynamic selectedValue,
    required Function(dynamic) onSelected,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, 
        childAspectRatio: 2.2, 
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final key = options.keys.elementAt(index);
        final text = options[key]!;
        final bool isSelected = (key == selectedValue);

        return Material(
          color: isSelected ? primaryDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          elevation: isSelected ? 3 : 1,
          shadowColor: isSelected ? primaryColor.withOpacity(0.5) : Colors.black12,
          child: InkWell(
            onTap: () => onSelected(key),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? Colors.transparent : Colors.grey[300]!,
                  width: 1.0,
                ),
              ),
              child: Center(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? Colors.white : secondaryColor,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPriceDisplay({required bool isLoading, required double price, String? error, required LanguageProvider lang}) {
    Widget content;
    
    if (isLoading) {
      content = SizedBox(
        height: 24, 
        width: 24,
        child: CircularProgressIndicator(color: primaryColor, strokeWidth: 3),
      );
    } else if (error != null) {
      content = Text(
        error,
        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 14),
        textAlign: TextAlign.right,
      );
    } else {
      content = Text(
        '${price.toStringAsFixed(0)} ${lang.getText('sar')}',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: primaryDark,
        ),
      );
    }
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            lang.getText('total_price_label'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: secondaryColor,
            ),
          ),
          AnimatedSwitcher( 
            duration: Duration(milliseconds: 300),
            child: content,
          ),
        ],
      ),
    );
  }
}