import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../../marketplace/models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/BuyDetails.dart';

// Buyer-side market browse — wired to GET /market/listings

class MarketPage extends ConsumerStatefulWidget {
  @override
  ConsumerState<MarketPage> createState() => MarketState();
}

class MarketState extends ConsumerState<MarketPage> {
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  int _selectedCategory = 0;
  final TextEditingController _searchController = TextEditingController();
  final List<String> _categories = ['All', 'Grains', 'Fruits', 'Seeds', 'Fertilizer'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(marketListingsProvider);
  }

  List<MarketListing> _filtered(List<MarketListing> all) {
    var list = all;
    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((l) => l.cropType.toLowerCase().contains(query)).toList();
    }
    if (_selectedCategory > 0) {
      final cat = _categories[_selectedCategory].toLowerCase();
      list = list.where((l) => l.cropType.toLowerCase().contains(cat)).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(child: Column(children: [
        // Header
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 4.h),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
            Text('Market', style: TextStyle(fontSize: 26.sp,
                fontWeight: FontWeight.w800, color: _textDark)),
            IconButton(icon: Icon(Icons.refresh_rounded, color: _green, size: 22.sp),
                onPressed: _refresh),
          ]),
        ),

        // Search
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search crops...',
              hintStyle: TextStyle(color: _textGrey, fontSize: 14.sp),
              prefixIcon: Icon(Icons.search, color: _textGrey, size: 20.sp),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(icon: Icon(Icons.clear, size: 18.sp, color: _textGrey),
                  onPressed: () { _searchController.clear(); setState(() {}); })
                  : null,
              filled: true, fillColor: AppColors.matWhite,
              contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: _border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: _border)),
            ),
          ),
        ),

        // Category chips
        SizedBox(height: 42.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => SizedBox(width: 8.w),
              itemBuilder: (_, i) {
                final selected = _selectedCategory == i;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: selected ? _green : AppColors.matWhite,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: selected ? _green : _border),
                    ),
                    child: Text(_categories[i], style: TextStyle(fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: selected ? AppColors.matWhite : _textGrey)),
                  ),
                );
              },
            )),
        SizedBox(height: 8.h),

        // Listings
        Expanded(
          child: ref.watch(marketListingsProvider).when(
            data: (data) {
              final items = _filtered(data.items);
              if (items.isEmpty) {
                return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.storefront_outlined, size: 52.sp,
                      color: AppColors.matGrey300),
                  SizedBox(height: 12.h),
                  Text('No listings found', style: TextStyle(fontSize: 15.sp,
                      color: AppColors.matGrey500)),
                ]));
              }
              return RefreshIndicator(
                color: AppColors.forestGreen,
                onRefresh: _refresh,
                child: GridView.builder(
                  padding: EdgeInsets.all(16.w),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, childAspectRatio: 0.72,
                    crossAxisSpacing: 12.w, mainAxisSpacing: 12.h),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _ListingCard(listing: items[i]),
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.forestGreen),
            ),
            error: (err, stack) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 44.sp, color: AppColors.matGrey400),
                  SizedBox(height: 10.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32.w),
                    child: Text(err.toString(), textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13.sp, color: AppColors.matGrey600)),
                  ),
                  SizedBox(height: 12.h),
                  TextButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      ])),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final MarketListing listing;
  const _ListingCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    final price = listing.unitPricePkr.toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => BuyProductDetails(item: {
            'id': listing.id,
            'name': listing.displayName,
            'price': price,
            'quantity': '${listing.quantityMaund.toStringAsFixed(0)} maund',
            'photo': listing.imageUrl ?? '',
            'location': listing.pickupLocation ?? '',
            'farmer': listing.farmerName ?? '',
            'grade': listing.qualityGrade,
          }))),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.matWhite,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.slate200),
          boxShadow: [BoxShadow(color: AppColors.matBlack.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
            child: listing.imageUrl?.isNotEmpty == true
                ? Image.network(listing.imageUrl!, height: 110.h,
                width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder())
                : _placeholder(),
          ),
          Expanded(child: Padding(
            padding: EdgeInsets.all(10.w),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
              Text(listing.cropType, style: TextStyle(fontSize: 13.sp,
                  fontWeight: FontWeight.w700, color: AppColors.almostBlack),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              if (listing.variety != null)
                Text(listing.variety!, style: TextStyle(fontSize: 11.sp,
                    color: AppColors.slate500), maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              Text('Rs. $price/maund', style: TextStyle(fontSize: 13.sp,
                  fontWeight: FontWeight.w800, color: AppColors.pineGreen)),
              Row(children: [
                Icon(Icons.inventory_2_outlined, size: 11.sp,
                    color: AppColors.slate500),
                SizedBox(width: 3.w),
                Text('${listing.quantityMaund.toStringAsFixed(0)} maund',
                    style: TextStyle(fontSize: 11.sp,
                        color: AppColors.slate500)),
              ]),
              if (listing.agentAutoNegotiate)
                Container(padding: EdgeInsets.symmetric(
                    horizontal: 6.w, vertical: 2.h),
                    decoration: BoxDecoration(color: AppColors.green50,
                        borderRadius: BorderRadius.circular(6.r)),
                    child: Text('🤖 Auto-Negotiate', style: TextStyle(
                        fontSize: 9.sp, color: AppColors.forestGreen,
                        fontWeight: FontWeight.w600))),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _placeholder() => Container(height: 110.h, width: double.infinity,
      color: AppColors.bone,
      child: Icon(Icons.eco_rounded, size: 32.sp, color: AppColors.matGrey300));
}