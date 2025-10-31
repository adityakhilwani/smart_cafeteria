import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'pdf_receipt.dart';
import 'customer_dashboard.dart'; // 👈 Make sure this import path is correct

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color lightBrown = const Color(0xFFE6CBA8);
  final Color greyText = const Color(0xFF6E6E6E);

  String formatPrice(double price) {
    return price % 1 == 0 ? price.toStringAsFixed(0) : price.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: caramel,
        foregroundColor: Colors.white,
        title: Text(
          "My Orders",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const CustomerDashboard()),
              );
            }
          },
        ),
      ),
      body: user == null
          ? const Center(
              child: Text(
                "Please log in to view your orders",
                style: TextStyle(fontSize: 16),
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('myOrders')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No orders yet.",
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  );
                }

                final orders = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final orderDoc = orders[index];
                    final order = orderDoc.data() as Map<String, dynamic>;
                    final orderId = orderDoc.id;

                    final status = (order['status'] ?? 'Pending') as String;
                    final total = (order['totalPrice'] ?? 0).toDouble();
                    final createdAt =
                        (order['createdAt'] as Timestamp?)?.toDate();
                    final items =
                        List<Map<String, dynamic>>.from(order['items'] ?? []);
                    final selectedTableId = order['tableId'];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade300,
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// 🧾 Order ID + Status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  "Order ID: $orderId",
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: greyText,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: status == "Served"
                                      ? Colors.green.shade500
                                      : status == "Preparing"
                                          ? Colors.orange.shade500
                                          : Colors.grey.shade500,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          /// 🍔 Ordered Items
                          Column(
                            children: items.map((item) {
                              return Container(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: item['imageUrl'] != null
                                          ? Image.network(
                                              item['imageUrl'],
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 60,
                                              height: 60,
                                              color: Colors.grey[300],
                                              child: const Icon(
                                                Icons.image,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['name'] ?? 'Item',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Category: ${item['category'] ?? 'N/A'}",
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: greyText,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Qty: ${item['quantity']}  |  ₹${formatPrice((item['price'] ?? 0).toDouble())}",
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                          const Divider(height: 24),

                          /// 💰 Total + Date
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                createdAt != null
                                    ? "Date: ${createdAt.day}/${createdAt.month}/${createdAt.year}"
                                    : "",
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: greyText,
                                ),
                              ),
                              Text(
                                "Total: ₹${formatPrice(total)}",
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: caramel,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          /// 🪑 Table Dropdown + Invoice
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('tables')
                                .orderBy('number')
                                .snapshots(),
                            builder: (context, tableSnapshot) {
                              if (tableSnapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const LinearProgressIndicator();
                              }

                              if (tableSnapshot.hasError) {
                                return const Text("Error loading tables");
                              }

                              final tables = tableSnapshot.data?.docs ?? [];

                              return Row(
                                children: [
                                  /// 🪑 Table Dropdown
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: selectedTableId?.isNotEmpty == true
                                          ? selectedTableId
                                          : null,
                                      decoration: InputDecoration(
                                        labelText: "Select Table",
                                        labelStyle: GoogleFonts.poppins(
                                          fontSize: 13,
                                          color: greyText,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      items: tables.map((doc) {
                                        final tableData = doc.data()
                                            as Map<String, dynamic>;
                                        final tableNumber =
                                            tableData['number'] ?? 'Unknown';
                                        return DropdownMenuItem<String>(
                                          value: doc.id,
                                          child: Text(
                                            "Table $tableNumber",
                                            style: GoogleFonts.poppins(),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (newTableId) async {
                                        if (newTableId != null) {
                                          await FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(user.uid)
                                              .collection('myOrders')
                                              .doc(orderId)
                                              .update({
                                            'tableId': newTableId,
                                          });
                                        }
                                      },
                                    ),
                                  ),

                                  const SizedBox(width: 10),

                                  /// 🧾 Invoice Button
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PDFReceiptScreen(
                                            orderedItems: items,
                                            totalPrice: total,
                                            orderStatus: status,
                                          ),
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: caramel,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(Icons.receipt_long,
                                        color: Colors.white),
                                    label: Text(
                                      "Invoice",
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
