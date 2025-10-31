import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'order_manager.dart';
import 'table_manager.dart'; // ✅ Updated to accept isStaff
import 'menu_manager.dart';

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);

  final user = FirebaseAuth.instance.currentUser;
  String userName = "Staff";
  String? profileImageUrl;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    fetchUserDetails();
  }

  Future<void> fetchUserDetails() async {
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          userName = doc.data()?['name'] ?? 'Staff';
          profileImageUrl = doc.data()?['profileImage'];
        });
      }
    }
  }

  Future<void> uploadProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    File imageFile = File(pickedFile.path);

    final url = Uri.parse("https://api.cloudinary.com/v1_1/dropzipxe/image/upload");
    var request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = 'flutter_upload'
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final resStr = await response.stream.bytesToString();
      final jsonRes = json.decode(resStr);
      final uploadedUrl = jsonRes['secure_url'];

      await FirebaseFirestore.instance.collection('users').doc(user!.uid).update({
        'profileImage': uploadedUrl,
      });

      setState(() {
        profileImageUrl = uploadedUrl;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Image upload failed")),
      );
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 🔧 Fix: Screens with correct `isStaff` parameter
    final List<Widget> _screens = [
      const OrderManagerScreen(),
      const TableManager(isStaff: true), // ✅ pass isStaff here
      const MenuManager(),
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: caramel,
        title: Text(
          "Staff Dashboard",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: caramel),
              accountName: Text(
                userName,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
              accountEmail: Text(
                user?.email ?? "",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
              currentAccountPicture: GestureDetector(
                onTap: uploadProfileImage,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  backgroundImage: profileImageUrl != null ? NetworkImage(profileImageUrl!) : null,
                  child: profileImageUrl == null
                      ? const Icon(Icons.person, size: 40, color: Colors.brown)
                      : null,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.queue),
              title: Text("Waiting Queue", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/waiting_queue');
              },
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text("Hotel Status", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/hotel_status');
              },
            ),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: Text("User Roles", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/role_manager');
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text("Logout", style: GoogleFonts.poppins()),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _screens[_selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: caramel,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.table_bar), label: 'Tables'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: 'Menu'),
        ],
      ),
    );
  }
}
