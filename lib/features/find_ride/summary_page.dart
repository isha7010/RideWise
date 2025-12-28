import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/app_colors.dart';

class SummaryPage extends StatefulWidget {
  final String? rideId;
  final LatLng pickup;
  final LatLng destination;

  const SummaryPage({
    super.key,
    this.rideId,
    required this.pickup,
    required this.destination,
  });

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  double _km = 0;
  int _points = 0;
  double _co2SavedKg = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _computeStats();
    _persistProfiles();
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

  void _computeStats() {
    final km = _haversineKm(widget.pickup, widget.destination);
    final points = (km * 5).round(); // demo: 5 pts per km pooled
    final co2 = km * 0.21; // demo: 0.21 kg/km saved
    setState(() {
      _km = double.parse(km.toStringAsFixed(2));
      _points = points;
      _co2SavedKg = double.parse(co2.toStringAsFixed(2));
    });
  }

  Future<void> _persistProfiles() async {
    if (_saving) return;
    _saving = true;
    try {
      // Persist ride summary on ride document if available (demo)
      if (widget.rideId != null) {
        await FirebaseFirestore.instance
            .collection('rides')
            .doc(widget.rideId!)
            .set({
              'distanceKm': _km,
              'ecoPointsEarned': _points,
              'co2SavedKg': _co2SavedKg,
              'status': 'settled',
            }, SetOptions(merge: true));
      }
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final snap = await tx.get(userRef);
          final data = snap.data() ?? {};
          final totalKm = (data['totalKm'] ?? 0).toDouble() + _km;
          final ecoPoints = (data['ecoPoints'] ?? 0).toInt() + _points;
          final co2 = (data['co2SavedKg'] ?? 0).toDouble() + _co2SavedKg;
          tx.set(userRef, {
            'totalKm': totalKm,
            'ecoPoints': ecoPoints,
            'co2SavedKg': co2,
            'lastRideAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        });
      }
      // demo: also bump driver profile if ride document has driverId
      if (widget.rideId != null) {
        final rideSnap =
            await FirebaseFirestore.instance
                .collection('rides')
                .doc(widget.rideId!)
                .get();
        final driverId = rideSnap.data()?['driverId'] as String?;
        if (driverId != null) {
          final driverRef = FirebaseFirestore.instance
              .collection('users')
              .doc(driverId);
          await FirebaseFirestore.instance.runTransaction((tx) async {
            final snap = await tx.get(driverRef);
            final data = snap.data() ?? {};
            final totalKm = (data['totalKm'] ?? 0).toDouble() + _km;
            final ecoPoints =
                (data['ecoPoints'] ?? 0).toInt() +
                (_points ~/ 2); // driver gets half
            final co2 =
                (data['co2SavedKg'] ?? 0).toDouble() + (_co2SavedKg / 2);
            tx.set(driverRef, {
              'totalKm': totalKm,
              'ecoPoints': ecoPoints,
              'co2SavedKg': co2,
              'lastRideAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          });
        }
      }
    } catch (_) {
      // best-effort for demo
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(
        title: const Text('Ride Summary'),
        backgroundColor: AppColors.secondaryDark,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: AppColors.secondaryDark,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _metric('Kilometers pooled', '$_km km'),
                    const Divider(color: Colors.white12),
                    _metric('Eco points earned', '$_points pts'),
                    const Divider(color: Colors.white12),
                    _metric('CO₂ saved', '$_co2SavedKg kg'),
                  ],
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentGreen,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
