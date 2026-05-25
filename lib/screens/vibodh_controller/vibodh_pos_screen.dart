import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/product.dart';
import '../../utils/haptic_helper.dart';

class VibodhPosScreen extends StatefulWidget {
  const VibodhPosScreen({super.key});

  @override
  State<VibodhPosScreen> createState() => _VibodhPosScreenState();
}

class _VibodhPosScreenState extends State<VibodhPosScreen> {
  final Map<String, double> _cart = {};
  bool _isProcessing = false;
  String _selectedCategory = "All";

  void _setExactCart(Product product, double qty) {
    setState(() {
      if (qty <= 0) {
        _cart.remove(product.id);
      } else {
        _cart[product.id] = qty;
      }
    });
  }

  Future<void> _showCheckoutSheet(List<Product> availableProducts) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalAmount = availableProducts.where((p) => _cart.containsKey(p.id)).fold(0.0, (sum, p) => sum + ((p.variants.isNotEmpty ? p.variants.first.price : 0.0) * _cart[p.id]!));
    
    String selectedUserId = 'WALK_IN_CUSTOMER';
    
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 20),
                  Text("Confirm Transaction", style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w900)),
                  Text("Total: ₹${totalAmount.toStringAsFixed(0)}", style: GoogleFonts.inter(fontSize: 16, color: Colors.blue, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 20),
                  
                  // Customer List
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'customer').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                        final users = snapshot.data!.docs;
                        return ListView.builder(
                          itemCount: users.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return RadioListTile<String>(
                                title: Text("Walk-in Customer (Cash)", style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
                                value: 'WALK_IN_CUSTOMER',
                                groupValue: selectedUserId,
                                onChanged: (val) => setSheetState(() => selectedUserId = val!),
                                activeColor: Colors.blue,
                              );
                            }
                            final user = users[index - 1];
                            final data = user.data() as Map<String, dynamic>;
                            final phone = data['phone'] ?? 'Unknown Phone';
                            final balance = (data['current_bill_total'] ?? 0.0).toDouble();
                            return RadioListTile<String>(
                              title: Text(phone, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                              subtitle: Text("Due: ₹$balance", style: GoogleFonts.inter(color: Colors.red, fontSize: 12)),
                              value: user.id,
                              groupValue: selectedUserId,
                              onChanged: (val) => setSheetState(() => selectedUserId = val!),
                              activeColor: Colors.blue,
                            );
                          },
                        );
                      }
                    ),
                  ),
                  
                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        if (selectedUserId != 'WALK_IN_CUSTOMER')
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isProcessing ? null : () async {
                                Navigator.pop(context);
                                await _processOrder(availableProducts, selectedUserId, true);
                              },
                              icon: const Icon(Icons.account_balance_wallet, size: 18),
                              label: Text("LEDGER", style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purple,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        if (selectedUserId != 'WALK_IN_CUSTOMER') const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing ? null : () async {
                              Navigator.pop(context);
                              await _processOrder(availableProducts, selectedUserId, false);
                            },
                            icon: const Icon(Icons.payments_rounded, size: 18),
                            label: Text("PAY CASH", style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _processOrder(List<Product> availableProducts, String customerId, bool isLedger) async {
    if (_cart.isEmpty) return;
    
    setState(() => _isProcessing = true);
    HapticHelper.light();

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        double totalAmount = 0;
        final List<Map<String, dynamic>> itemsList = [];
        final Map<DocumentReference, double> stockUpdates = {};

        for (var entry in _cart.entries) {
          final productId = entry.key;
          final qty = entry.value;

          final productRef = FirebaseFirestore.instance.collection('products').doc(productId);
          final snapshot = await transaction.get(productRef);
          
          if (!snapshot.exists) throw Exception("Product $productId not found!");
          
          final currentStock = (snapshot.data()?['stockQuantity'] as num?)?.toDouble() ?? 0.0;
          
          stockUpdates[productRef] = currentStock - qty;

          final product = availableProducts.firstWhere((p) => p.id == productId);
          final basePrice = product.variants.isNotEmpty ? product.variants.first.price : 0.0;
          
          totalAmount += basePrice * qty;
          itemsList.add({
            'productId': productId,
            'name': product.name,
            'quantity': qty,
            'price': basePrice,
          });
        }

        // 1. Update stock
        for (var entry in stockUpdates.entries) {
          transaction.update(entry.key, {'stockQuantity': entry.value});
        }

        // 2. If Ledger, update user's current_bill_total
        if (isLedger && customerId != 'WALK_IN_CUSTOMER') {
          final userRef = FirebaseFirestore.instance.collection('users').doc(customerId);
          final userSnap = await transaction.get(userRef);
          if (userSnap.exists) {
            double currentBill = (userSnap.data()?['current_bill_total'] ?? 0.0).toDouble();
            transaction.update(userRef, {'current_bill_total': currentBill + totalAmount});
          }
        }

        // 3. Create order
        final orderRef = FirebaseFirestore.instance.collection('orders').doc();
        transaction.set(orderRef, {
          'orderId': orderRef.id.substring(0, 8).toUpperCase(),
          'userId': customerId,
          'status': 'DELIVERED', 
          'orderType': isLedger ? 'LEDGER' : 'CASH',
          'items': itemsList,
          'totalAmount': totalAmount,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isLedger ? 'Added to Ledger!' : 'Sale Complete!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Quick Billing', style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').where('isAvailable', isEqualTo: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          final names = <String>{};
          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final c = (data['category'] ?? '').toString().trim();
            if (c.isNotEmpty) names.add(c);
          }
          final sorted = names.toList()..sort();
          final categories = ['All', ...sorted];

          if (!categories.contains(_selectedCategory)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _selectedCategory = 'All');
            });
          }

          final allProducts = docs.map((d) => Product.fromMap(d.id, d.data() as Map<String, dynamic>)).toList();
          final products = allProducts.where((p) => _selectedCategory == 'All' || p.category == _selectedCategory).toList();

          return Column(
            children: [
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = _selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 10.0),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) => setState(() => _selectedCategory = category),
                        selectedColor: const Color(0xFF3B82F6),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF4B5563)),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        ),
                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final qty = _cart[product.id] ?? 0.0;
                    
                    return _PosProductTile(
                      key: ValueKey(product.id),
                      product: product,
                      currentQty: qty,
                      isDark: isDark,
                      onSetExact: (val) => _setExactCart(product, val),
                    );
                  },
                ),
              ),
              if (_cart.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TOTAL AMOUNT', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.0, color: Colors.grey)),
                            Text(
                              '₹${allProducts.where((p) => _cart.containsKey(p.id)).fold(0.0, (sum, p) => sum + ((p.variants.isNotEmpty ? p.variants.first.price : 0.0) * _cart[p.id]!)).toStringAsFixed(0)}',
                              style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w900, color: isDark ? Colors.white : Colors.black),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isProcessing ? null : () => _showCheckoutSheet(allProducts),
                        icon: _isProcessing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.point_of_sale_rounded),
                        label: Text('CHECKOUT', style: GoogleFonts.inter(fontWeight: FontWeight.w900)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

class _PosProductTile extends StatefulWidget {
  final Product product;
  final double currentQty;
  final Function(double) onSetExact;
  final bool isDark;

  const _PosProductTile({
    super.key,
    required this.product,
    required this.currentQty,
    required this.onSetExact,
    required this.isDark,
  });

  @override
  State<_PosProductTile> createState() => _PosProductTileState();
}

class _PosProductTileState extends State<_PosProductTile> {
  final _amountController = TextEditingController();
  final _qtyController = TextEditingController();
  bool _isProgrammaticUpdate = false;
  late double _basePrice;

  @override
  void initState() {
    super.initState();
    _basePrice = widget.product.variants.isNotEmpty ? widget.product.variants.first.price : 0.0;
    _syncFromParent(widget.currentQty);
  }

  @override
  void didUpdateWidget(_PosProductTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentQty == 0 && oldWidget.currentQty != 0) {
      _syncFromParent(0);
    }
  }

  void _syncFromParent(double qty) {
    _isProgrammaticUpdate = true;
    if (qty == 0) {
      _qtyController.clear();
      _amountController.clear();
    } else {
      final displayQty = qty * _multiplier;
      final amt = qty * _basePrice;
      _qtyController.text = displayQty.toStringAsFixed(displayQty.truncateToDouble() == displayQty ? 0 : 2);
      _amountController.text = amt.toStringAsFixed(0);
    }
    _isProgrammaticUpdate = false;
  }

  double get _multiplier {
    final name = widget.product.name.toLowerCase();
    if (name.contains('paneer') || name.contains('curd') || name.contains('khawa') || name.contains('pedha') || name.contains('ghee') || name.contains('shrikhand')) {
      return 1000.0; // Show in Grams
    }
    return 1.0; // Show in Liters or Units
  }

  String get _unitLabel {
    final name = widget.product.name.toLowerCase();
    if (name.contains('paneer') || name.contains('curd') || name.contains('khawa') || name.contains('pedha') || name.contains('ghee') || name.contains('shrikhand')) {
      return 'Wt (g)';
    } else if (name.contains('milk') || name.contains('taak') || name.contains('liquid')) {
      return 'Vol (L)';
    }
    return 'Qty';
  }

  double get _stepSize {
    return _multiplier == 1000.0 ? 250.0 : 0.5;
  }

  void _onAmountChanged(String val) {
    if (_isProgrammaticUpdate) return;
    double? amt = double.tryParse(val);
    if (amt != null && _basePrice > 0) {
      _isProgrammaticUpdate = true;
      final actualQty = amt / _basePrice;
      final displayQty = actualQty * _multiplier;
      _qtyController.text = displayQty.toStringAsFixed(displayQty.truncateToDouble() == displayQty ? 0 : 2);
      _isProgrammaticUpdate = false;
      widget.onSetExact(actualQty);
    } else if (val.isEmpty) {
      _isProgrammaticUpdate = true;
      _qtyController.clear();
      _isProgrammaticUpdate = false;
      widget.onSetExact(0);
    }
  }

  void _onQtyChanged(String val) {
    if (_isProgrammaticUpdate) return;
    double? displayQty = double.tryParse(val);
    if (displayQty != null) {
      _isProgrammaticUpdate = true;
      final actualQty = displayQty / _multiplier;
      final amt = actualQty * _basePrice;
      _amountController.text = amt.toStringAsFixed(0);
      _isProgrammaticUpdate = false;
      widget.onSetExact(actualQty);
    } else if (val.isEmpty) {
      _isProgrammaticUpdate = true;
      _amountController.clear();
      _isProgrammaticUpdate = false;
      widget.onSetExact(0);
    }
  }

  void _stepQty(double step) {
    double current = double.tryParse(_qtyController.text) ?? 0.0;
    double next = current + step;
    if (next <= 0) {
      _qtyController.text = '';
      _onQtyChanged('');
    } else {
      _qtyController.text = next.toStringAsFixed(next.truncateToDouble() == next ? 0 : 2);
      _onQtyChanged(_qtyController.text);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: widget.isDark ? const Color(0xFF1E293B) : Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: widget.isDark ? Colors.white10 : Colors.black12)
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                // Product Image
                if (widget.product.imageUrl != null && widget.product.imageUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      widget.product.imageUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 48,
                        height: 48,
                        color: widget.isDark ? Colors.white12 : Colors.grey.shade200,
                        child: const Icon(Icons.image_not_supported, color: Colors.grey, size: 20),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: widget.isDark ? Colors.white12 : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.image_not_supported, color: Colors.grey, size: 20),
                  ),
                const SizedBox(width: 12),
                
                // Product Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.product.name, style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('₹$_basePrice / ${widget.product.variants.isNotEmpty ? widget.product.variants.first.label : ''}', style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Quantity Entry with +/- buttons
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add by Quantity',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _qtyController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: _onQtyChanged,
                        decoration: InputDecoration(
                          labelText: _unitLabel,
                          labelStyle: GoogleFonts.inter(fontSize: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          filled: true,
                          fillColor: widget.isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          isDense: true,
                          prefixIcon: IconButton(
                            icon: const Icon(Icons.remove, size: 16, color: Colors.blue),
                            onPressed: () => _stepQty(-_stepSize),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Decrease by $_stepSize',
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.add, size: 16, color: Colors.blue),
                            onPressed: () => _stepQty(_stepSize),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Increase by $_stepSize',
                          ),
                        ),
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Sync indicator
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Icon(
                    Icons.sync_alt_rounded,
                    color: Colors.blue.withValues(alpha: 0.5),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                // Rupees Entry (Independent/Optional)
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Or by Amount (₹)',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: _onAmountChanged,
                        decoration: InputDecoration(
                          hintText: 'Optional',
                          hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          filled: true,
                          fillColor: widget.isDark ? const Color(0xFF0F172A) : Colors.green.withValues(alpha: 0.05),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          isDense: true,
                          prefixText: '₹ ',
                          prefixStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.green),
                        ),
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.green),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
