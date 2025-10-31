import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class BookTableScreen extends StatefulWidget {
  const BookTableScreen({super.key});

  @override
  State<BookTableScreen> createState() => _BookTableScreenState();
}

class _BookTableScreenState extends State<BookTableScreen> {
  int? selectedCapacity;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 🔽 Capacity Filter Dropdown
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: DropdownButtonFormField<int>(
            value: selectedCapacity,
            decoration: InputDecoration(
              labelText: 'Filter by Capacity',
              labelStyle: GoogleFonts.poppins(fontSize: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: [null, 2, 4, 6, 8]
                .map(
                  (capacity) => DropdownMenuItem<int>(
                    value: capacity,
                    child: Text(
                      capacity == null ? 'All' : '$capacity seats',
                      style: GoogleFonts.poppins(),
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                selectedCapacity = value;
              });
            },
          ),
        ),

        // 📋 Tables Grid View
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('tables')
                .orderBy('number')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No tables available."));
              }

              final allTables = snapshot.data!.docs;

              final filteredTables = selectedCapacity == null
                  ? allTables
                  : allTables.where((doc) => doc['capacity'] == selectedCapacity).toList();

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: GridView.builder(
                  itemCount: filteredTables.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    final table = filteredTables[index];
                    final tableNumber = table['number'];
                    final capacity = table['capacity'];
                    final status = table['status'];

                    Color statusColor;
                    String statusLabel;

                    switch (status) {
                      case 'empty':
                        statusColor = Colors.green.shade600;
                        statusLabel = "Available";
                        break;
                      case 'occupied':
                        statusColor = Colors.orange.shade600;
                        statusLabel = "Occupied";
                        break;
                      case 'full':
                        statusColor = Colors.red.shade600;
                        statusLabel = "Full";
                        break;
                      case 'reserved':
                        statusColor = Colors.blue.shade600;
                        statusLabel = "Reserved";
                        break;
                      default:
                        statusColor = Colors.grey.shade600;
                        statusLabel = "Unknown";
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: statusColor, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 8,
                            offset: const Offset(2, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.table_bar_rounded,
                            size: 42,
                            color: statusColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "Table $tableNumber",
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Capacity: $capacity",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              statusLabel,
                              style: GoogleFonts.poppins(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
