import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'login_page.dart';
import 'register_page.dart';
import 'customer/customer_dashboard.dart';
import 'staff/staff_dashboard.dart';
import 'staff/menu_manager.dart';
import 'staff/table_manager.dart';
import 'staff/order_manager.dart';
import 'staff/waiting_queue.dart';
import 'staff/hotel_status.dart';
import 'staff/role_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Cafeteria',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
      ),
      initialRoute: '/login', // 🔒 Always starts on login screen
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/dashboard': (context) => const CustomerDashboard(),

        // Staff routes
        '/staff': (context) => const StaffDashboard(),
        '/menu_manager': (context) => const MenuManager(),
        '/table_manager': (context) => const TableManager(isStaff: true),
        '/order_manager': (context) => const OrderManagerScreen(),
        '/waiting_queue': (context) => const WaitingQueue(),
        '/hotel_status': (context) => const HotelStatus(),
        '/role_manager': (context) => const RoleManager(),
      },
    );
  }
}
