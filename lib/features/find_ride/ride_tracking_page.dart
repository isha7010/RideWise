import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../payments/payments_page.dart';
import 'summary_page.dart';

class RideTrackingPage extends StatefulWidget {
  final LatLng pickup;
  final LatLng destination;
  final String? rideId;
  final bool abuseDetectionEnabled;

  const RideTrackingPage({
    super.key,
    required this.pickup,
    required this.destination,
    this.rideId,
    this.abuseDetectionEnabled = true,
  });

  @override
  State<RideTrackingPage> createState() => _RideTrackingPageState();
}

class _RideTrackingPageState extends State<RideTrackingPage> {
  GoogleMapController? _mapController;
  bool _abuseOn = true;
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _abuseOn = widget.abuseDetectionEnabled;
    _drawSimpleLine();
  }

  void _drawSimpleLine() {
    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      points: [widget.pickup, widget.destination],
      color: Colors.blueAccent,
      width: 5,
    );
    setState(() => _polylines = {polyline});
  }

  void _fitBounds() {
    if (_mapController == null) return;
    final sw = LatLng(
      math.min(widget.pickup.latitude, widget.destination.latitude),
      math.min(widget.pickup.longitude, widget.destination.longitude),
    );
    final ne = LatLng(
      math.max(widget.pickup.latitude, widget.destination.latitude),
      math.max(widget.pickup.longitude, widget.destination.longitude),
    );
    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: sw, northeast: ne),
        60,
      ),
    );
  }

  Future<void> _completeRide() async {
    if (widget.rideId != null) {
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.rideId)
          .set({
            'status': 'completed',
            'completedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaymentPage()),
    );
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (_) => SummaryPage(
              rideId: widget.rideId,
              pickup: widget.pickup,
              destination: widget.destination,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pickup = widget.pickup;
    final destination = widget.destination;
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      body: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: pickup,
                    zoom: 14,
                  ),
                  onMapCreated: (c) {
                    _mapController = c;
                    Future.delayed(
                      const Duration(milliseconds: 300),
                      _fitBounds,
                    );
                  },
                  polylines: _polylines,
                  markers: {
                    Marker(
                      markerId: const MarkerId('pickup'),
                      position: pickup,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueGreen,
                      ),
                    ),
                    Marker(
                      markerId: const MarkerId('destination'),
                      position: destination,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueRed,
                      ),
                    ),
                  },
                ),
                if (_abuseOn) const _AbuseMicOverlay(),
                Positioned(
                  top: 40,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => setState(() => _abuseOn = !_abuseOn),
                          icon: Icon(_abuseOn ? Icons.mic : Icons.mic_off),
                          label: Text(
                            _abuseOn
                                ? 'Stop abuse detection'
                                : 'Start abuse detection',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryDark,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ListTile(
                            leading: Icon(
                              Icons.navigation,
                              color: Colors.white,
                            ),
                            title: Text(
                              'Navigate to destination',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          LinearProgressIndicator(
                            value: 0.7,
                            backgroundColor: Colors.grey[800],
                            color: AppColors.accentGreen,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Colors.white38,
                                    ),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Cancel Ride'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _completeRide,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accentGreen,
                                    foregroundColor: Colors.black,
                                  ),
                                  child: const Text('Complete Ride'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

class _AbuseMicOverlay extends StatefulWidget {
  const _AbuseMicOverlay();

  @override
  State<_AbuseMicOverlay> createState() => _AbuseMicOverlayState();
}

class _AbuseMicOverlayState extends State<_AbuseMicOverlay> {
  late stt.SpeechToText _speech;
  bool _listening = false;
  Timer? _volumeHoldTimer;

  // Naive abusive lexicon for demo; replace with on-device model for production
  static const abusiveWords = {
    'abuse',
    'harass',
    'threat',
    'kill',
    'rape',
    'asshole',
    'bastard',
  };

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initMic();
  }

  Future<void> _initMic() async {
    await _speech.initialize();
    _startListening();
  }

  void _startListening() async {
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (r) {
        final text = r.recognizedWords.toLowerCase();
        if (text.isEmpty) return;
        final found = abusiveWords.any((w) => text.contains(w));
        if (found) {
          _flagAbuse(text);
        }
      },
    );
  }

  Future<void> _flagAbuse(String transcript) async {
    // Attach to latest active ride document if available (pseudo)
    await FirebaseFirestore.instance.collection('abuse_reports').add({
      'transcript': transcript,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Abusive speech detected and recorded')),
    );
  }

  @override
  void dispose() {
    _volumeHoldTimer?.cancel();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_listening ? Icons.mic : Icons.mic_off, color: Colors.white70),
            const SizedBox(width: 8),
            const Text(
              'Abuse detection',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
