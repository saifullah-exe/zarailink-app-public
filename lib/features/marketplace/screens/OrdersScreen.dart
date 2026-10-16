import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/models/order_models.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/marketplace_providers.dart';
import 'ConfirmedOrder.dart';
import 'StepTracker.dart';

class OrderScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<OrderScreen> createState() => OrderState();
}

class OrderState extends ConsumerState<OrderScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isFarmer = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _checkRole();
  }

  Future<void> _checkRole() async {
    final prefs = await SharedPreferences.getInstance();
    final roles = (prefs.getString('user_roles') ?? '').split(',');
    if (mounted) setState(() => _isFarmer = roles.contains('farmer'));
  }

  void _refreshFarmer() => ref.invalidate(incomingBidsProvider);
  void _refreshBuyer() => ref.invalidate(myOrdersProvider);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.matWhite,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        surfaceTintColor: AppColors.matTransparent,
        elevation: 0,
        toolbarHeight: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.almostBlack,
          unselectedLabelColor: AppColors.matGrey500,
          indicatorColor: AppColors.almostBlack,
          indicatorWeight: 2.5,
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          padding: EdgeInsets.zero,
          labelPadding: EdgeInsets.symmetric(horizontal: 16.w),
          labelStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          unselectedLabelStyle: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            Tab(text: context.tr('tab_active_bids')),
            Tab(text: context.tr('tab_confirmed')),
            Tab(text: context.tr('tab_completed')),
          ],
        ),
      ),
      body: _isFarmer ? _buildFarmerView() : _buildBuyerView(),
    );
  }

  // ── FARMER VIEW ───────────────────────────────────────────────────────────
  Widget _buildFarmerView() {
    return ref.watch(incomingBidsProvider).when(
      data: (allFarmerBids) {
        final pending   = allFarmerBids.where((b) => b.status == 'pending' || b.status == 'countered').toList();
        final accepted  = allFarmerBids.where((b) => b.status == 'accepted').toList();
        final rest      = allFarmerBids.where((b) =>
            b.status != 'pending' && b.status != 'countered' && b.status != 'accepted').toList();

        return RefreshIndicator(
          color: AppColors.forestGreen,
          onRefresh: () async => _refreshFarmer(),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildFarmerBidList(pending, context.tr('no_pending_bids')),
              _buildFarmerBidList(accepted, context.tr('no_confirmed_orders')),
              _buildFarmerBidList(rest, context.tr('no_completed_orders')),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.forestGreen),
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline, size: 48.sp, color: AppColors.matGrey400),
            SizedBox(height: 12.h),
            Text(err.toString(), textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.sp, color: AppColors.matGrey600)),
            SizedBox(height: 16.h),
            TextButton(onPressed: _refreshFarmer, child: Text(context.tr('try_again'))),
          ]),
        ),
      ),
    );
  }

  Widget _buildFarmerBidList(List<FarmerBidModel> bids, String emptyMsg) {
    if (bids.isEmpty) return _emptyState(emptyMsg);
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: bids.length,
      itemBuilder: (_, i) => FarmerIncomingBidCard(bid: bids[i]),
    );
  }

  // ── BUYER VIEW ────────────────────────────────────────────────────────────
  Widget _buildBuyerView() {
    return ref.watch(myOrdersProvider).when(
      data: (data) {
        return RefreshIndicator(
          color: AppColors.forestGreen,
          onRefresh: () async => _refreshBuyer(),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActiveBidsList(data.activeBids),
              _buildConfirmedList(data.confirmedOrders),
              _buildConfirmedList(data.completedOrders),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.forestGreen),
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.error_outline, size: 48.sp, color: AppColors.matGrey400),
            SizedBox(height: 12.h),
            Text(err.toString(), textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.sp, color: AppColors.matGrey600)),
            SizedBox(height: 16.h),
            TextButton(onPressed: _refreshBuyer, child: Text(context.tr('try_again'))),
          ]),
        ),
      ),
    );
  }

  Widget _buildActiveBidsList(List<ActiveBid> bids) {
    if (bids.isEmpty) return _emptyState(context.tr('no_active_bids'));
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: bids.length,
      itemBuilder: (_, i) => ActiveBidCard(bid: bids[i]),
    );
  }

  Widget _buildConfirmedList(List<ConfirmedOrder> orders) {
    if (orders.isEmpty) return _emptyState(context.tr('nothing_yet'));
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: orders.length,
      itemBuilder: (_, i) => ConfirmedOrderCard(order: orders[i]),
    );
  }

  Widget _emptyState(String message) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.inbox_rounded, size: 52.sp, color: AppColors.matGrey400),
        SizedBox(height: 12.h),
        Text(
          message,
          style: TextStyle(fontSize: 15.sp, color: AppColors.matGrey500),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Farmer Incoming Bid Card — shown in farmer's Orders screen
// ─────────────────────────────────────────────────────────────────────────────
class FarmerIncomingBidCard extends StatelessWidget {
  final FarmerBidModel bid;
  const FarmerIncomingBidCard({required this.bid});

  Color get _statusColor {
    switch (bid.status) {
      case 'accepted': return AppColors.forestGreen;
      case 'rejected': return AppColors.red800;
      case 'countered': return AppColors.orange800;
      default: return AppColors.slate400;
    }
  }

  Color get _statusBg {
    switch (bid.status) {
      case 'accepted': return AppColors.green50;
      case 'rejected': return AppColors.red50;
      case 'countered': return AppColors.orange50;
      default: return AppColors.slate100;
    }
  }

  String get _statusLabel {
    if (bid.status.isEmpty) return 'Unknown';
    return bid.status[0].toUpperCase() + bid.status.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [BoxShadow(
          color: AppColors.matBlack.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 3),
        )],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CircleAvatar(
                radius: 23.r,
                backgroundColor: AppColors.forestGreen,
                child: Text(
                  bid.buyerName.isNotEmpty ? bid.buyerName[0].toUpperCase() : 'B',
                  style: TextStyle(
                    fontSize: 18.sp, fontWeight: FontWeight.w700,
                    color: AppColors.matWhite,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(bid.buyerName,
                    style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700,
                        color: AppColors.almostBlack)),
                  SizedBox(height: 2.h),
                  Text('${context.tr('round_n', {'n': '${bid.roundNumber}'})} • ${shortId(bid.id)}',
                    style: TextStyle(fontSize: 11.sp, color: AppColors.matGrey500)),
                ]),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: _statusBg,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(context.trValue(_statusLabel),
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600,
                      color: _statusColor)),
              ),
            ]),
            SizedBox(height: 14.h),
            Row(children: [
              Expanded(child: _PriceCell(label: context.tr('buyers_offer'),
                  value: fmt(bid.buyerOfferPrice))),
              if (bid.agentCounterPrice != null) ...[
                Container(width: 1, height: 36.h, color: AppColors.matGrey200),
                Expanded(child: _PriceCell(label: context.tr('your_counter'),
                    value: fmt(bid.agentCounterPrice!), highlight: true)),
              ],
            ]),
            if (bid.buyerMessage != null && bid.buyerMessage!.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: AppColors.mintCream,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.lightMint),
                ),
                child: Text('"${bid.buyerMessage}"',
                  style: TextStyle(fontSize: 12.sp, color: AppColors.forestGreen,
                      fontStyle: FontStyle.italic)),
              ),
            ],
            SizedBox(height: 14.h),
            Divider(color: AppColors.matGrey100, thickness: 1),
            SizedBox(height: 14.h),
            StepTracker(
              stepLabels: [
                context.tr('step_bid_placed'),
                context.tr('step_reviewed'),
                context.tr('step_resolved'),
              ],
              stepsDone: bid.status == 'pending' ? 1 : bid.status == 'countered' ? 2 : 3,
              isRejected: bid.status == 'rejected',
            ),
          ],
        ),
      ),
    );
  }
}



class ActiveBidCard extends StatelessWidget {
  final ActiveBid bid;

  const ActiveBidCard({required this.bid});

  static const _green = AppColors.forestGreen;

  int get _stepsDone {
    switch (bid.status) {
      case 'pending':
        return 1;
      case 'countered':
        return 2;
      case 'accepted':
        return 3;
      case 'rejected':
        return 3;
      default:
        return 1;
    }
  }

  static const _stepKeys = ['step_placed', 'step_countered', 'step_resolved'];

  Color get _statusColor {
    switch (bid.status) {
      case 'accepted':
        return AppColors.forestGreen;
      case 'rejected':
        return AppColors.red800;
      case 'countered':
        return AppColors.orange800;
      default:
        return AppColors.slate400;
    }
  }

  Color get _statusBg {
    switch (bid.status) {
      case 'accepted':
        return AppColors.green50;
      case 'rejected':
        return AppColors.red50;
      case 'countered':
        return AppColors.orange50;
      default:
        return AppColors.slate100;
    }
  }

  String get _statusLabel {
    if (bid.status.isEmpty) return 'Unknown';
    return bid.status[0].toUpperCase() + bid.status.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LetterAvatar(letter: 'B', color: _green),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('bid_round', {'n': '${bid.roundNumber}'}),
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.almostBlack,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        shortId(bid.id),
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.matGrey500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: _statusBg,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    context.trValue(_statusLabel),
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: _statusColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                Expanded(
                  child: _PriceCell(
                    label: context.tr('your_offer'),
                    value: fmt(bid.buyerOfferPrice),
                  ),
                ),
                if (bid.agentCounterPrice != null) ...[
                  Container(
                    width: 1,
                    height: 36.h,
                    color: AppColors.matGrey200,
                  ),
                  Expanded(
                    child: _PriceCell(
                      label: context.tr('agent_counter'),
                      value: fmt(bid.agentCounterPrice!),
                      highlight: true,
                    ),
                  ),
                ],
              ],
            ),

            if (bid.agentMessage != null && bid.agentMessage!.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: AppColors.mintCream,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppColors.lightMint),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.smart_toy_outlined, size: 14.sp, color: _green),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        bid.agentMessage!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: _green,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: 14.h),
            Divider(color: AppColors.matGrey100, thickness: 1),
            SizedBox(height: 14.h),

            // ── Step tracker ─────────────────────────────────────────
            StepTracker(
              stepLabels: [for (final k in _stepKeys) context.tr(k)],
              stepsDone: _stepsDone,
              isRejected: bid.status == 'rejected',
            ),
          ],
        ),
      ),
    );
  }
}

class LetterAvatar extends StatelessWidget {
  final String letter;
  final Color color;

  const LetterAvatar({required this.letter, required this.color});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 23.r,
      backgroundColor: color,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 18.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.matWhite,
        ),
      ),
    );
  }
}

class _PriceCell extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _PriceCell({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11.sp, color: AppColors.matGrey500),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.forestGreen : AppColors.almostBlack,
            ),
          ),
        ],
      ),
    );
  }
}

String fmt(double price) {
  final formatted = price
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return tr('rs_amount', {'amount': formatted});
}

String shortId(String id) => tr('order_no', {'id': id.substring(0, 8).toUpperCase()});
