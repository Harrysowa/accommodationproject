import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'screens/landlord_login.dart';
import 'screens/tenant_login.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Accommodation Management',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true, // Optional: enables Material 3 styling
      ),
      home: const WelcomeScreen(),
      routes: {
        '/landlord_login': (context) => const LandlordLogin(),
        '/tenant_login': (context) => const TenantLogin(),
        // LandlordHome needs propertyId so remove from static route
        // '/landlord_home': (context) => const LandlordHome(),
        //'/tenant_home': (context) => const TenantHome(),
      },
    );
  }
}
