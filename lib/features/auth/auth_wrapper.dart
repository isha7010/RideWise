import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../home/home_page.dart';
import '../driver/driver_home_page.dart';
import 'login_page.dart';
import '../../core/services/user_service.dart' as user_service;

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show loading indicator while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00FF88), // AppColors.accentGreen
              ),
            ),
          );
        }

        // If user is not authenticated, show login page
        if (!snapshot.hasData) {
          return const LoginPage();
        }

        // If user is authenticated, check their type and navigate accordingly
        return FutureBuilder<user_service.UserType?>(
          future: user_service.UserService.getCurrentUserType(),
          builder: (context, userTypeSnapshot) {
            if (userTypeSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Colors.black,
                body: Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF00FF88), // AppColors.accentGreen
                  ),
                ),
              );
            }

            final userType = userTypeSnapshot.data ?? user_service.UserType.rider;
            final user = snapshot.data!;

            if (userType == user_service.UserType.driver) {
              return const DriverHomePage();
            } else {
              return HomePage(
                email: user.email ?? '',
                phone: user.phoneNumber ?? '',
              );
            }
          },
        );
      },
    );
  }
}
