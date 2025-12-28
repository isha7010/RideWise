import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_colors.dart';
import '../driver/driver_ride_requests_page.dart';
import '../driver/driver_earnings_page.dart';
import '../driver/driver_vehicle_page.dart';
import '../home/ViewProfilePage.dart';

class DriverHomePage extends StatefulWidget {
  const DriverHomePage({super.key});

  @override
  State<DriverHomePage> createState() => _DriverHomePageState();
}

class _DriverHomePageState extends State<DriverHomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final pages = [
      const DriverRideRequestsPage(),
      const DriverEarningsPage(),
      const DriverVehiclePage(),
      ProfilePage(email: user?.email ?? '', phone: user?.phoneNumber ?? ''),
    ];

    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        backgroundColor: AppColors.secondaryDark,
      ),
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        selectedItemColor: AppColors.accentGreen,
        unselectedItemColor: Colors.white54,
        backgroundColor: AppColors.secondaryDark,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list_alt), label: 'Requests'),
          BottomNavigationBarItem(icon: Icon(Icons.payments), label: 'Earnings'),
          BottomNavigationBarItem(icon: Icon(Icons.directions_car), label: 'Vehicle'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}


