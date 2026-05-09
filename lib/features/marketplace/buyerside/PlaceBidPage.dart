import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class PlaceBidPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const PlaceBidPage({Key? key, required this.product}) : super(key: key);

  @override
  State<PlaceBidPage> createState() => _PlaceBidPageState();
}

class _PlaceBidPageState extends State<PlaceBidPage> {
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;
  static const Color _bg = AppColors.floralWhite;
  static const double _platformFeeRate = 0.01;

  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;

  double _offerPrice = 0;
  double _quantity = 0;

  @override
  void initState() {
    super.initState();
    final double asking = (widget.product['askingPrice'] as double?) ?? 315.0;
    final int minOrder = (widget.product['minOrder'] as int?) ?? 1000;
    _offerPrice = asking - 5;
    _quantity = minOrder.toDouble() * 5;
    _priceController = TextEditingController(text: _offerPrice.toInt().toString());
    _quantityController = TextEditingController(text: _quantity.toInt().toString());
  }

  @override
  void dispose() {
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  double get _subtotal => _offerPrice * _quantity;
  double get _platformFee => _subtotal * _platformFeeRate;
  double get _total => _subtotal + _platformFee;

  void _onPriceChanged(String val) {
    setState(() => _offerPrice = double.tryParse(val) ?? _offerPrice);
  }

  void _onQtyChanged(String val) {
    setState(() => _quantity = double.tryParse(val) ?? _quantity);
  }

  @override
  Widget build(BuildContext context) {
    final double asking = (widget.product['askingPrice'] as double?) ?? 315.0;
    final double mktMin = (widget.product['marketMin'] as double?) ?? (asking * 0.97);
    final double mktMax = (widget.product['marketMax'] as double?) ?? (asking * 1.03);
    final int minOrder = (widget.product['minOrder'] as int?) ?? 1000;
    final String unit = (widget.product['unit'] as String?) ?? '/ kg';
    final String name = (widget.product['name'] as String?) ?? 'Product';
    final String badge = (widget.product['badge'] as String?) ?? 'Premium';
    final String location = (widget.product['location'] as String?) ?? 'Pakistan';
    final String image = (widget.product['image'] as String?) ?? '';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: _border,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _textDark, size: 22.sp),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Place Bid',
          style: TextStyle(
            fontSize: 17.sp,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            _buildProductImage(image, name, badge, location, asking, unit),
            SizedBox(height: 20.h),
            // Offer Price
            _buildLabel('Offer Price'),
            SizedBox(height: 8.h),
            _buildPriceField(unit),
            SizedBox(height: 6.h),
            Text(
              'Suggested market range: Rs. ${mktMin.toInt()} – ${mktMax.toInt()}',
              style: TextStyle(fontSize: 11.sp, color: _textGrey),
            ),
            SizedBox(height: 16.h),
            // Quantity
            _buildLabel('Quantity Requested'),
            SizedBox(height: 8.h),
            _buildQuantityField(),
            SizedBox(height: 6.h),
            Text(
              'Minimum order: $minOrder kg',
              style: TextStyle(fontSize: 11.sp, color: _textGrey),
            ),
            SizedBox(height: 20.h),
            // Summary
            _buildSummaryCard(),
            SizedBox(height: 24.h),
            // Submit Button
            _buildSubmitButton(),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Product Info Block
  // ─────────────────────────────────────────────
  Widget _buildProductImage(
    String image, String name, String badge, String location, double asking, String unit,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
            child: Image.asset(
              image,
              height: 200.h,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 200.h,
                color: AppColors.bone,
                child: Icon(Icons.image, color: _textGrey, size: 48.sp),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                      decoration: BoxDecoration(
                        color: AppColors.orange50,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.orange800,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 13.sp, color: _textGrey),
                    SizedBox(width: 3.w),
                    Text(location, style: TextStyle(fontSize: 12.sp, color: _textGrey)),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Asking Price',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      'Rs. ${asking.toInt()} ${unit.trim()}',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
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

  // ─────────────────────────────────────────────
  // Label
  // ─────────────────────────────────────────────
  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
        color: _textDark,
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Price Field
  // ─────────────────────────────────────────────
  Widget _buildPriceField(String unit) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              style: TextStyle(fontSize: 15.sp, color: _textDark, fontWeight: FontWeight.w500),
              onChanged: _onPriceChanged,
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                hintText: 'Rs. 0',
                hintStyle: TextStyle(color: _textGrey),
                prefixText: 'Rs.  ',
                prefixStyle: TextStyle(fontSize: 15.sp, color: _textDark, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Text(
              unit.trim(),
              style: TextStyle(fontSize: 13.sp, color: _textGrey, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Quantity Field
  // ─────────────────────────────────────────────
  Widget _buildQuantityField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              style: TextStyle(fontSize: 15.sp, color: _textDark, fontWeight: FontWeight.w500),
              onChanged: _onQtyChanged,
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                hintText: '0',
                hintStyle: TextStyle(color: _textGrey),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Text(
              'kg',
              style: TextStyle(fontSize: 13.sp, color: _textGrey, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Summary Card
  // ─────────────────────────────────────────────
  Widget _buildSummaryCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.mintCream,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.lightMint),
      ),
      child: Column(
        children: [
          _buildSummaryRow('Subtotal', 'Rs. ${_subtotal.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}'),
          SizedBox(height: 8.h),
          _buildSummaryRow('Platform Fee (1%)', 'Rs. ${_platformFee.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}'),
          SizedBox(height: 12.h),
          Divider(color: AppColors.lightMint, thickness: 1),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Bid Value',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              Text(
                'Rs. ${_total.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13.sp, color: _textGrey)),
        Text(
          value,
          style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: _textDark),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Submit Button
  // ─────────────────────────────────────────────
  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: ElevatedButton.icon(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bid submitted successfully!')),
          );
          Navigator.pop(context);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: AppColors.matWhite,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
        ),
        icon: Icon(Icons.check_circle_outline, size: 20.sp),
        label: Text(
          'Submit Bid',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
