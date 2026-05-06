import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import 'PlaceBidPage.dart';

class MarketPage extends StatefulWidget {
  State<StatefulWidget> createState() => MarketState();
}

class MarketState extends State<MarketPage> {
  // ── Color aliases ──
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  int _selectedCategory = 0;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = [
    'All', 'Grains', 'Fruits', 'Seeds', 'Fertilizer',
  ];

  // ── Dummy Products ──
  final List<Map<String, dynamic>> _products = [
    {
      'image': 'assets/images/wheatcrop.jpg',
      'badge': 'Premium Grade',
      'name': 'Golden Wheat',
      'price': '4,500',
      'unit': '/ 40kg',
      'location': 'Multan, Punjab',
      'askingPrice': 4500.0,
      'minOrder': 1000,
      'marketMin': 4200.0,
      'marketMax': 4800.0,
      'category': 'Grains',
    },
    {
      'image': 'assets/images/mazie.webp',
      'badge': 'Export Quality',
      'name': 'Chaunsa Mango',
      'price': '3,200',
      'unit': '/ 10kg',
      'location': 'Rahim Yar Khan',
      'askingPrice': 3200.0,
      'minOrder': 500,
      'marketMin': 3000.0,
      'marketMax': 3500.0,
      'category': 'Fruits',
    },
    {
      'image': 'assets/images/wheatcrop.jpg',
      'badge': 'Raw Material',
      'name': 'Raw Cotton',
      'price': '8,500',
      'unit': '/ 40kg',
      'location': 'Sukkur, Sindh',
      'askingPrice': 8500.0,
      'minOrder': 2000,
      'marketMin': 8000.0,
      'marketMax': 9000.0,
      'category': 'Grains',
    },
    {
      'image': 'assets/images/mazie.webp',
      'badge': 'Urea 46% N',
      'name': 'DAP Fertilizer',
      'price': '12,000',
      'unit': '/ Bag',
      'location': 'Lahore, Punjab',
      'askingPrice': 12000.0,
      'minOrder': 10,
      'marketMin': 11500.0,
      'marketMax': 12500.0,
      'category': 'Fertilizer',
    },
  ];

  List<Map<String, dynamic>> get _filtered {
    if (_selectedCategory == 0) return _products;
    final cat = _categories[_selectedCategory];
    return _products.where((p) => p['category'] == cat).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchBar(),
                    SizedBox(height: 14.h),
                    _buildCategoryChips(),
                    SizedBox(height: 18.h),
                    _buildTrendingHeader(),
                    SizedBox(height: 12.h),
                    _buildProductGrid(),
                  ],
                ),
              ),
            ),
          ],
        ),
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
          contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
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
                  color: isSelected ? _green : AppColors.matWhite,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isSelected ? _green : _border,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  _categories[i],
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.matWhite : _textDark,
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
  // Trending Header
  // ─────────────────────────────────────────────
  Widget _buildTrendingHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Trending Now',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        GestureDetector(
          onTap: () {},
          child: Row(
            children: [
              Text(
                'See all',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.soilBrown,
                ),
              ),
              Icon(Icons.chevron_right, size: 16.sp, color: AppColors.soilBrown),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Product Grid
  // ─────────────────────────────────────────────
  Widget _buildProductGrid() {
    final items = _filtered;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40.h),
          child: Text(
            'No products found',
            style: TextStyle(fontSize: 14.sp, color: _textGrey),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 12.h,
        mainAxisExtent: 270.h,
      ),
      itemBuilder: (context, index) => _buildProductCard(items[index]),
    );
  }

  // ─────────────────────────────────────────────
  // Product Card
  // ─────────────────────────────────────────────
  Widget _buildProductCard(Map<String, dynamic> item) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlaceBidPage(product: item),
          ),
        );
      },
      child: Container(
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
            // Image + heart
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
                  child: Image.asset(
                    item['image'] as String,
                    height: 140.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 140.h,
                      color: AppColors.bone,
                      child: Center(child: Icon(Icons.image_rounded, color: _textGrey, size: 32.sp)),
                    ),
                  ),
                ),
                Positioned(
                  top: 8.h,
                  right: 8.w,
                  child: Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      color: AppColors.matWhite.withOpacity(0.9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.favorite_border, size: 16.sp, color: _textGrey),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['badge'] as String,
                    style: TextStyle(fontSize: 10.sp, color: _textGrey, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    item['name'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Rs. ${item['price']} ${item['unit']}',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 11.sp, color: _textGrey),
                      SizedBox(width: 2.w),
                      Expanded(
                        child: Text(
                          item['location'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.sp, color: _textGrey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}