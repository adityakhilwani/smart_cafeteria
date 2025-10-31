import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class MenuManager extends StatefulWidget {
  const MenuManager({Key? key}) : super(key: key);

  @override
  State<MenuManager> createState() => _MenuManagerState();
}

class _MenuManagerState extends State<MenuManager> {
  final _formKey = GlobalKey<FormState>();
  String? _name, _price;
  File? _image;
  bool _isUploading = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  final List<String> _categories = [
    'Starters',
    'Main Course',
    'Desserts',
    'Beverages',
    'Fast Food'
  ];
  String _selectedCategory = 'Starters';
  String _filterCategory = 'All';

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);

  final String cloudName = 'dropzipxe';
  final String uploadPreset = 'flutter_upload';

  Future<String?> uploadImageToCloudinary(File image) async {
    final url = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");

    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final response = await request.send();
    final resStream = await response.stream.bytesToString();
    final jsonRes = json.decode(resStream);

    if (response.statusCode == 200) {
      return jsonRes['secure_url'];
    } else {
      print("Cloudinary Upload Error: $jsonRes");
      return null;
    }
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
      });
    }
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _priceController.clear();
    _selectedCategory = 'Starters';
    _image = null;
    setState(() {});
  }

  Future<void> addMenuItem() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    Navigator.pop(context);

    String? imageUrl = '';
    if (_image != null) {
      setState(() => _isUploading = true);
      imageUrl = await uploadImageToCloudinary(_image!);
    }

    try {
      await FirebaseFirestore.instance.collection('menuItems').add({
        'name': _name,
        'category': _selectedCategory,
        'price': double.tryParse(_price ?? '0') ?? 0,
        'imageUrl': imageUrl ?? '',
        'timestamp': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menu item added successfully')),
      );
      resetForm();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add item')),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void deleteMenuItem(String id) {
    FirebaseFirestore.instance.collection('menuItems').doc(id).delete();
  }

  void showAddDialog() {
    resetForm();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            backgroundColor: backgroundColor,
            title: const Text('Add Menu Item'),
            content: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Name'),
                      onSaved: (v) => _name = v,
                      validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
                    ),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _categories
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedCategory = value!);
                        setStateDialog(() {});
                      },
                    ),
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(labelText: 'Price'),
                      keyboardType: TextInputType.number,
                      onSaved: (v) => _price = v,
                      validator: (v) => v == null || v.isEmpty ? 'Enter price' : null,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.image),
                      label: const Text('Pick Image'),
                      onPressed: () async {
                        await pickImage();
                        setStateDialog(() {});
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: caramel),
                    ),
                    if (_image != null) ...[
                      const SizedBox(height: 8),
                      Image.file(_image!, height: 100),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  resetForm();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _isUploading ? null : addMenuItem,
                style: ElevatedButton.styleFrom(backgroundColor: caramel),
                child: _isUploading
                    ? const SizedBox(
                        height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Add Item'),
              ),
            ],
          );
        },
      ),
    );
  }

  void showItemDetailsDialog(Map<String, dynamic> data, String id) {
    double price = (data['price'] as num?)?.toDouble() ?? 0;
    String priceFormatted = '₹${price.toStringAsFixed(price % 1 == 0 ? 0 : 1)}';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(16),
        content: SingleChildScrollView(
          child: Column(
            children: [
              if (data['imageUrl'] != null && data['imageUrl'] != '')
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    data['imageUrl'],
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 16),
              Text(data['name'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(priceFormatted, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 8),
              Text('Category: ${data['category']}', style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.delete, color: Colors.white),
                label: const Text('Delete', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () {
                  deleteMenuItem(id);
                  Navigator.pop(context);
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        backgroundColor: caramel,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                value: _filterCategory,
                decoration: const InputDecoration(labelText: 'Filter Category'),
                items: ['All', ..._categories]
                    .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (val) => setState(() => _filterCategory = val!),
              ),
            ),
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
                    return const Center(child: Text('No menu items found.'));
                  }

                  final filteredDocs = snapshot.data!.docs.where((doc) {
                    if (_filterCategory == 'All') return true;
                    return (doc['category'] ?? '') == _filterCategory;
                  }).toList();

                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.67,
                    ),
                    itemCount: filteredDocs.length,
                    itemBuilder: (context, index) {
                      final doc = filteredDocs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      double price = (data['price'] as num?)?.toDouble() ?? 0;
                      String priceFormatted = '₹${price.toStringAsFixed(price % 1 == 0 ? 0 : 1)}';

                      return GestureDetector(
                        onTap: () => showItemDetailsDialog(data, doc.id),
                        child: Card(
                          color: Colors.white,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (data['imageUrl'] != null && data['imageUrl'] != '')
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
                                  const Icon(Icons.fastfood, size: 100),
                                const SizedBox(height: 6),
                                Text(
                                  data['name'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(priceFormatted, style: const TextStyle(fontSize: 14)),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        data['category'] ?? '',
                                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () => deleteMenuItem(doc.id),
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.only(left: 4),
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
      ),
    );
  }
}
