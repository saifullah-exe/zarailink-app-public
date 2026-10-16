import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/marketplace_providers.dart';
import '../models/negotiation_models.dart';
import '../models/order_models.dart';
import '../screens/BuyDetails.dart';

class HomePage extends ConsumerStatefulWidget {
  @override
  ConsumerState<HomePage> createState() => HomeState();
}

class HomeState extends ConsumerState<HomePage> {
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  String _userName = 'there';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final name = await StorageService.instance.getUserName();
    if (mounted && name != null && name.isNotEmpty) {
      setState(() => _userName = name.split(' ').first);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGreeting(),
              SizedBox(height: 20.h),
              _buildStatsRow(),
              SizedBox(height: 12.h),
              _buildTotalSpentCard(),
              SizedBox(height: 20.h),
              _buildRecommendedSection(),
              SizedBox(height: 80.h),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Greeting
  // ─────────────────────────────────────────────
  Widget _buildGreeting() {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? context.tr('good_morning') :
                     hour < 17 ? context.tr('good_afternoon') : context.tr('good_evening');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(greeting, style: TextStyle(fontSize: 14.sp, color: _textGrey)),
      SizedBox(height: 2.h),
      Text(context.tr('welcome_back_name', {'name': _userName}), style: TextStyle(fontSize: 24.sp,
          color: _textDark, fontWeight: FontWeight.w700)),
    ]);
  }

  // ─────────────────────────────────────────────
  // Stats Row (Live from API)
  // ─────────────────────────────────────────────
  Widget _buildStatsRow() {
    final ordersAsync = ref.watch(myOrdersProvider);

    return ordersAsync.when(
      data: (data) {
        final activeBids = data.activeBids.length;
        final pendingOrders = data.confirmedOrders.length;
        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.gavel_rounded,
                iconBg: AppColors.mintCream,
                iconColor: _green,
                value: '$activeBids',
                label: context.tr('active_bids'),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildStatCard(
                icon: Icons.local_shipping_outlined,
                iconBg: AppColors.orange50,
                iconColor: AppColors.orange800,
                value: '$pendingOrders',
                label: context.tr('confirmed_orders'),
              ),
            ),
          ],
        );
      },
      loading: () => Row(
        children: [
          Expanded(child: _buildStatCard(icon: Icons.gavel_rounded, iconBg: AppColors.mintCream, iconColor: _green, value: '...', label: context.tr('active_bids'))),
          SizedBox(width: 12.w),
          Expanded(child: _buildStatCard(icon: Icons.local_shipping_outlined, iconBg: AppColors.orange50, iconColor: AppColors.orange800, value: '...', label: context.tr('confirmed_orders'))),
        ],
      ),
      error: (_, __) => Row(
        children: [
          Expanded(child: _buildStatCard(icon: Icons.gavel_rounded, iconBg: AppColors.mintCream, iconColor: _green, value: '-', label: context.tr('active_bids'))),
          SizedBox(width: 12.w),
          Expanded(child: _buildStatCard(icon: Icons.local_shipping_outlined, iconBg: AppColors.orange50, iconColor: AppColors.orange800, value: '-', label: context.tr('confirmed_orders'))),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.all(14.w),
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
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: iconColor, size: 20.sp),
          ),
          SizedBox(height: 10.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w700,
              color: _textDark,
              height: 1.0,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(fontSize: 12.sp, color: _textGrey),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Total Spent Card (live from API)
  // ─────────────────────────────────────────────
  Widget _buildTotalSpentCard() {
    final ordersAsync = ref.watch(myOrdersProvider);

    return Container(
      padding: EdgeInsets.all(16.w),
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
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: AppColors.orange50,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(Icons.receipt_long_outlined,
                color: AppColors.orange800, size: 20.sp),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ordersAsync.when(
                  data: (data) {
                    double total = 0;
                    for (final o in data.completedOrders) total += o.totalPrice;
                    for (final o in data.confirmedOrders) total += o.totalPrice;
                    
                    final formatted = total == 0
                        ? 'Rs 0'
                        : total >= 1000000
                            ? 'Rs ${(total / 1000000).toStringAsFixed(1)}M'
                            : total >= 1000
                                ? 'Rs ${(total / 1000).toStringAsFixed(0)}K'
                                : 'Rs ${total.toStringAsFixed(0)}';
                    return Text(
                      formatted,
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    );
                  },
                  loading: () => SizedBox(
                    height: 20.h,
                    width: 60.w,
                    child: const LinearProgressIndicator(color: AppColors.forestGreen),
                  ),
                  error: (_, __) => Text(
                    'Rs -',
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                ),
                Text(
                  context.tr('total_spent'),
                  style: TextStyle(fontSize: 12.sp, color: _textGrey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Recommended for You
  // ─────────────────────────────────────────────
  Widget _buildRecommendedSection() {
    final listingsAsync = ref.watch(marketListingsProvider);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('recommended'), style: TextStyle(fontSize: 18.sp,
          fontWeight: FontWeight.w700, color: _textDark)),
      SizedBox(height: 14.h),
      listingsAsync.when(
        data: (data) {
          final items = data.items;
          if (items.isEmpty) {
            return SizedBox(height: 100.h, child: Center(
                child: Text(context.tr('no_listings'), style: TextStyle(
                    fontSize: 13.sp, color: _textGrey))));
          }
          return SizedBox(height: 220.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => SizedBox(width: 12.w),
                itemBuilder: (_, i) => _LiveCard(listing: items[i]),
              ));
        },
        loading: () => SizedBox(height: 180.h,
            child: const Center(child: CircularProgressIndicator(
                color: AppColors.forestGreen))),
        error: (_, __) => SizedBox(height: 100.h, child: Center(
            child: Text(context.tr('listings_failed'), style: TextStyle(
                fontSize: 13.sp, color: AppColors.errorColor)))),
      ),
    ]);
  }
}


// ── Live listing card for Recommended section ─────────────────
class _LiveCard extends StatelessWidget {
  final MarketListing listing;
  const _LiveCard({required this.listing});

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
            'quantity': context.tr('qty_maund', {'qty': listing.quantityMaund.toStringAsFixed(0)}),
            'photo': listing.imageUrl ?? '',
            'location': listing.pickupLocation ?? '',
            'farmer': listing.farmerName ?? '',
            'grade': listing.qualityGrade,
          }))),
      child: Container(
        width: 170.w,
        decoration: BoxDecoration(color: AppColors.matWhite,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.slate200),
            boxShadow: [BoxShadow(color: AppColors.matBlack.withOpacity(0.04),
                blurRadius: 8, offset: const Offset(0, 2))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
            child: listing.imageUrl?.isNotEmpty == true
                ? Image.network(listing.imageUrl!, height: 110.h,
                width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _ph())
                : _ph(),
          ),
          Padding(padding: EdgeInsets.all(10.w),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            Text(listing.displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600,
                    color: AppColors.almostBlack)),
            SizedBox(height: 4.h),
            if (listing.pickupLocation?.isNotEmpty == true)
              Row(children: [
                Icon(Icons.location_on_outlined, size: 11.sp,
                    color: AppColors.slate500),
                SizedBox(width: 2.w),
                Expanded(child: Text(listing.pickupLocation!, maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.sp,
                        color: AppColors.slate500))),
              ]),
            SizedBox(height: 5.h),
            Text(context.tr('price_per_maund_short', {'price': '$price'}), style: TextStyle(fontSize: 13.sp,
                fontWeight: FontWeight.w700, color: AppColors.pineGreen)),
          ])),
        ]),
      ),
    );
  }

  Widget _ph() => Container(height: 110.h, width: double.infinity,
      color: AppColors.bone,
      child: Icon(Icons.eco_rounded, size: 28.sp, color: AppColors.matGrey300));
}