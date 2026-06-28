import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/product.dart';

class VibodhCatalogManager extends StatefulWidget {
  final VoidCallback onOpenDrawer;
  const VibodhCatalogManager({super.key, required this.onOpenDrawer});

  @override
  State<VibodhCatalogManager> createState() => _VibodhCatalogManagerState();
}

class _VibodhCatalogManagerState extends State<VibodhCatalogManager> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _showAddProductSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _AddProductSheet(),
    );
  }

  void _showEditProductSheet(Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditProductSheet(product: product),
    );
  }

  Future<void> _toggleAvailability(String productId, bool currentStatus) async {
    await _firestore.collection('products').doc(productId).update({
      'isAvailable': !currentStatus,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          'Inventory Matrix',
          style: GoogleFonts.inter(fontWeight: FontWeight.w900),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1),
          onPressed: widget.onOpenDrawer,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddProductSheet,
        backgroundColor: const Color(0xFF3B82F6),
        icon: const Icon(Iconsax.add, color: Colors.white),
        label: Text(
          'Add Product',
          style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No products in inventory.',
                style: GoogleFonts.inter(color: Colors.grey),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.65,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final product = Product.fromMap(doc.id, data);
              return _buildAdminProductCard(product, isDark);
            },
          );
        },
      ),
    );
  }

  Widget _buildAdminProductCard(Product product, bool isDark) {
    final basePrice = product.variants.isNotEmpty ? product.variants.first.price : 0.0;
    
    final nameLower = product.name.toLowerCase();
    String displayUnit = '';
    if (nameLower.contains('paneer') || nameLower.contains('curd') || nameLower.contains('khawa') || nameLower.contains('pedha') || nameLower.contains('ghee') || nameLower.contains('shrikhand')) {
      displayUnit = 'Kg';
    } else if (nameLower.contains('milk') || nameLower.contains('taak') || nameLower.contains('liquid')) {
      displayUnit = 'L';
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Section
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (product.imageUrl != null && product.imageUrl!.isNotEmpty)
                  product.imageUrl!.startsWith('http')
                      ? Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildPlaceholderIcon(),
                        )
                      : Image.asset(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildPlaceholderIcon(),
                        )
                else
                  _buildPlaceholderIcon(),
                
                // Admin Overlays
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: const Icon(Iconsax.edit_2, color: Colors.white, size: 18),
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      onPressed: () => _showEditProductSheet(product),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: product.isAvailable ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      product.isAvailable ? 'IN STOCK' : 'OUT',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Details Section
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₹${basePrice.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF3B82F6),
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      'Qty: ${product.stockQuantity.toStringAsFixed(product.stockQuantity.truncateToDouble() == product.stockQuantity ? 0 : 2)} $displayUnit',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: product.stockQuantity <= 5 ? Colors.red : Colors.grey,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Active',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    Transform.scale(
                      scale: 0.6,
                      child: Switch.adaptive(
                        value: product.isAvailable,
                        activeTrackColor: Colors.green,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (val) => _toggleAvailability(product.id, !val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Container(
      color: Colors.grey.withValues(alpha: 0.1),
      child: const Center(
        child: Icon(Iconsax.box, color: Colors.grey, size: 32),
      ),
    );
  }
}

class _AddProductSheet extends StatefulWidget {
  const _AddProductSheet();

  @override
  State<_AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<_AddProductSheet> {
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _price = '';
  String _unit = '';
  String _stock = '50';
  String _imageUrl = '';
  String _category = 'Milk';

  final List<String> _categories = ['Milk', 'Dairy', 'Sweets', 'Bakery', 'Other'];

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final productRef = FirebaseFirestore.instance.collection('products').doc();
    
    final variant = ProductVariant(
      id: 'v1',
      label: _unit,
      price: double.tryParse(_price) ?? 0.0,
    );

    final product = Product(
      id: productRef.id,
      name: _name,
      category: _category,
      imageUrl: _imageUrl.isNotEmpty ? _imageUrl : null,
      variants: [variant],
      isAvailable: true,
      stockQuantity: double.tryParse(_stock) ?? 0.0,
    );

    await productRef.set(product.toMap());
    
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add New Product',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Product Name (e.g. Buffalo Milk)', border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
                onSaved: (v) => _name = v!,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(labelText: 'Price (₹)', border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _price = v!,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(labelText: 'Unit (e.g. 1L)', border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _unit = v!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(labelText: 'Initial Stock', border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _stock = v!,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(labelText: 'Image URL', border: OutlineInputBorder()),
                      onSaved: (v) => _imageUrl = v ?? '',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text('Create Product', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditProductSheet extends StatefulWidget {
  final Product product;
  const _EditProductSheet({required this.product});

  @override
  State<_EditProductSheet> createState() => _EditProductSheetState();
}

class _EditProductSheetState extends State<_EditProductSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String _price;
  late String _unit;
  late String _stock;
  late String _imageUrl;
  late String _category;

  final List<String> _categories = ['Milk', 'Dairy', 'Sweets', 'Bakery', 'Other'];

  @override
  void initState() {
    super.initState();
    _name = widget.product.name;
    _price = widget.product.variants.isNotEmpty ? widget.product.variants.first.price.toString() : '0.0';
    _unit = widget.product.variants.isNotEmpty ? widget.product.variants.first.label : '';
    _stock = widget.product.stockQuantity.toString();
    _imageUrl = widget.product.imageUrl ?? '';
    _category = widget.product.category.isNotEmpty && _categories.contains(widget.product.category) 
        ? widget.product.category 
        : 'Other';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final productRef = FirebaseFirestore.instance.collection('products').doc(widget.product.id);
    
    final variant = ProductVariant(
      id: widget.product.variants.isNotEmpty ? widget.product.variants.first.id : 'v1',
      label: _unit,
      price: double.tryParse(_price) ?? 0.0,
    );

    final stockQuantity = double.tryParse(_stock) ?? 0.0;
    
    // Automatically set isAvailable based on stock quantity
    // When stock is 0, mark as unavailable (out of stock)
    // When stock > 0, mark as available (unless admin manually disabled it)
    final isAvailable = stockQuantity > 0;

    final updatedProduct = Product(
      id: widget.product.id,
      name: _name,
      category: _category,
      imageUrl: _imageUrl.isNotEmpty ? _imageUrl : null,
      variants: [variant],
      isAvailable: isAvailable,
      stockQuantity: stockQuantity,
    );

    await productRef.set(updatedProduct.toMap(), SetOptions(merge: true));
    
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit Product',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: 'Product Name (e.g. Buffalo Milk)', border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
                onSaved: (v) => _name = v!,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _price,
                      decoration: const InputDecoration(labelText: 'Price (₹)', border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _price = v!,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _unit,
                      decoration: const InputDecoration(labelText: 'Unit (e.g. 1L)', border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _unit = v!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _stock,
                      decoration: const InputDecoration(labelText: 'Available Stock', border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                      onSaved: (v) => _stock = v!,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _imageUrl,
                      decoration: const InputDecoration(labelText: 'Image URL', border: OutlineInputBorder()),
                      onSaved: (v) => _imageUrl = v ?? '',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981), // Green for edit
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text('Save Changes', style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
