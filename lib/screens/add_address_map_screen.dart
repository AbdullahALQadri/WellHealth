import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:location/location.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/address_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';

const Color primaryColor = Color(0xFF67BD5A);
const Color secondaryColor = Color(0xFF37474F);

class AddAddressMapScreen extends StatefulWidget {
  static const routeName = '/add-address-map';

  @override
  _AddAddressMapScreenState createState() => _AddAddressMapScreenState();
}

class _AddAddressMapScreenState extends State<AddAddressMapScreen> {
  LatLng _pickedLocation = LatLng(24.774265, 46.738586);
  bool _isLoading = false;
  
  GoogleMapController? _mapController;
  bool _isLocating = false;
  bool _isSearching = false;
  
  // ✅ محرك البحث
  final TextEditingController _searchController = TextEditingController();
  final String _googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ✅ دالة البحث عن الأماكن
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
          
          if (_mapController != null) {
            await _mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(_pickedLocation, 16)
            );
          }
          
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

  Future<void> _getUserLocation() async {
    setState(() => _isLocating = true);
    Location location = new Location();

    bool _serviceEnabled;
    PermissionStatus _permissionGranted;
    LocationData _locationData;

    _serviceEnabled = await location.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await location.requestService();
      if (!_serviceEnabled) {
        setState(() => _isLocating = false);
        return;
      }
    }

    _permissionGranted = await location.hasPermission();
    if (_permissionGranted == PermissionStatus.denied) {
      _permissionGranted = await location.requestPermission();
      if (_permissionGranted != PermissionStatus.granted) {
        setState(() => _isLocating = false);
        return;
      }
    }

    _locationData = await location.getLocation();
    
    final newLocation = LatLng(_locationData.latitude!, _locationData.longitude!);
    
    setState(() {
      _pickedLocation = newLocation;
      _isLocating = false;
    });

    if (_mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(newLocation, 16));
    }
  }

  Future<void> _saveAddressDirectly() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final addressProvider = Provider.of<AddressProvider>(context, listen: false);

      final success = await addressProvider.addAddress(
        authProvider.token!,
        {
          'name': lang.getText('my_new_location'),
          'address_line_1': _searchController.text.isNotEmpty 
              ? _searchController.text 
              : lang.getText('selected_via_map'),
          'city': 'Riyadh', 
          'latitude': _pickedLocation.latitude.toString(),
          'longitude': _pickedLocation.longitude.toString(),
          'phone_number': authProvider.user?.phone ?? '',
        }
      );

      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.getText('address_saved_success')), backgroundColor: Colors.green)
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.getText('save_address_failed')), backgroundColor: Colors.red)
        );
      }
    } catch (e) {
      final lang = Provider.of<LanguageProvider>(context, listen: false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lang.getText('error_occurred')), backgroundColor: Colors.red)
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(lang.getText('select_your_location'), style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.9),
        elevation: 0,
        foregroundColor: secondaryColor,
        shape: RoundedRectangleBorder(
           borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))
        ),
      ),
      body: Stack(
        children: [
          // 1. الخريطة
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _pickedLocation, zoom: 15),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onCameraMove: (position) {
              _pickedLocation = position.target;
            },
          ),
          
          // 2. مؤشر الموقع
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 35.0),
              child: Icon(Icons.location_pin, size: 50, color: Colors.red),
            ),
          ),
          
          // ✅ 3. شريط البحث (أعلى الخريطة)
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
                    hintText: lang.getText('search_address_or_place') ?? 'ابحث عن عنوان أو مكان...',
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
                    lang.getText('no_results_found') ?? 'لا توجد نتائج',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            ),
          ),
          
          // 4. زر تحديد موقعي
          Positioned(
            bottom: 100,
            right: 20,
            child: FloatingActionButton(
              onPressed: _isLocating ? null : _getUserLocation,
              backgroundColor: Colors.white,
              child: _isLocating 
                  ? Padding(
                      padding: EdgeInsets.all(12), 
                      child: CircularProgressIndicator(color: primaryColor, strokeWidth: 2)
                    )
                  : Icon(Icons.my_location, color: primaryColor),
            ),
          ),

          // 5. زر حفظ الموقع
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _saveAddressDirectly,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 5,
                shadowColor: primaryColor.withOpacity(0.4),
              ),
              child: _isLoading 
                ? CircularProgressIndicator(color: Colors.white) 
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        lang.getText('pin_this_location') ?? 'تثبيت هذا الموقع', 
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)
                      ),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}