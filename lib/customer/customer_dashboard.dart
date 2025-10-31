import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:smart_cafeteria/customer/hotel_status.dart';

import 'book_table.dart';
import 'menu.dart';
import 'cart_checkout.dart';
import 'my_order.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);

  int _selectedIndex = 0;
  String userName = "Customer";
  String userEmail = "";
  String? profileImageUrl;

  final List<Widget> _screens = const [
    BookTableScreen(),
    MenuScreen(),
    CartCheckoutScreen(),
  ];

  @override
  void initState() {
    super.initState();
    fetchUserDetails();
  }

  Future<void> fetchUserDetails() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (doc.exists && mounted) {
        setState(() {
          userName = doc.data()?['name'] ?? 'Customer';
          userEmail = doc.data()?['email'] ?? currentUser.email ?? '';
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

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({
          'profileImage': uploadedUrl,
        });

        setState(() {
          profileImageUrl = uploadedUrl;
        });
      }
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
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: caramel,
        title: Text(
          "Customer Dashboard",
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600),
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
                style: GoogleFonts.poppins(),
              ),
              accountEmail: Text(
                userEmail,
                style: GoogleFonts.poppins(),
              ),
              currentAccountPicture: GestureDetector(
                onTap: uploadProfileImage,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  backgroundImage:
                      profileImageUrl != null ? NetworkImage(profileImageUrl!) : null,
                  child: profileImageUrl == null
                      ? const Icon(Icons.person, size: 40, color: Colors.brown)
                      : null,
                ),
              ),
            ),
      
            ListTile(
              leading: const Icon(Icons.restaurant_menu),
              title: Text("My Orders", style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => OrderHistoryScreen()));
              },
            ),
            ListTile(
  leading: const Icon(Icons.info_outline),
  title: Text("Hotel Status", style: GoogleFonts.poppins()),
  onTap: () {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HotelStatusScreen()),
    );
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
          BottomNavigationBarItem(
              icon: Icon(Icons.table_restaurant), label: 'Book Table'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Menu'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'Cart'),
        ],
      ),
    );
  }
}
