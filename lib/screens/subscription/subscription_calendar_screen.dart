import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/subscription_filter_provider.dart';
import '../../providers/subscription_details_provider.dart';
import '../../providers/language_provider.dart'; // أضف هذا
import 'meal_selection_screen.dart';
import 'subscription_location_screen.dart';

// الألوان
const Color primaryColor = Color(0xFF67BD5A);
const Color primaryDark = Color(0xFF4CAF50);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class SubscriptionCalendarScreen extends StatefulWidget {
  @override
  _SubscriptionCalendarScreenState createState() => _SubscriptionCalendarScreenState();
}

class _SubscriptionCalendarScreenState extends State<SubscriptionCalendarScreen> {
  List<DateTime> _days = [];
  int _requiredMeals = 0;
  int _requiredSnacks = 0;
  int _duration = 0;
  late LanguageProvider _lang; // أضف هذا

  @override
  void initState() {
    super.initState();
    
    final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);
    _lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا
    
    _duration = filterProvider.selectedDurationDays ?? 24; 
    _requiredMeals = filterProvider.selectedMealsCount ?? 0;
    _requiredSnacks = filterProvider.selectedSnacksCount ?? 0; 

    DateTime startDate = DateTime.now().add(Duration(days: 1));
    for (int i = 0; i < _duration; i++) {
      _days.add(startDate.add(Duration(days: i)));
    }
  }

  void _navigateToMealSelection(DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MealSelectionScreen(selectedDate: date),
      ),
    ).then((_) {
      setState(() {}); 
    });
  }

  void _navigateToLocationScreen() {
    final filterProvider = Provider.of<SubscriptionFilterProvider>(context, listen: false);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SubscriptionLocationScreen(
          planId: filterProvider.selectedPlanId ?? 0, 
          packageId: filterProvider.selectedPackageId ?? 1,
          durationDays: _duration,
        ),
      ),
    );
  }
  
  Widget _buildTotalPriceSection(LanguageProvider lang) {
    return Consumer<SubscriptionFilterProvider>(
      builder: (context, filterProvider, child) {
        double basePrice = filterProvider.totalPrice;
        
        return Container(
          padding: EdgeInsets.all(16),
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${lang.getText('base_price')}', style: TextStyle(fontSize: 14)),
                  Text('${basePrice.toStringAsFixed(0)} ${lang.getText('sar')}', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${lang.getText('delivery_fee')}:', style: TextStyle(fontSize: 14)),
                  Text(lang.getText('delivery_price_later'), style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    
    return Consumer<SubscriptionDetailsProvider>(
      builder: (context, detailsProvider, child) {
        
        int completedDays = 0;

        for (var date in _days) {
          final dayKey = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch;
          
          if (detailsProvider.selectedDailyMeals.containsKey(dayKey)) {
             final dailyMeals = detailsProvider.selectedDailyMeals[dayKey]!;
             if (dailyMeals.isDayComplete(_requiredMeals, _requiredSnacks)) {
               completedDays++;
             }
          }
        }
        
        double progress = _days.isEmpty ? 0 : completedDays / _days.length;
        bool isAllCompleted = completedDays == _days.length;

        return Scaffold(
          appBar: AppBar(
            title: Text('${lang.getText('meal_schedule')} (${_days.length} ${lang.getText('days')})', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            foregroundColor: secondaryColor,
            centerTitle: true,
            elevation: 0.5,
          ),
          backgroundColor: backgroundColor,
          body: Column(
            children: [
              Container(
                padding: EdgeInsets.all(16),
                color: Colors.white,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${lang.getText('selected_days')} $completedDays ${lang.getText('from')} ${_days.length} ${lang.getText('days')}', style: TextStyle(fontWeight: FontWeight.w600)),
                        Text('${(progress * 100).toInt()}%', style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
                      ],
                    ),
                    SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey[200],
                      color: primaryColor,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),

              _buildTotalPriceSection(lang),

              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.all(12),
                  itemCount: _days.length,
                  itemBuilder: (context, index) {
                    final date = _days[index];
                    final dayKey = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch;
                    
                    bool isCompleted = false;
                    if (detailsProvider.selectedDailyMeals.containsKey(dayKey)) {
                      isCompleted = detailsProvider.selectedDailyMeals[dayKey]!.isDayComplete(_requiredMeals, _requiredSnacks);
                    }

                    return Card(
                      elevation: isCompleted ? 1 : 3, 
                      color: isCompleted ? Colors.white : Colors.grey[50],
                      margin: EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: isCompleted ? BorderSide(color: primaryColor, width: 1.5) : BorderSide.none,
                      ),
                      child: ListTile(
                        onTap: () => _navigateToMealSelection(date),
                        leading: CircleAvatar(
                          backgroundColor: isCompleted ? primaryColor : Colors.grey[300],
                          child: isCompleted 
                              ? Icon(Icons.check, color: Colors.white)
                              : Text('${index + 1}', style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold)),
                        ),
                        title: Text(
                          '${lang.getText('day_number')} ${index + 1}',
                          style: TextStyle(fontWeight: FontWeight.bold, color: isCompleted ? primaryColor : Colors.black),
                        ),
                        subtitle: Text(
                          DateFormat('EEEE, d MMMM', lang.appLocale.languageCode).format(date),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),

              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
                ),
                child: ElevatedButton(
                  onPressed: isAllCompleted 
                      ? _navigateToLocationScreen 
                      : () {
                          int remaining = _days.length - completedDays;
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${lang.getText('complete_all_days')} $remaining ${lang.getText('remaining')}'),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        },
                  child: Text(lang.getText('confirm_and_go')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isAllCompleted ? primaryDark : Colors.grey,
                    foregroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}