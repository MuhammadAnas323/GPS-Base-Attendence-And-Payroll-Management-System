import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../../core/constants/app_colors.dart';

// ─── Replace with your actual Google Maps API key ────────────────────────────
const _kGoogleMapsApiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

class LocationPickerResult {
  final double latitude;
  final double longitude;
  final String address;
  final double radius;

  const LocationPickerResult({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.radius,
  });
}

class LocationPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String? initialAddress;
  final double? initialRadius;

  const LocationPickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.initialAddress,
    this.initialRadius,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _mapController;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  LatLng _selectedLatLng = const LatLng(23.8103, 90.4125); // Dhaka default
  String _selectedAddress = '';
  double _radius = 100.0;
  Marker? _selectedMarker;
  Circle? _geofenceCircle;

  List<Map<String, dynamic>> _suggestions = [];
  bool _isFetchingAddress = false;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLng != null) {
      _selectedLatLng = LatLng(widget.initialLat!, widget.initialLng!);
    }
    _selectedAddress = widget.initialAddress ?? '';
    _radius = widget.initialRadius ?? 100.0;
    _updateMarkerAndCircle(_selectedLatLng);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _updateMarkerAndCircle(LatLng position) {
    setState(() {
      _selectedMarker = Marker(
        markerId: const MarkerId('selected'),
        position: position,
        draggable: true,
        onDragEnd: (newPos) => _onMapTapped(newPos),
      );
      _geofenceCircle = Circle(
        circleId: const CircleId('geofence'),
        center: position,
        radius: _radius,
        fillColor: AppColors.primary.withOpacity(0.15),
        strokeColor: AppColors.primary,
        strokeWidth: 2,
      );
    });
  }

  Future<void> _onMapTapped(LatLng position) async {
    _selectedLatLng = position;
    _updateMarkerAndCircle(position);
    await _reverseGeocode(position);
  }

  Future<void> _reverseGeocode(LatLng position) async {
    setState(() => _isFetchingAddress = true);
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json'
        '?latlng=${position.latitude},${position.longitude}'
        '&key=$_kGoogleMapsApiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && (data['results'] as List).isNotEmpty) {
          setState(() {
            _selectedAddress = data['results'][0]['formatted_address'] ?? '';
            _searchCtrl.text = _selectedAddress;
          });
        }
      }
    } catch (e) {
      // Silently fail — user can still confirm with lat/lng
    } finally {
      if (mounted) setState(() => _isFetchingAddress = false);
    }
  }

  Future<void> _fetchPlaceSuggestions(String query) async {
    if (query.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=${Uri.encodeComponent(query)}'
        '&key=$_kGoogleMapsApiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final predictions = data['predictions'] as List? ?? [];
        setState(() {
          _suggestions = predictions.map<Map<String, dynamic>>((p) => {
            'description': p['description'],
            'place_id': p['place_id'],
          }).toList();
          _showSuggestions = _suggestions.isNotEmpty;
        });
      }
    } catch (_) {}
  }

  Future<void> _selectPlace(String placeId, String description) async {
    setState(() {
      _showSuggestions = false;
      _searchCtrl.text = description;
      _selectedAddress = description;
      _searchFocus.unfocus();
    });
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId&fields=geometry'
        '&key=$_kGoogleMapsApiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final loc = data['result']['geometry']['location'];
        final newPos = LatLng(loc['lat'], loc['lng']);
        setState(() => _selectedLatLng = newPos);
        _updateMarkerAndCircle(newPos);
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(newPos, 15));
      }
    } catch (_) {}
  }

  void _confirmSelection() {
    if (_selectedAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a location on the map'), backgroundColor: AppColors.error),
      );
      return;
    }
    Navigator.pop(
      context,
      LocationPickerResult(
        latitude: _selectedLatLng.latitude,
        longitude: _selectedLatLng.longitude,
        address: _selectedAddress,
        radius: _radius,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick a Location'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _confirmSelection,
            icon: const Icon(Icons.check, color: Colors.white),
            label: const Text('Confirm', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _selectedLatLng, zoom: 14),
            markers: _selectedMarker != null ? {_selectedMarker!} : {},
            circles: _geofenceCircle != null ? {_geofenceCircle!} : {},
            onMapCreated: (c) => _mapController = c,
            onTap: _onMapTapped,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
          ),

          // ── Search Bar ───────────────────────────────────────────
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  child: TextField(
                    controller: _searchCtrl,
                    focusNode: _searchFocus,
                    decoration: InputDecoration(
                      hintText: 'Search location...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _showSuggestions = false);
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onChanged: _fetchPlaceSuggestions,
                  ),
                ),
                if (_showSuggestions)
                  Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 240),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _suggestions.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final s = _suggestions[i];
                          return ListTile(
                            leading: const Icon(Icons.place, color: AppColors.primary),
                            title: Text(s['description'], style: const TextStyle(fontSize: 13)),
                            onTap: () => _selectPlace(s['place_id'], s['description']),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ── Bottom Info Card ─────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12, offset: const Offset(0, -4))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selected Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  _isFetchingAddress
                      ? const Row(children: [SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('Fetching address...')])
                      : Text(
                          _selectedAddress.isNotEmpty ? _selectedAddress : 'Tap on the map to select a location',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _selectedAddress.isEmpty ? AppColors.textSecondary : Colors.black87,
                          ),
                        ),
                  const SizedBox(height: 4),
                  Text(
                    'Lat: ${_selectedLatLng.latitude.toStringAsFixed(6)}, Lng: ${_selectedLatLng.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.radar_outlined, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('Geofence Radius: ${_radius.toInt()}m', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                  Slider(
                    value: _radius,
                    min: 50,
                    max: 1000,
                    divisions: 19,
                    label: '${_radius.toInt()}m',
                    onChanged: (v) {
                      setState(() {
                        _radius = v;
                        _updateMarkerAndCircle(_selectedLatLng);
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _confirmSelection,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Confirm This Location'),
                    ),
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
