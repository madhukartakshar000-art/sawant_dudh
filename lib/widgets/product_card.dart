import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';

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
  bool _favorite = false;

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

  /// Shows a single price or a "₹min – ₹max" range when the product has
  /// multiple variants, mirroring the reference catalog cards.
  String _priceLabel() {
    final prices = product.variants.map((v) => v.price).toList()..sort();
    final unit = product.unitType.isNotEmpty ? product.unitType : _baseVariant.label;
    if (prices.length > 1 && prices.first != prices.last) {
      return '₹${prices.first.toStringAsFixed(0)} – ₹${prices.last.toStringAsFixed(0)}';
    }
    return '₹${prices.first.toStringAsFixed(0)} / $unit';
  }

  /// Small descriptor tags shown under the price (category, sizing, etc.).
  List<String> _tags() {
    final tags = <String>[];
    if (product.category.isNotEmpty && product.category != 'Uncategorized') {
      tags.add(product.category);
    }
    if (product.isVariableWeight) {
      tags.add('By weight');
    } else if (product.variants.length > 1) {
      tags.add('${product.variants.length} sizes');
    }
    return tags.take(2).toList();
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
    final cardColor = isDark ? AppPalette.darkSurface : AppPalette.surface;
    final ink = isDark ? AppPalette.darkInk : AppPalette.ink;
    final muted = isDark ? AppPalette.darkInkMuted : AppPalette.inkMuted;
    final outOfStock = product.stockQuantity <= 0;

    return Opacity(
      opacity: outOfStock ? 0.7 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(AppRadius.card.r),
          border: Border.all(
            color: isDark ? AppPalette.darkBorder : AppPalette.border,
            width: 0.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: IgnorePointer(
          ignoring: outOfStock,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Image header ──────────────────────────────────────────
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: isDark ? Colors.white10 : AppPalette.surfaceAlt,
                      child: product.imageUrl != null
                          ? Image.asset(
                              product.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Center(
                                child: Icon(Iconsax.gallery,
                                    color: muted.withValues(alpha: 0.5), size: 34.w),
                              ),
                            )
                          : Center(
                              child: Icon(Iconsax.gallery,
                                  color: muted.withValues(alpha: 0.5), size: 34.w),
                            ),
                    ),

                    // Favourite heart (top-right pill)
                    Positioned(
                      top: 8.w,
                      right: 8.w,
                      child: GestureDetector(
                        onTap: () => setState(() => _favorite = !_favorite),
                        child: Container(
                          width: 30.w,
                          height: 30.w,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppPalette.border),
                          ),
                          child: Icon(
                            _favorite ? Iconsax.heart5 : Iconsax.heart,
                            size: 16.w,
                            color: _favorite ? AppPalette.danger : AppPalette.inkMuted,
                          ),
                        ),
                      ),
                    ),

                    if (outOfStock)
                      Container(
                        color: Colors.black.withValues(alpha: 0.35),
                        alignment: Alignment.center,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                          decoration: BoxDecoration(
                            color: AppPalette.danger,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            'OUT OF STOCK',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.sp,
                                letterSpacing: 0.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Content ───────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: ink,
                          height: 1.2),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      _priceLabel(),
                      style: TextStyle(
                          fontSize: 13.sp,
                          color: isDark ? AppPalette.darkPrimary : AppPalette.primary,
                          fontWeight: FontWeight.w800),
                    ),
                    if (_tags().isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(
                        _tags().join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.sp, color: muted, fontWeight: FontWeight.w500),
                      ),
                    ],
                    SizedBox(height: 10.h),
                    _buildAction(baseVariant, isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAction(ProductVariant baseVariant, bool isDark) {
    final accent = isDark ? AppPalette.darkPrimary : AppPalette.primary;

    // Fixed-unit item already in cart → stepper
    if (currentQuantity > 0 && !product.isVariableWeight) {
      return Container(
        height: 40.h,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: accent.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stepButton(Iconsax.minus, accent, () => widget.onUpdateCart(baseVariant, -1)),
            Text(
              _formatQuantity(currentQuantity),
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800, color: accent),
            ),
            _stepButton(
              Iconsax.add,
              currentQuantity < product.stockQuantity ? accent : Colors.grey,
              currentQuantity < product.stockQuantity
                  ? () => widget.onUpdateCart(baseVariant, 1)
                  : null,
            ),
          ],
        ),
      );
    }

    // Variable-weight item already in cart → quantity + remove
    if (currentQuantity > 0 && product.isVariableWeight) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_formatQuantity(currentQuantity)}${product.unitType}',
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: accent),
          ),
          IconButton(
            icon: Icon(Iconsax.trash, color: AppPalette.danger, size: 20.w),
            onPressed: () => widget.onUpdateCart(baseVariant, -currentQuantity),
          ),
        ],
      );
    }

    // Variable-weight item not yet added → weight entry
    if (product.isVariableWeight) {
      return TextField(
        controller: _amountController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'Enter ${product.unitType}',
          errorText: _errorMsg,
          errorStyle: TextStyle(fontSize: 10.sp, color: AppPalette.danger),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          suffixIcon: IconButton(
            icon: Icon(Iconsax.add_circle5, color: accent, size: 24.w),
            padding: EdgeInsets.zero,
            onPressed: _validateAndAddVariable,
          ),
        ),
        onSubmitted: (_) => _validateAndAddVariable(),
        onChanged: (_) {
          if (_errorMsg != null) setState(() => _errorMsg = null);
        },
      );
    }

    // Default → outlined "Add to cart" button (reference style)
    return SizedBox(
      width: double.infinity,
      height: 40.h,
      child: OutlinedButton(
        onPressed: () => widget.onUpdateCart(baseVariant, 1),
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: accent, width: 1.4),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        ),
        child: Text('Add to cart',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.sp)),
      ),
    );
  }

  Widget _stepButton(IconData icon, Color color, VoidCallback? onTap) {
    return SizedBox(
      width: 40.w,
      height: 40.h,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: color, size: 20.w),
        onPressed: onTap,
      ),
    );
  }
}
