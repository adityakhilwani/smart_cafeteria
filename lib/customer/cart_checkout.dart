import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'my_order.dart';

class CartCheckoutScreen extends StatelessWidget {
  const CartCheckoutScreen({super.key});

  String formatPrice(double price) {
    return price % 1 == 0 ? price.toStringAsFixed(0) : price.toStringAsFixed(2);
  }

  Future<void> _handlePayment(
    BuildContext context,
    List<QueryDocumentSnapshot> cartItems,
    double totalPrice,
  ) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    // Loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8E7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Processing Payment...",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: const SizedBox(
          height: 60,
          child: Center(child: CircularProgressIndicator(color: Color(0xFFD8B384))),
        ),
      ),
    );

    await Future.delayed(const Duration(seconds: 2));
    Navigator.of(context, rootNavigator: true).pop();

    // Success dialog
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8E7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Payment Successful ✅",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Color(0xFFD8B384))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 60),
            const SizedBox(height: 10),
            Text("Your order has been placed successfully!",
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text("OK",
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold, color: Color(0xFFFF8C42))),
          ),
        ],
      ),
    );

    // Save order to Firestore
    final userDoc = FirebaseFirestore.instance.collection('users').doc(userId);
    final ordersRef = userDoc.collection('myOrders');

    List<Map<String, dynamic>> orderedItems = cartItems.map((item) {
      final data = item.data() as Map<String, dynamic>;
      return {
        'name': data['name'],
        'price': data['price'],
        'quantity': data['quantity'],
        'imageUrl': data['imageUrl'],
        'category': data['category'],
      };
    }).toList();

    await ordersRef.add({
      'items': orderedItems,
      'totalPrice': totalPrice,
      'status': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Clear cart
    final cartRef = userDoc.collection('cart');
    final batch = FirebaseFirestore.instance.batch();
    for (var doc in cartItems) {
      batch.delete(doc.reference);
    }
    await batch.commit();

    // Navigate to Orders page
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return const Center(child: Text("User not logged in"));
    }

    return Container(
      color: const Color(0xFFFFF8E7),
      padding: const EdgeInsets.all(16),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('cart')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFFD8B384)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                "🛒 Your cart is empty",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),
            );
          }

          final cartItems = snapshot.data!.docs;
          double totalPrice = 0.0;

          for (var item in cartItems) {
            final data = item.data() as Map<String, dynamic>;
            final quantity = data['quantity'] ?? 1;
            final price = data['price'] ?? 0;
            totalPrice += quantity * price;
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    final data = item.data() as Map<String, dynamic>;
                    final docId = item.id;
                    final quantity = data['quantity'] ?? 1;
                    final unitPrice = data['price'] ?? 0;
                    final totalItemPrice = quantity * unitPrice;

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.brown.withOpacity(0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Image
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: data['imageUrl'] != null
                                ? Image.network(
                                    data['imageUrl'],
                                    width: 70,
                                    height: 70,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 70,
                                    height: 70,
                                    color: Colors.grey[300],
                                    child: const Icon(Icons.image, color: Colors.white),
                                  ),
                          ),
                          const SizedBox(width: 12),

                          // Item details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data['name'] ?? 'Item',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                    color: const Color(0xFF4A3F35),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Category: ${data['category'] ?? 'N/A'}",
                                  style: GoogleFonts.poppins(
                                      fontSize: 13, color: Colors.grey[600]),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline,
                                          color: Color(0xFFD8B384)),
                                      onPressed: () {
                                        if (quantity > 1) {
                                          FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(userId)
                                              .collection('cart')
                                              .doc(docId)
                                              .update({'quantity': quantity - 1});
                                        }
                                      },
                                    ),
                                    Text('$quantity',
                                        style: GoogleFonts.poppins(fontSize: 16)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline,
                                          color: Color(0xFFFF8C42)),
                                      onPressed: () {
                                        FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(userId)
                                            .collection('cart')
                                            .doc(docId)
                                            .update({'quantity': quantity + 1});
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Price & delete
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(userId)
                                      .collection('cart')
                                      .doc(docId)
                                      .delete();
                                },
                                child: const Icon(Icons.delete, color: Colors.redAccent),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF8C42),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  "₹${formatPrice(totalItemPrice)}",
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Total & Pay
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.brown.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Total",
                            style: GoogleFonts.poppins(
                                fontSize: 14, color: Colors.black54)),
                        Text(
                          "₹${formatPrice(totalPrice)}",
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFFF8C42),
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD8B384),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () =>
                          _handlePayment(context, cartItems, totalPrice),
                      child: Text(
                        "Pay Now",
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
