import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class DriverRideRequestsPage extends StatelessWidget {
  const DriverRideRequestsPage({super.key});

  Future<void> _acceptRide(String rideId) async {
    await FirebaseFirestore.instance
        .collection('rides')
        .doc(rideId)
        .update({'status': 'accepted'});
  }

  Future<void> _rejectRide(String rideId) async {
    await FirebaseFirestore.instance
        .collection('rides')
        .doc(rideId)
        .update({'status': 'rejected'});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('rides')
            .where('status', isEqualTo: 'searching')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No ride requests yet', style: TextStyle(color: Colors.white70)),
            );
          }
          final rides = snapshot.data!.docs;
          return ListView.separated(
            itemCount: rides.length,
            separatorBuilder: (_, __) => const Divider(color: Colors.white12),
            itemBuilder: (context, i) {
              final ride = rides[i];
              return ListTile(
                title: Text('Ride ${ride.id}', style: const TextStyle(color: Colors.white)),
                subtitle: Text('Fare: ₹${(ride['fare'] as num).toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white70)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.redAccent),
                      onPressed: () => _rejectRide(ride.id),
                    ),
                    IconButton(
                      icon: const Icon(Icons.check_circle, color: AppColors.accentGreen),
                      onPressed: () => _acceptRide(ride.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}


