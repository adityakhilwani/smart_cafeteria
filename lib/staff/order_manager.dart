import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class OrderManagerScreen extends StatefulWidget {
  const OrderManagerScreen({Key? key}) : super(key: key);

  @override
  State<OrderManagerScreen> createState() => _OrderManagerScreenState();
}

class _OrderManagerScreenState extends State<OrderManagerScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color accentOrange = const Color(0xFFFF8C42);
  final Color textDark = const Color(0xFF2C2C2C);

  /// 🔁 Get all customer orders from all users (collectionGroup)
  Stream<List<QueryDocumentSnapshot>> _getAllOrders() {
    return _firestore
        .collectionGroup('myOrders')
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  /// ✅ Update order status
  Future<void> _updateOrderStatus(DocumentSnapshot doc, String newStatus) async {
    try {
      await doc.reference.update({'status': newStatus});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order updated to "$newStatus"'),
          backgroundColor: Colors.green.shade400,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating status: $e')),
      );
    }
  }

  /// ❌ Delete order
  Future<void> _deleteOrder(DocumentSnapshot doc) async {
    try {
      await doc.reference.delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Order deleted successfully'),
          backgroundColor: Colors.red.shade400,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting order: $e')),
      );
    }
  }

  /// 🧾 Format items properly
  String _formatItems(dynamic itemsData) {
    if (itemsData == null) return 'No items';
    if (itemsData is List) {
      return itemsData.map((item) {
        if (item is Map && item.containsKey('name')) {
          final name = item['name'] ?? 'Unknown';
          final qty = item['qty'] ?? item['quantity'] ?? 1;
          return '$name (x$qty)';
        }
        return item.toString();
      }).join(', ');
    }
    return itemsData.toString();
  }

  /// 🔍 Fetch table name/number
  Future<String> _getTableName(String tableId) async {
    if (tableId == 'N/A' || tableId.isEmpty) return 'Unknown';
    try {
      final doc = await _firestore.collection('tables').doc(tableId).get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null && data['number'] != null) {
          return data['number'].toString();
        }
      }
      if (tableId.toLowerCase().contains('table')) return tableId;
    } catch (e) {
      debugPrint("Error fetching table name: $e");
    }
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: StreamBuilder<List<QueryDocumentSnapshot>>(
          stream: _getAllOrders(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Text(
                  'No orders available',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                ),
              );
            }

            final orders = snapshot.data!;

            return Column(
              children: orders.map((order) {
                final data = order.data() as Map<String, dynamic>? ?? {};
                final orderId = order.id;
                final tableId = data['tableId'] ?? 'N/A';
                final total = data['totalAmount'] ?? data['totalPrice'] ?? 0;
                final itemsText = _formatItems(data['items']);
                final status = (data['status'] == null ||
                        (data['status'] as String).isEmpty)
                    ? 'Pending'
                    : data['status'];

                return FutureBuilder<String>(
                  future: _getTableName(tableId),
                  builder: (context, tableSnapshot) {
                    final tableName = tableSnapshot.data ?? tableId;

                    // Determine dropdown background color based on status
                    Color getStatusColor(String s) {
                      switch (s) {
                        case 'Preparing':
                          return Colors.blue.shade50;
                        case 'Served':
                          return Colors.green.shade50;
                        default:
                          return Colors.orange.shade50;
                      }
                    }

                    return Card(
                      color: Colors.white,
                      shadowColor: caramel.withOpacity(0.3),
                      elevation: 6,
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 🆔 Order ID + Delete icon
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    "Order ID: $orderId",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: accentOrange,
                                    ),
                                    softWrap: true, // ✅ allows multi-line
                                    overflow: TextOverflow.visible,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.redAccent),
                                  tooltip: 'Delete Order',
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Order'),
                                        content: const Text(
                                            'Are you sure you want to delete this order?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text(
                                              'Delete',
                                              style:
                                                  TextStyle(color: Colors.red),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      _deleteOrder(order);
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // 🪑 Table name
                            Text(
                              "Table: $tableName",
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // 🧾 Items
                            Text(
                              "Items: $itemsText",
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: accentOrange,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // 💰 Total
                            Text(
                              "Total: ₹$total",
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.brown.shade700,
                              ),
                            ),
                            const SizedBox(height: 12),

                            Divider(color: Colors.grey.shade300),
                            const SizedBox(height: 8),

                            // 🔄 Status Dropdown
                            Row(
                              children: [
                                Text(
                                  "Change Status:",
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    color: textDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: getStatusColor(status),
                                    borderRadius: BorderRadius.circular(10),
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: DropdownButton<String>(
                                    value: status,
                                    underline: const SizedBox(),
                                    dropdownColor: Colors.white,
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                    items: [
                                      DropdownMenuItem(
                                        value: 'Pending',
                                        child: Text(
                                          'Pending',
                                          style: GoogleFonts.poppins(
                                            color: Colors.orange.shade700,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Preparing',
                                        child: Text(
                                          'Preparing',
                                          style: GoogleFonts.poppins(
                                            color: Colors.blue.shade700,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Served',
                                        child: Text(
                                          'Served',
                                          style: GoogleFonts.poppins(
                                            color: Colors.green.shade700,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (newStatus) {
                                      if (newStatus != null &&
                                          newStatus != status) {
                                        _updateOrderStatus(order, newStatus);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
