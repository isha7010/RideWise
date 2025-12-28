import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import '../../core/theme/app_colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../safety/safety_settings_page.dart';
import '../safety/face_confirm_page.dart';
import 'ride_tracking_page.dart';

class RideConfirmedPage extends StatefulWidget {
  final String rideId;
  final Map<String, dynamic> rideData;
  final LatLng? pickup;

  const RideConfirmedPage({
    super.key,
    required this.rideId,
    required this.rideData,
    this.pickup,
  });

  @override
  State<RideConfirmedPage> createState() => _RideConfirmedPageState();
}

class _RideConfirmedPageState extends State<RideConfirmedPage> {
  bool _isLoading = false;

  void _cancelRide(BuildContext context) async {
    try {
      setState(() => _isLoading = true);
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.rideId)
          .delete();
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride cancelled successfully'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to cancel ride: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Validate ride data with better error handling
    if (widget.rideData.isEmpty) {
      return _buildErrorScaffold(
        'No ride data available',
        'Please try creating the ride again',
      );
    }

    // Check for required fields
    final pickup = widget.rideData['pickup'];
    final destination = widget.rideData['destination'];

    if (pickup == null || destination == null) {
      return _buildErrorScaffold(
        'Missing location data',
        'Pickup or destination location is missing. Please try again.',
      );
    }

    // Validate GeoPoint data
    if (pickup is! GeoPoint || destination is! GeoPoint) {
      return _buildErrorScaffold(
        'Invalid location format',
        'Location data format is incorrect. Please try again.',
      );
    }

    final GeoPoint pickupGeo = pickup;
    final GeoPoint destinationGeo = destination;
    final pickupName = widget.rideData['pickupAddress'] as String?;
    final destName = widget.rideData['destinationAddress'] as String?;
    final fare = widget.rideData['fare'] as num? ?? 0.0;
    final rideType = widget.rideData['rideType'] as String? ?? 'Standard';

    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(
        title: const Text('Ride Confirmed'),
        backgroundColor: AppColors.secondaryDark,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder:
            (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Map Section
                    Container(
                      height: 250,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: LatLng(
                              pickupGeo.latitude,
                              pickupGeo.longitude,
                            ),
                            zoom: 14,
                          ),
                          markers: {
                            Marker(
                              markerId: const MarkerId('pickup'),
                              position: LatLng(
                                pickupGeo.latitude,
                                pickupGeo.longitude,
                              ),
                              icon: BitmapDescriptor.defaultMarkerWithHue(
                                BitmapDescriptor.hueGreen,
                              ),
                              infoWindow: InfoWindow(
                                title: pickupName ?? 'Pickup Location',
                              ),
                            ),
                            Marker(
                              markerId: const MarkerId('destination'),
                              position: LatLng(
                                destinationGeo.latitude,
                                destinationGeo.longitude,
                              ),
                              icon: BitmapDescriptor.defaultMarkerWithHue(
                                BitmapDescriptor.hueRed,
                              ),
                              infoWindow: InfoWindow(
                                title: destName ?? 'Destination',
                              ),
                            ),
                          },
                          myLocationEnabled: true,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Ride Details Card
                    _buildRideDetailsCard(fare, rideType),
                    const SizedBox(height: 20),

                    // Safety & Confirmation
                    _buildSafetyCard(),
                    const SizedBox(height: 20),

                    // Driver Info
                    _buildDriverInfoCard(),
                    const SizedBox(height: 20),

                    // Action Buttons
                    _buildActionButtons(),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildErrorScaffold(String title, String message) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(
        title: const Text('Ride Confirmed'),
        backgroundColor: AppColors.secondaryDark,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 64),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentGreen,
                  foregroundColor: Colors.black,
                ),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRideDetailsCard(num fare, String rideType) {
    return Card(
      color: AppColors.secondaryDark,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ride Details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Fare:', style: TextStyle(color: Colors.white70)),
                Text(
                  '₹${fare.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.accentGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ride Type:',
                  style: TextStyle(color: Colors.white70),
                ),
                Text(
                  rideType,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyCard() {
    return Card(
      color: AppColors.secondaryDark,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield, color: AppColors.accentGreen, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Safety & Confirmation',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Choose confirmation method and abuse detection settings',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final settings = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SafetySettingsPage(),
                      ),
                    );
                    if (settings is Map<String, dynamic>) {
                      // Persist on ride document for driver reference
                      await FirebaseFirestore.instance
                          .collection('rides')
                          .doc(widget.rideId)
                          .set({'safety': settings}, SetOptions(merge: true));

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Safety settings saved'),
                            backgroundColor: AppColors.accentGreen,
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error saving settings: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.settings),
                label: const Text('Configure Safety Settings'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentGreen,
                  foregroundColor: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverInfoCard() {
    return Card(
      color: AppColors.secondaryDark,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Driver',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                radius: 25,
                backgroundImage: NetworkImage('https://i.pravatar.cc/100'),
              ),
              title: const Text(
                'John Driver',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              subtitle: RatingStars(
                value: 4.5,
                starBuilder:
                    (index, color) => Icon(Icons.star, color: color, size: 18),
                starCount: 5,
                starSize: 18,
                valueLabelColor: const Color(0xff9b9b9b),
                valueLabelTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w400,
                  fontStyle: FontStyle.normal,
                  fontSize: 12.0,
                ),
                starSpacing: 2,
                maxValue: 5,
                starOffColor: const Color(0xffe7e8ea),
                starColor: AppColors.accentGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Cancel Button
        ElevatedButton(
          onPressed: _isLoading ? null : () => _cancelRide(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child:
              _isLoading
                  ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                  : const Text(
                    'Cancel Ride',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
        ),
        const SizedBox(height: 12),

        // Confirm Ride Button
        ElevatedButton(
          onPressed: _isLoading ? null : () => _confirmRide(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentGreen,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Confirm Ride',
            style: TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmRide() async {
    try {
      setState(() => _isLoading = true);

      // Read saved settings
      final doc =
          await FirebaseFirestore.instance
              .collection('rides')
              .doc(widget.rideId)
              .get();

      final safety = (doc.data() ?? {})['safety'] as Map<String, dynamic>?;
      final method = safety?['confirmMethod'] ?? 'face';

      bool? confirmationResult;

      if (method == 'pin') {
        final pin = safety?['pin'] ?? '';
        confirmationResult = await _promptPin(context, pin);
      } else {
        confirmationResult = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FaceConfirmPage()),
        );
      }

      if (confirmationResult == true && context.mounted) {
        // Update ride status
        await FirebaseFirestore.instance
            .collection('rides')
            .doc(widget.rideId)
            .update({'status': 'confirmed'});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride confirmed successfully!'),
            backgroundColor: AppColors.accentGreen,
          ),
        );

        // Navigate to tracking with abuse detection enabled.
        if (context.mounted) {
          final pickup = (widget.rideData['pickup'] as GeoPoint);
          final dest = (widget.rideData['destination'] as GeoPoint);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder:
                  (_) => RideTrackingPage(
                    pickup: LatLng(pickup.latitude, pickup.longitude),
                    destination: LatLng(dest.latitude, dest.longitude),
                    rideId: widget.rideId,
                    abuseDetectionEnabled: true,
                  ),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error confirming ride: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool?> _promptPin(BuildContext context, String expectedPin) async {
    final controller = TextEditingController();
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            title: const Text('Enter PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Please enter your 4-digit PIN to confirm the ride'),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: '4-digit PIN',
                    border: OutlineInputBorder(),
                  ),
                  maxLength: 4,
                  autofocus: true,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, controller.text.trim() == expectedPin);
                },
                child: const Text('Confirm'),
              ),
            ],
          ),
    );
  }
}
