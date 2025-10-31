import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class RoleManager extends StatefulWidget {
  const RoleManager({super.key});

  @override
  State<RoleManager> createState() => _RoleManagerState();
}

class _RoleManagerState extends State<RoleManager> {
  String staffSearch = '';
  String customerSearch = '';

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color textColor = const Color(0xFF5C4033);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: caramel,
        foregroundColor: Colors.white,
        title: Text(
          "User Role Manager",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            // ----------------- Staff Section -----------------
            sectionTitle("Staff"),
            searchBar("Search Staff", (value) {
              setState(() {
                staffSearch = value.toLowerCase();
              });
            }),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'staff')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs;
                  final filtered = docs.where((doc) =>
                      (doc['name'] as String)
                          .toLowerCase()
                          .contains(staffSearch)).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        "No staff found.",
                        style: GoogleFonts.poppins(color: textColor),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final user = filtered[index];
                      return userTile(user['name'], user.id, 'customer');
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            // ----------------- Customer Section -----------------
            sectionTitle("Customers"),
            searchBar("Search Customers", (value) {
              setState(() {
                customerSearch = value.toLowerCase();
              });
            }),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'customer')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs;
                  final filtered = docs.where((doc) =>
                      (doc['name'] as String)
                          .toLowerCase()
                          .contains(customerSearch)).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        "No customers found.",
                        style: GoogleFonts.poppins(color: textColor),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final user = filtered[index];
                      return userTile(user['name'], user.id, 'staff');
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 10),
        child: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget searchBar(String hint, ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        onChanged: onChanged,
        style: GoogleFonts.poppins(),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(),
          filled: true,
          fillColor: Colors.white,
          prefixIcon: const Icon(Icons.search),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget userTile(String name, String userId, String newRole) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        title: Text(name, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: caramel,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () async {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .update({'role': newRole});
          },
          child: Text("Make $newRole", style: GoogleFonts.poppins(fontSize: 13)),
        ),
      ),
    );
  }
}
