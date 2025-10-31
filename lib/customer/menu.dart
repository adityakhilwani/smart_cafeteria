import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String selectedCategory = 'All';
  List<String> categories = ['All'];

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color accentOrange = const Color(0xFFFF8C42);
  final Color textDark = const Color(0xFF2C2C2C);

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  /// 🪙 Format price cleanly
  String formatPrice(dynamic price) {
    double parsed = price is int ? price.toDouble() : price ?? 0.0;
    return parsed % 1 == 0
        ? parsed.toStringAsFixed(0)
        : parsed.toStringAsFixed(2);
  }

  /// 🔄 Fetch categories safely
  void fetchCategories() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('menuItems').get();
    final fetchedCategories =
        snapshot.docs.map((doc) => doc['category'] as String).toSet().toList();

    if (!mounted) return; // ✅ Prevent calling setState after dispose

    setState(() {
      categories = ['All', ...fetchedCategories];
    });
  }

  /// 🍔 Item popup
  void showItemDialog(BuildContext context, QueryDocumentSnapshot item) {
    final data = item.data() as Map<String, dynamic>;

    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 30, vertical: 100),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (data['imageUrl'] != null && data['imageUrl'] != '')
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      data['imageUrl'],
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  const Icon(Icons.fastfood, size: 100),
                const SizedBox(height: 12),
                Text(
                  data['name'] ?? '',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '₹${formatPrice(data['price'])}',
                  style: const TextStyle(fontSize: 18, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                Text(
                  'Category: ${data['category'] ?? ''}',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => addToCart(context, item),
                  icon:
                      const Icon(Icons.add_shopping_cart, color: Colors.white),
                  label: const Text(
                    'Add to Cart',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[600],
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 🛒 Add to cart function with SnackBar
  void addToCart(BuildContext context, QueryDocumentSnapshot item) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              "Please log in to add items to cart",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final cartItem = {
      'name': item['name'],
      'price': item['price'],
      'imageUrl': item['imageUrl'] ?? '',
      'category': item['category'] ?? '',
      'timestamp': FieldValue.serverTimestamp(),
    };

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .add(cartItem);

      if (context.mounted) {
        Navigator.of(context).maybePop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '✅ Added to cart',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error adding to cart: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              "❌ Failed to add item to cart",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Column(
        children: [
          // 🟤 Category dropdown
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                labelText: 'Filter Category',
                labelStyle: TextStyle(color: caramel),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: caramel),
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: accentOrange, width: 2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              dropdownColor: Colors.white,
              items: categories
                  .map((cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: textDark,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => selectedCategory = val!),
            ),
          ),

          // 🧾 Menu Items Grid
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('menuItems')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No menu items found.'),
                  );
                }

                final allItems = snapshot.data!.docs;
                final filteredItems = selectedCategory == 'All'
                    ? allItems
                    : allItems
                        .where(
                            (item) => item['category'] == selectedCategory)
                        .toList();

                if (filteredItems.isEmpty) {
                  return Center(
                    child: Text(
                      'No items found in "$selectedCategory" category.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.67,
                  ),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final data = item.data() as Map<String, dynamic>;

                    return GestureDetector(
                      onTap: () => showItemDialog(context, item),
                      child: Card(
                        color: Colors.white,
                        elevation: 5,
                        shadowColor: caramel.withOpacity(0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 🍕 Image
                              if (data['imageUrl'] != null &&
                                  data['imageUrl'] != '')
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    data['imageUrl'],
                                    height: 100,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else
                                const Icon(Icons.fastfood,
                                    size: 100, color: Colors.grey),

                              const SizedBox(height: 6),
                              Text(
                                data['name'] ?? '',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: textDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹${formatPrice(data['price'])}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: accentOrange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Text(
                                      data['category'] ?? '',
                                      style: const TextStyle(
                                          fontSize: 13, color: Colors.grey),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_shopping_cart,
                                        color: Colors.green),
                                    onPressed: () =>
                                        addToCart(context, item),
                                    constraints: const BoxConstraints(),
                                    padding:
                                        const EdgeInsets.only(left: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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
