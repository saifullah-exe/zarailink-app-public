import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import 'BuyDetails.dart';

// ============================================================
// BuyScreen — Farmer-side "Browse Market" tab
// Fetches live listings from GET /api/v1/market/listings
// ============================================================

class Buyscreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<Buyscreen> createState() => BuyState();
}

class BuyState extends ConsumerState<Buyscreen> {
  // ── API state ──
  String? _selectedCategory; // null = All
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Categories mapping: display label → API value (null = no filter)
  final List<_Category> _categories = [
    _Category('All', null),
    _Category('Grains', 'grains'),
    _Category('Fruits', 'fruits'),
    _Category('Vegetables', 'vegetables'),
    _Category('Livestock', 'livestock'),
  ];
  int _selectedCategoryIndex = 0;

  static const Color _green      = AppColors.pineGreen;
  static const Color _textDark   = AppColors.almostBlack;
  static const Color _textGrey   = AppColors.slate500;
  static const Color _border     = AppColors.slate200;
  static const Color _bg         = AppColors.floralWhite;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(marketListingsProvider);
  }

  void _onCategoryTap(int index) {
    setState(() {
      _selectedCategoryIndex = index;
      _selectedCategory = _categories[index].apiValue;
    });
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
                  _buildListingGrid(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Search Bar ───────────────────────────────────────────────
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
          contentPadding:
              EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
          hintText: context.tr('search_market_hint'),
          hintStyle: TextStyle(fontSize: 13.sp, color: _textGrey),
          prefixIcon:
              Icon(Icons.search_rounded, color: _textGrey, size: 20.sp),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.close_rounded, size: 18.sp, color: _textGrey),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  // ─── Category Chips ───────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_categories.length, (i) {
          final isSelected = _selectedCategoryIndex == i;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () => _onCategoryTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.wheat : AppColors.matWhite,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isSelected ? AppColors.wheat : _border,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  context.trValue(_categories[i].label),
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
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

  // ─── Listings Grid ────────────────────────────────────────────
  Widget _buildListingGrid() {
    return ref.watch(marketListingsProvider).when(
      data: (data) {
        // Data
        final allItems = data.items;
        var items = allItems;
        
        if (_selectedCategory != null) {
          items = items.where((l) => l.category == _selectedCategory || l.cropType.toLowerCase() == _selectedCategory).toList();
        }

        if (_searchQuery.isNotEmpty) {
          items = items.where((l) {
            return l.cropType.toLowerCase().contains(_searchQuery) ||
                (l.variety?.toLowerCase().contains(_searchQuery) ?? false) ||
                (l.farmerName?.toLowerCase().contains(_searchQuery) ?? false);
          }).toList();
        }

        if (items.isEmpty) {
          return SizedBox(
            height: 240.h,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.storefront_outlined,
                      size: 52.sp, color: AppColors.matGrey300),
                  SizedBox(height: 12.h),
                  Text(
                    context.tr('no_listings_found'),
                    style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.matGrey500),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    context.tr('try_other_filter'),
                    style: TextStyle(
                        fontSize: 13.sp, color: AppColors.matGrey400),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.forestGreen,
          onRefresh: _refresh,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12.w,
              mainAxisSpacing: 12.h,
              mainAxisExtent: 270.h,
            ),
            itemBuilder: (context, index) =>
                _buildProductCard(items[index]),
          ),
        );
      },
      loading: () => SizedBox(
        height: 300.h,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.forestGreen),
        ),
      ),
      error: (err, stack) {
        final errStr = err.toString();
        final isForbidden = errStr.contains('Forbidden') || errStr.contains('403');
        
        return SizedBox(
          height: 240.h,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isForbidden ? Icons.lock_outline_rounded : Icons.error_outline,
                  size: 44.sp,
                  color: isForbidden ? AppColors.orange800 : AppColors.matGrey400,
                ),
                SizedBox(height: 10.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Text(
                    isForbidden
                        ? context.tr('buyers_only')
                        : errStr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13.sp, color: AppColors.matGrey600),
                  ),
                ),
                SizedBox(height: 12.h),
                if (!isForbidden)
                  TextButton(
                    onPressed: _refresh,
                    child: Text(context.tr('try_again')),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Product Card ─────────────────────────────────────────────
  Widget _buildProductCard(MarketListing listing) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BuyProductDetails(item: {
              'id':       listing.id,
              'name':     listing.displayName,
              'price':    listing.unitPricePkr.toStringAsFixed(0),
              'quantity': '${listing.quantityAvailableMaund.toStringAsFixed(0)} maunds',
              'unit':     'maund',
              'location': listing.pickupLocation ?? '',
              'photo':    listing.imageUrl ?? '',
              'farmer':   listing.farmerName ?? '',
              'grade':    listing.qualityGrade,
              'category': listing.category,
            }),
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
            // ── Product Image ──
            ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
              child: listing.imageUrl != null
                  ? Image.network(
                      listing.imageUrl!,
                      height: 130.h,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                      loadingBuilder: (_, child, prog) =>
                          prog == null ? child : _placeholder(),
                    )
                  : _placeholder(),
            ),

            // ── Info ──
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name
                  Text(
                    listing.displayName,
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
                    listing.formattedPrice,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forestGreen,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  // Quantity available
                  Row(
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 11.sp, color: _textGrey),
                      SizedBox(width: 3.w),
                      Text(
                        context.tr('qty_maunds', {'qty': listing.quantityAvailableMaund.toStringAsFixed(0)}),
                        style:
                            TextStyle(fontSize: 11.sp, color: _textGrey),
                      ),
                    ],
                  ),
                  if (listing.agentAutoNegotiate) ...[
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Icon(Icons.smart_toy_outlined,
                            size: 11.sp, color: AppColors.pineGreen),
                        SizedBox(width: 3.w),
                        Text(
                          'ZaraiAgent',
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: AppColors.pineGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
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
                            builder: (_) => BuyProductDetails(item: {
                              'id':       listing.id,
                              'name':     listing.displayName,
                              'price':    listing.unitPricePkr.toStringAsFixed(0),
                              'quantity': '${listing.quantityAvailableMaund.toStringAsFixed(0)} maunds',
                              'unit':     'maund',
                              'location': listing.pickupLocation ?? '',
                              'photo':    listing.imageUrl ?? '',
                              'farmer':   listing.farmerName ?? '',
                              'grade':    listing.qualityGrade,
                              'category': listing.category,
                            }),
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
                        context.tr('view'),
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
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      height: 130.h,
      color: AppColors.bone,
      child: Center(
        child: Icon(Icons.eco_rounded,
            color: AppColors.matGrey400, size: 32.sp),
      ),
    );
  }
}

class _Category {
  final String label;
  final String? apiValue;
  const _Category(this.label, this.apiValue);
}
