import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TableManager extends StatefulWidget {
  final bool isStaff;
  const TableManager({super.key, required this.isStaff});

  @override
  State<TableManager> createState() => _TableManagerScreenState();
}

class _TableManagerScreenState extends State<TableManager> {
  final userId = FirebaseAuth.instance.currentUser!.uid;
  int? selectedCapacity;

  Future<void> updateTableStatus(String tableId, String newStatus) async {
    await FirebaseFirestore.instance
        .collection('tables')
        .doc(tableId)
        .update({'status': newStatus});
  }

  Future<void> bookTable(String tableId) async {
    final booking = {
      'userId': userId,
      'tableId': tableId,
      'status': 'pending',
      'timestamp': Timestamp.now(),
    };

    await FirebaseFirestore.instance.collection('bookings').add(booking);
    await FirebaseFirestore.instance.collection('tables').doc(tableId).update({
      'status': 'reserved',
      'reservedBy': userId,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Table booked successfully.")),
    );
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'empty':
        return Colors.green;
      case 'reserved':
        return Colors.orange;
      case 'occupied':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status) {
      case 'empty':
        return Icons.check_circle_outline;
      case 'reserved':
        return Icons.access_time;
      case 'occupied':
        return Icons.block;
      default:
        return Icons.help_outline;
    }
  }

  Widget buildStatusChip(String status) {
    return Chip(
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      backgroundColor: getStatusColor(status),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 🔽 Capacity Filter for Staff
          if (widget.isStaff)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: DropdownButtonFormField<int>(
                value: selectedCapacity,
                decoration: InputDecoration(
                  labelText: 'Filter by Capacity',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: [null, 2, 4, 6, 8]
                    .map(
                      (capacity) => DropdownMenuItem<int>(
                        value: capacity,
                        child: Text(capacity == null ? 'All' : '$capacity seats'),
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

          // 📋 Table Grid
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('tables').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                  return const Center(
                    child: Text('No tables found'),
                  );

                final docs = snapshot.data!.docs;

                final filteredDocs = selectedCapacity == null
                    ? docs
                    : docs.where((doc) => doc['capacity'] == selectedCapacity).toList();

                filteredDocs.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  return aData['number'].compareTo(bData['number']);
                });

                return GridView.builder(
                  itemCount: filteredDocs.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    final table = filteredDocs[index].data() as Map<String, dynamic>;
                    final tableId = filteredDocs[index].id;
                    final status = table['status'];
                    final statusColor = getStatusColor(status);
                    final statusIcon = getStatusIcon(status);

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey[100]!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: statusColor, width: 2),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(statusIcon, color: statusColor, size: 40),
                          Text(
                            'Table ${table['number']}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal[900],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'Capacity: ${table['capacity']}',
                            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                          ),
                          buildStatusChip(status),
                          const SizedBox(height: 4),
                          widget.isStaff
                              ? DropdownButton<String>(
                                  value: status,
                                  isDense: true,
                                  underline: const SizedBox(),
                                  items: ['empty', 'reserved', 'occupied']
                                      .map(
                                        (value) => DropdownMenuItem(
                                          value: value,
                                          child: Text(value),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      updateTableStatus(tableId, value);
                                    }
                                  },
                                )
                              : status == 'empty'
                                  ? ElevatedButton.icon(
                                      onPressed: () => bookTable(tableId),
                                      icon: const Icon(Icons.event_seat, size: 18),
                                      label: const Text('Book'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.teal,
                                        foregroundColor: Colors.white,
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    )
                                  : const Text(
                                      'Not Available',
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
