import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // أضف هذا
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/constants.dart';
import '../../providers/language_provider.dart'; // أضف هذا
import 'subscription_filter_screen.dart'; 

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);
const Color backgroundColor = Color(0xFFF8F9FA);

class PlanSelectionScreen extends StatefulWidget {
  static const routeName = '/plan-selection';

  @override
  _PlanSelectionScreenState createState() => _PlanSelectionScreenState();
}

class _PlanSelectionScreenState extends State<PlanSelectionScreen> {
  bool _isLoading = true;
  List<dynamic> _plans = [];
  String? _error;

  final String _apiUrl = '${AppConstants.apiUrl}/plans'; 

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  Future<void> _fetchPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await http.get(
        Uri.parse(_apiUrl), 
        headers: {'Accept': 'application/json'}
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['success'] == true) {
          setState(() {
            if (data['data'] != null) {
                _plans = data['data'];
            } else {
                _plans = [];
            }
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = '${Provider.of<LanguageProvider>(context, listen: false).getText('fetch_data_error')}: ${data['message'] ?? Provider.of<LanguageProvider>(context, listen: false).getText('unknown_error')}';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _error = '${Provider.of<LanguageProvider>(context, listen: false).getText('server_error')}: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Plan Fetch Error: $e");
      setState(() {
        _error = Provider.of<LanguageProvider>(context, listen: false).getText('connection_error');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.getText('choose_plan'), style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: secondaryColor,
        elevation: 0.5,
      ),
      backgroundColor: backgroundColor,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 60, color: Colors.redAccent),
                        SizedBox(height: 10),
                        Text(lang.getText('fetch_error'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 5),
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[700])),
                        SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _fetchPlans, 
                          icon: Icon(Icons.refresh),
                          label: Text(lang.getText('retry')),
                          style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white),
                        )
                      ],
                    ),
                  ),
                )
              : _plans.isEmpty 
                  ? Center(child: Text(lang.getText('no_plans_available')))
                  : ListView.builder(
                      padding: EdgeInsets.all(20),
                      itemCount: _plans.length,
                      itemBuilder: (ctx, index) {
                        final plan = _plans[index];
                        return _buildPlanCard(plan, lang);
                      },
                    ),
    );
  }

  Widget _buildPlanCard(dynamic plan, LanguageProvider lang) {
    final String name = plan['name'] ?? lang.getText('package');
    final String description = plan['description'] ?? '';
    String? imageUrl = plan['image_url'];

    if (imageUrl != null && !imageUrl.startsWith('http')) {
        String cleanPath = imageUrl.replaceAll('public/', '');
        
        if (!cleanPath.startsWith('storage/')) {
             cleanPath = 'storage/$cleanPath';
        }
        
        imageUrl = '${AppConstants.baseUrl}/$cleanPath';
    }

    return Card(
      elevation: 4,
      margin: EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SubscriptionFilterScreen(
                plan: plan, 
              ),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                color: primaryColor.withOpacity(0.1),
              ),
              child: (imageUrl != null)
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(child: Icon(Icons.restaurant_menu, size: 50, color: primaryColor));
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(child: CircularProgressIndicator(color: primaryColor));
                      },
                    )
                  : Center(child: Icon(Icons.restaurant_menu, size: 60, color: primaryColor)),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: secondaryColor,
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                      SizedBox(height: 8),
                      Text(
                        description,
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}