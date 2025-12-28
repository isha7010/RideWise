import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import 'ride_confirmed_page.dart';
import 'package:geocoding/geocoding.dart' as geocoding;

// ================== Create Ride Page ==================
class CreateRidePage extends StatefulWidget {
  const CreateRidePage({super.key});

  @override
  State<CreateRidePage> createState() => _CreateRidePageState();
}

class _CreateRidePageState extends State<CreateRidePage> {
  late GoogleMapController _mapController;
  LatLng? _pickupLocation;
  LatLng? _destinationLocation;
  double _fareEstimate = 0.0;
  String _selectedRideType = 'Standard';
  bool _isSelecting = false; // whether next map tap sets a location
  String? _selectingTarget; // 'pickup' | 'destination'
  String? _pickupAddressName;
  String? _destinationAddressName;
  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final List<Map<String, dynamic>> _rideTypes = [
    {
      'name': 'Standard',
      'icon': Icons.directions_car,
      'pricePerKm': 12.0,
      'eta': '5 min',
      'seats': 4,
    },
    {
      'name': 'Premium',
      'icon': Icons.airline_seat_recline_extra,
      'pricePerKm': 18.0,
      'eta': '7 min',
      'seats': 4,
    },
    {
      'name': 'XL',
      'icon': Icons.airport_shuttle,
      'pricePerKm': 25.0,
      'eta': '10 min',
      'seats': 6,
    },
  ];

  void _calculateFare(double distance) {
    final selectedType = _rideTypes.firstWhere(
      (type) => type['name'] == _selectedRideType,
    );
    setState(() => _fareEstimate = distance * selectedType['pricePerKm']);
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;

  double _haversineKm(LatLng a, LatLng b) {
    const double r = 6371.0; // km
    final double dLat = _degToRad(b.latitude - a.latitude);
    final double dLon = _degToRad(b.longitude - a.longitude);
    final double lat1 = _degToRad(a.latitude);
    final double lat2 = _degToRad(b.latitude);
    final double h =
        math.pow(math.sin(dLat / 2), 2).toDouble() +
        math.cos(lat1) *
            math.cos(lat2) *
            math.pow(math.sin(dLon / 2), 2).toDouble();
    return 2 * r * math.asin(math.sqrt(h));
  }

  void _updateFareIfPossible() {
    if (_pickupLocation != null && _destinationLocation != null) {
      final km = _haversineKm(_pickupLocation!, _destinationLocation!);
      _calculateFare(km);
    }
  }

  Future<void> _reverseGeocodeAndSetName(LatLng pos, String target) async {
    try {
      final placemarks = await geocoding.placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      final p = placemarks.isNotEmpty ? placemarks.first : null;
      final name = [
        if ((p?.name ?? '').isNotEmpty) p?.name,
        if ((p?.locality ?? '').isNotEmpty) p?.locality,
        if ((p?.administrativeArea ?? '').isNotEmpty) p?.administrativeArea,
      ].whereType<String>().join(', ');
      setState(() {
        if (target == 'pickup') {
          _pickupAddressName = name.isNotEmpty ? name : 'Selected location';
          _pickupController.text = _pickupAddressName!;
        } else {
          _destinationAddressName =
              name.isNotEmpty ? name : 'Selected location';
          _destinationController.text = _destinationAddressName!;
        }
      });
    } catch (_) {
      // keep silent for demo; names remain as-is
    }
  }

  Future<void> _searchAddress(String query, String target) async {
    if (query.trim().isEmpty) return;
    try {
      final results = await geocoding.locationFromAddress(query);
      if (results.isEmpty) return;
      final loc = results.first;
      final latLng = LatLng(loc.latitude, loc.longitude);
      setState(() {
        if (target == 'pickup') {
          _pickupLocation = latLng;
          _pickupAddressName = query;
        } else {
          _destinationLocation = latLng;
          _destinationAddressName = query;
        }
      });
      _mapController.animateCamera(CameraUpdate.newLatLngZoom(latLng, 15));
      _updateFareIfPossible();
      // refine with reverse geocoding nice name
      await _reverseGeocodeAndSetName(latLng, target);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not find "$query"')));
      }
    }
  }

  String get _instructionText {
    if (_isSelecting) {
      return 'Tap the map to set ${_selectingTarget == 'pickup' ? 'Pickup' : 'Destination'}, or drag the pin to adjust.';
    }
    return 'Search or use the map to set Pickup and Destination.';
  }

  Future<void> _confirmRide() async {
    if (_pickupLocation == null || _destinationLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set both pickup and destination locations'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_fareEstimate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid fare estimate. Please check locations.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to create a ride'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final distanceKm =
          _pickupLocation != null && _destinationLocation != null
              ? _haversineKm(_pickupLocation!, _destinationLocation!)
              : 0.0;

      final rideData = {
        'userId': user.uid,
        'pickup': GeoPoint(
          _pickupLocation!.latitude,
          _pickupLocation!.longitude,
        ),
        'destination': GeoPoint(
          _destinationLocation!.latitude,
          _destinationLocation!.longitude,
        ),
        'fare': _fareEstimate,
        'rideType': _selectedRideType,
        'status': 'searching',
        'createdAt': FieldValue.serverTimestamp(),
        'date': FieldValue.serverTimestamp(),
        'isBooked': false,
        'createdBy': user.email,
        'passengers': <String>[],
        'driverId': null,
        'estimatedArrival': DateTime.now().add(const Duration(minutes: 5)),
        'pickupAddress': _pickupAddressName ?? 'Pickup',
        'destinationAddress': _destinationAddressName ?? 'Destination',
        'distanceKm': distanceKm,
      };

      final docRef = await FirebaseFirestore.instance
          .collection('rides')
          .add(rideData);

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => RideConfirmedPage(
                  rideId: docRef.id,
                  rideData: rideData,
                  pickup: _pickupLocation,
                ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create ride: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLocationCard(
    String title,
    IconData icon, {
    required String target,
  }) {
    return Card(
      color: AppColors.secondaryDark,
      child: ListTile(
        leading: Icon(icon, color: AppColors.accentGreen),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              target == 'pickup'
                  ? (_pickupAddressName ?? 'Not set')
                  : (_destinationAddressName ?? 'Not set'),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller:
                        target == 'pickup'
                            ? _pickupController
                            : _destinationController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search $title',
                      hintStyle: const TextStyle(color: Colors.white54),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      filled: true,
                      fillColor: Colors.black54,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                    ),
                    onSubmitted: (q) => _searchAddress(q, target),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search, color: Colors.white70),
                  onPressed:
                      () => _searchAddress(
                        (target == 'pickup'
                            ? _pickupController.text
                            : _destinationController.text),
                        target,
                      ),
                ),
                IconButton(
                  tooltip: 'Set on map',
                  icon: const Icon(Icons.place, color: Colors.white70),
                  onPressed: () {
                    setState(() {
                      _isSelecting = true;
                      _selectingTarget = target;
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideTypeSelector() {
    return Column(
      children:
          _rideTypes
              .map(
                (type) => RadioListTile(
                  title: Row(
                    children: [
                      Icon(type['icon'], color: AppColors.accentGreen),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type['name'],
                            style: const TextStyle(color: Colors.white),
                          ),
                          Text(
                            "₹${type['pricePerKm']}/km • ${type['seats']} seats",
                            style: TextStyle(color: Colors.grey[400]),
                          ),
                        ],
                      ),
                    ],
                  ),
                  value: type['name'],
                  groupValue: _selectedRideType,
                  onChanged:
                      (value) => setState(() => _selectedRideType = value!),
                  activeColor: AppColors.accentGreen,
                ),
              )
              .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(
        title: const Text('New Ride'),
        backgroundColor: AppColors.secondaryDark,
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(19.0760, 72.8777),
                    zoom: 12,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (pos) {
                    if (!_isSelecting || _selectingTarget == null) return;
                    setState(() {
                      if (_selectingTarget == 'pickup') {
                        _pickupLocation = pos;
                      } else {
                        _destinationLocation = pos;
                      }
                      _isSelecting = false;
                    });
                    _mapController.animateCamera(CameraUpdate.newLatLng(pos));
                    _updateFareIfPossible();
                    _reverseGeocodeAndSetName(pos, _selectingTarget!);
                  },
                  markers: {
                    if (_pickupLocation != null)
                      Marker(
                        markerId: const MarkerId('pickup'),
                        position: _pickupLocation!,
                        draggable: true,
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueGreen,
                        ),
                        onDragEnd: (p) {
                          setState(() => _pickupLocation = p);
                          _updateFareIfPossible();
                          _reverseGeocodeAndSetName(p, 'pickup');
                        },
                      ),
                    if (_destinationLocation != null)
                      Marker(
                        markerId: const MarkerId('destination'),
                        position: _destinationLocation!,
                        draggable: true,
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueRed,
                        ),
                        onDragEnd: (p) {
                          setState(() => _destinationLocation = p);
                          _updateFareIfPossible();
                          _reverseGeocodeAndSetName(p, 'destination');
                        },
                      ),
                  },
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.white70),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _instructionText,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildLocationCard(
                  'Pickup Location',
                  Icons.location_on,
                  target: 'pickup',
                ),
                const SizedBox(height: 10),
                _buildLocationCard(
                  'Destination',
                  Icons.flag,
                  target: 'destination',
                ),
                const Divider(color: Colors.white24),
                _buildRideTypeSelector(),
                const Divider(color: Colors.white24),
                ListTile(
                  title: const Text(
                    'Estimated Fare',
                    style: TextStyle(color: Colors.white),
                  ),
                  trailing: Text(
                    '₹${_fareEstimate.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppColors.accentGreen,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: _confirmRide,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentGreen,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text(
                    'Confirm Ride',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
