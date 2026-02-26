import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../services/auth_service.dart'; 
import '../../utils/constants.dart';
import '../../providers/language_provider.dart'; // أضف هذا
import 'package:provider/provider.dart'; // أضف هذا

class EditSubscriptionMealsScreen extends StatefulWidget {
  final int subscriptionId;

  const EditSubscriptionMealsScreen({Key? key, required this.subscriptionId}) : super(key: key);

  @override
  _EditSubscriptionMealsScreenState createState() => _EditSubscriptionMealsScreenState();
}

class _EditSubscriptionMealsScreenState extends State<EditSubscriptionMealsScreen> {
  bool _isLoading = true;
  List<dynamic> _days = [];
  List<dynamic> _availableMeals = [];
  late LanguageProvider _lang; // أضف هذا

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lang = Provider.of<LanguageProvider>(context, listen: false); // أضف هذا
      _fetchDays();
    });
  }

  Future<void> _fetchDays() async {
    final token = await AuthService.getToken(); 
    
    final url = Uri.parse('${AppConstants.apiUrl}/subscriptions/${widget.subscriptionId}/days'); 

    try {
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          setState(() {
            _days = data['days'];
            _availableMeals = data['available_meals'];
            _isLoading = false;
          });
        }
      } else {
        setState(() => _isLoading = false);
        print('${_lang.getText('fetch_days_error')}: ${response.body}');
      }
    } catch (e) {
      print("${_lang.getText('error')}: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _changeMeal(int orderId, String currentMeal) async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Text(_lang.getText('choose_alternative_meal'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: _availableMeals.length,
                  itemBuilder: (ctx, index) {
                    final meal = _availableMeals[index];
                    return ListTile(
                      leading: Icon(Icons.restaurant_menu, color: Colors.green),
                      title: Text(meal['name']),
                      trailing: meal['name'] == currentMeal ? Icon(Icons.check, color: Colors.green) : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        _submitMealChange(orderId, meal['name']);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitMealChange(int orderId, String newMealName) async {
    setState(() => _isLoading = true);
    final token = await AuthService.getToken();
    final url = Uri.parse('${AppConstants.apiUrl}/subscriptions/update-meal');

    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'order_id': orderId,
          'new_meal_name': newMealName,
        }),
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success']) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message']), backgroundColor: Colors.green));
        _fetchDays(); // تحديث القائمة
      } else {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? _lang.getText('error_occurred')), backgroundColor: Colors.red));
         setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.getText('edit_meals_title')),
        backgroundColor: Color(0xFF67BD5A),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _days.isEmpty 
            ? Center(child: Text(lang.getText('no_scheduled_meals')))
          : ListView.builder(
              padding: EdgeInsets.all(10),
              itemCount: _days.length,
              itemBuilder: (ctx, index) {
                final day = _days[index];
                final isEditable = day['is_editable'];

                return Card(
                  color: isEditable ? Colors.white : Colors.grey[200],
                  margin: EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isEditable ? Colors.green : Colors.grey,
                     child: Icon(isEditable ? Icons.edit : Icons.lock, color: Colors.white),
                    ),
                    title: Text("${day['day_name']} (${day['date']})"),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${lang.getText('current_meal')}: ${day['current_meal']}", style: TextStyle(fontWeight: FontWeight.bold)),
                        if (!isEditable)
                          Text(day['reason'] ?? '', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ],
                    ),
                    trailing: isEditable
                        ? Icon(Icons.arrow_forward_ios, size: 16)
                        : Icon(Icons.lock, size: 16, color: Colors.grey),
                    onTap: isEditable
                        ? () => _changeMeal(day['order_id'], day['current_meal'])
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(lang.getText('cannot_edit_message'))),
                            );
                          },
                  ),
                );
              },
            ),
    );
  }
}