import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class EcoPointsPage extends StatelessWidget {
  const EcoPointsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Login to view Eco Points', style: TextStyle(color: Colors.white))),
      );
    }

    final pointsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(title: const Text('EcoRew Points')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: pointsStream,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!.data() ?? {};
          final points = (data['ecoPoints'] ?? 0) as int;
          final km = (data['ecoKm'] ?? 0) as num;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Impact', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$points pts',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('Eco Km pooled: ${km.toStringAsFixed(1)} km',
                          style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Redeem Rewards', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: [
                      _rewardItem(context, title: '₹50 Ride Credit', cost: 500),
                      _rewardItem(context, title: '₹120 Ride Credit', cost: 1200),
                      _rewardItem(context, title: 'Carbon Neutral Badge', cost: 300),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _rewardItem(BuildContext context, {required String title, required int cost}) {
    final user = FirebaseAuth.instance.currentUser;
    return Card(
      color: Colors.white10,
      child: ListTile(
        title: Text(title, style: const TextStyle(color: Colors.white)),
        subtitle: Text('$cost pts', style: const TextStyle(color: Colors.white70)),
        trailing: ElevatedButton(
          onPressed: user == null ? null : () => _redeem(user.uid, cost, context),
          child: const Text('Redeem'),
        ),
      ),
    );
  }

  Future<void> _redeem(String uid, int cost, BuildContext context) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final points = (snap['ecoPoints'] ?? 0) as int;
      if (points < cost) {
        throw Exception('Not enough points');
      }
      tx.update(ref, {'ecoPoints': points - cost});
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Redeemed successfully')),
      );
    }
  }
}


