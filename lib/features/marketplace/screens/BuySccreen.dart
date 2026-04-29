import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import 'package:zarailink_app/features/marketplace/screens/BuyDetails.dart';

class Buyscreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => BuyState();
}

class BuyState extends State<Buyscreen> {
  // ── Dummy Data ──
  final List<Map<String, String>> data = [
    {
      "photo": "assets/images/wheatcrop.jpg",
      "name": "Premium Wheat",
      "quantity": "50 maunds",
      "price": "5000",
    },
    {
      "photo": "assets/images/mazie.webp",
      "name": "Basanti Rice",
      "quantity": "30 maunds",
      "price": "4500",
    },
  ];

  // ── State ──
  int _selectedCategory = 0;
  int _selectedNavIndex = 1; // Market is active
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = [
    'All',
    'Grains',
    'Fruits',
    'Seeds',
    'Fertilizer',
  ];

  static const Color _green = AppColors.pineGreen;
  static const Color _greenLight = AppColors.green50;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;
  static const Color _bg = AppColors.floralWhite;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(),

                  SizedBox(height: 16.h),

                  _buildCategoryChips(),

                  SizedBox(height: 18.h),

                  _buildProductGrid(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Search Bar
  // ─────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      height: 48.h,
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _border),
      ),
      child: TextField(
        controller: _searchController,
        style: TextStyle(fontSize: 14.sp, color: _textDark),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14.w,
            vertical: 13.h,
          ),
          hintText: 'Search crops, seeds, machinery...',
          hintStyle: TextStyle(fontSize: 13.sp, color: _textGrey),
          prefixIcon: Icon(Icons.search_rounded, color: _textGrey, size: 20.sp),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Category Chips
  // ─────────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_categories.length, (i) {
          final isSelected = _selectedCategory == i;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategory = i),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors
                            .wheat // warm tan for "All"
                      : AppColors.matWhite,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isSelected ? AppColors.wheat : _border,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  _categories[i],
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: _textDark,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Product Grid
  // ─────────────────────────────────────────────
  Widget _buildProductGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: data.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 12.h,
        mainAxisExtent: 260.h,
      ),
      itemBuilder: (context, index) {
        return _buildProductCard(data[index]);
      },
    );
  }

  // ─────────────────────────────────────────────
  // Product Card
  // ─────────────────────────────────────────────
  Widget _buildProductCard(Map<String, String> item) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Product Image ──
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
            child: Image.asset(
              item['photo']!,
              height: 130.h,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 130.h,
                color: AppColors.bone,
                child: Center(
                  child: Icon(
                    Icons.image_rounded,
                    color: _textGrey,
                    size: 32.sp,
                  ),
                ),
              ),
            ),
          ),

          // ── Info ──
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name
                Text(
                  item['name']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                SizedBox(height: 3.h),
                // Price
                Text(
                  'Rs. ${item['price']} / 40kg',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
                SizedBox(height: 3.h),
                // Quantity as location-style info
                Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 11.sp,
                      color: _textGrey,
                    ),
                    SizedBox(width: 3.w),
                    Text(
                      item['quantity']!,
                      style: TextStyle(fontSize: 11.sp, color: _textGrey),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                // View Button
                SizedBox(
                  width: double.infinity,
                  height: 32.h,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BuyProductDetails(item: item),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: AppColors.matWhite,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    child: Text(
                      'View',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
