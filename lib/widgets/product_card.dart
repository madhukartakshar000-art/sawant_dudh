import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/product.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final double currentQuantity;
  final void Function(ProductVariant variant, double qtyDelta) onUpdateCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.currentQuantity,
    required this.onUpdateCart,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  final TextEditingController _amountController = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Product get product => widget.product;
  double get currentQuantity => widget.currentQuantity;
  ProductVariant get _baseVariant => product.variants.first;

  String _formatQuantity(double qty) {
    if (qty == qty.truncateToDouble()) return qty.toInt().toString();
    final s = qty.toStringAsFixed(3);
    return s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  void _validateAndAddVariable() {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null) {
      setState(() => _errorMsg = 'Invalid weight');
      return;
    }
    if (amount < product.minWeight) {
      setState(() => _errorMsg = 'Min ${product.minWeight}${product.unitType}');
      return;
    }

    final remaining = product.stockQuantity - currentQuantity;
    if (amount > remaining + 0.0001) {
      setState(() => _errorMsg = 'Only ${_formatQuantity(remaining)}${product.unitType} left');
      return;
    }

    setState(() => _errorMsg = null);
    widget.onUpdateCart(_baseVariant, amount);
    _amountController.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (product.variants.isEmpty) return const SizedBox.shrink();

    final baseVariant = _baseVariant;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1F2833) : Colors.white;
    final outOfStock = product.stockQuantity <= 0;

    return Opacity(
      opacity: outOfStock ? 0.6 : 1.0,
      child: Card(
        elevation: isDark ? 0 : 4,
        color: cardColor,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: isDark ? BorderSide(color: const Color(0xFF45A29E).withValues(alpha: 0.2)) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: IgnorePointer(
          ignoring: outOfStock,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Header
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (product.imageUrl != null)
                      ColorFiltered(
                        colorFilter: outOfStock
                            ? const ColorFilter.matrix([
                                0.2126, 0.7152, 0.0722, 0, 0,
                                0.2126, 0.7152, 0.0722, 0, 0,
                                0.2126, 0.7152, 0.0722, 0, 0,
                                0, 0, 0, 1, 0,
                              ])
                            : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                        child: Image.asset(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: isDark ? Colors.white12 : Colors.grey.shade200,
                            child: Icon(Icons.image_not_supported, color: Colors.grey, size: 32.w),
                          ),
                        ),
                      ),
                    if (outOfStock)
                      Container(
                        color: Colors.black45,
                        alignment: Alignment.center,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            'OUT OF STOCK',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.sp),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Content
              Padding(
                  padding: EdgeInsets.all(12.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, height: 1.2),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        "₹${baseVariant.price.toStringAsFixed(0)} / ${product.unitType.isNotEmpty ? product.unitType : baseVariant.label}",
                        style: TextStyle(fontSize: 13.sp, color: const Color(0xFF2563EB), fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: 8.h),
                      
                      if (currentQuantity > 0 && !product.isVariableWeight) ...[
                        Container(
                          height: 36.h,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(color: const Color(0xFF2563EB)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(Icons.remove, color: const Color(0xFF2563EB), size: 18.w),
                                onPressed: () => widget.onUpdateCart(baseVariant, -1),
                              ),
                              Text(
                                _formatQuantity(currentQuantity),
                                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: const Color(0xFF2563EB)),
                              ),
                              IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.add,
                                  color: currentQuantity < product.stockQuantity ? const Color(0xFF2563EB) : Colors.grey,
                                  size: 18.w,
                                ),
                                onPressed: currentQuantity < product.stockQuantity ? () => widget.onUpdateCart(baseVariant, 1) : null,
                              ),
                            ],
                          ),
                        ),
                      ] else if (currentQuantity > 0 && product.isVariableWeight) ...[
                         Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "${_formatQuantity(currentQuantity)}${product.unitType}",
                              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: const Color(0xFF2563EB)),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, color: Colors.red, size: 20.w),
                              onPressed: () => widget.onUpdateCart(baseVariant, -currentQuantity),
                            ),
                          ],
                        ),
                      ] else if (product.isVariableWeight) ...[
                        TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            hintText: 'Enter ${product.unitType}',
                            errorText: _errorMsg,
                            errorStyle: TextStyle(fontSize: 10.sp, color: Colors.red),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6.r),
                              borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(Icons.add_circle, color: const Color(0xFF2563EB), size: 22.w),
                              padding: EdgeInsets.zero,
                              onPressed: _validateAndAddVariable,
                            ),
                          ),
                          onSubmitted: (_) => _validateAndAddVariable(),
                          onChanged: (_) {
                            if (_errorMsg != null) setState(() => _errorMsg = null);
                          },
                        ),
                      ] else ...[
                        SizedBox(
                          width: double.infinity,
                          height: 36.h,
                          child: ElevatedButton(
                            onPressed: () => widget.onUpdateCart(baseVariant, 1),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                            ),
                            child: Text('ADD', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.sp)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
