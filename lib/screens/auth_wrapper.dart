import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'user_dashboard.dart';
import 'driver_dashboard.dart';
import 'admin_dashboard.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoginScreen();

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(snapshot.data!.uid).get(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            if (roleSnapshot.hasError || !roleSnapshot.hasData || !roleSnapshot.data!.exists) {
              return const Scaffold(body: Center(child: Text("Error: Role not found. Contact Admin.")));
            }

            String role = roleSnapshot.data!['role'] ?? 'user';
            String name = roleSnapshot.data!['name'] ?? 'User'; // Fetch Name

            if (role == 'driver') {
              return DriverDashboard(driverName: name);
            } else if (role == 'admin') {
              return AdminDashboard(adminName: name);
            } else {
              return UserDashboard(userName: name);
            }
          },
        );
      },
    );
  }
}