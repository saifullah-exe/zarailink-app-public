import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../../marketplace/models/order_models.dart';
import '../providers/marketplace_providers.dart';
import '../../marketplace/screens/NegotiationThreadScreen.dart';
import '../../marketplace/screens/StepTracker.dart';

// Buyer bids/orders page — wired to GET /market/my-orders
// Shows legacy bid history and confirmed orders.

class BidsPage extends ConsumerStatefulWidget {
  @override
  ConsumerState<BidsPage> createState() => BidsState();
}

class BidsState extends ConsumerState<BidsPage> with SingleTickerProviderStateMixin {
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;

  late TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(myOrdersProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        elevation: 0,
        title: Text('My Bids & Orders', style: TextStyle(fontSize: 18.sp,
            fontWeight: FontWeight.w800, color: _textDark)),
        actions: [
          IconButton(icon: Icon(Icons.refresh_rounded, size: 22.sp, color: _textDark),
              onPressed: _refresh),
        ],
        bottom: TabBar(
          controller: _tab,
          labelColor: _textDark,
          unselectedLabelColor: AppColors.matGrey500,
          indicatorColor: AppColors.forestGreen,
          indicatorWeight: 2.5,
          tabs: const [
            Tab(text: 'Active Bids'),
            Tab(text: 'Confirmed'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: ref.watch(myOrdersProvider).when(
        data: (data) {
          return RefreshIndicator(
            color: AppColors.forestGreen,
            onRefresh: _refresh,
            child: TabBarView(controller: _tab, children: [
              _BidList(bids: data.activeBids),
              _OrderList(orders: data.confirmedOrders, label: 'No confirmed orders yet.'),
              _OrderList(orders: data.completedOrders, label: 'No completed orders yet.'),
            ]),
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
              TextButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Active bids list ──────────────────────────────────────────
class _BidList extends StatelessWidget {
  final List<ActiveBid> bids;
  const _BidList({required this.bids});

  @override
  Widget build(BuildContext context) {
    if (bids.isEmpty) return _empty('No active bids right now.');
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: bids.length,
      itemBuilder: (_, i) => _BidCard(bid: bids[i]),
    );
  }
}

class _BidCard extends StatelessWidget {
  final ActiveBid bid;
  const _BidCard({required this.bid});

  Color get _color {
    switch (bid.status) {
      case 'accepted': return AppColors.forestGreen;
      case 'rejected': return AppColors.red800;
      case 'countered': return AppColors.orange800;
      default: return AppColors.slate400;
    }
  }

  Color get _bg {
    switch (bid.status) {
      case 'accepted': return AppColors.green50;
      case 'rejected': return AppColors.red50;
      case 'countered': return AppColors.orange50;
      default: return AppColors.slate100;
    }
  }

  int get _steps {
    switch (bid.status) {
      case 'pending': return 1;
      case 'countered': return 2;
      case 'accepted':
      case 'rejected': return 3;
      default: return 1;
    }
  }

  static const _stepLabels = ['Placed', 'Countered', 'Resolved'];

  @override
  Widget build(BuildContext context) {
    final price = bid.buyerOfferPrice.toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    final status = bid.status[0].toUpperCase() + bid.status.substring(1);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(color: AppColors.matWhite,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [BoxShadow(color: AppColors.matBlack.withOpacity(0.05),
              blurRadius: 10, offset: const Offset(0, 3))]),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 20.r, backgroundColor: AppColors.green50,
                child: Icon(Icons.gavel_rounded, size: 18.sp,
                    color: AppColors.forestGreen)),
            SizedBox(width: 12.w),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text('Bid Round ${bid.roundNumber}', style: TextStyle(
                  fontSize: 15.sp, fontWeight: FontWeight.w700,
                  color: AppColors.almostBlack)),
              Text('#${bid.id.length > 8 ? bid.id.substring(0, 8).toUpperCase() : bid.id}',
                  style: TextStyle(fontSize: 11.sp, color: AppColors.matGrey500)),
            ])),
            Container(padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(color: _bg,
                    borderRadius: BorderRadius.circular(20.r)),
                child: Text(status, style: TextStyle(fontSize: 12.sp,
                    fontWeight: FontWeight.w600, color: _color))),
          ]),
          SizedBox(height: 12.h),
          Row(children: [
            Expanded(child: _cell('Your Offer', 'Rs. $price')),
            if (bid.agentCounterPrice != null) ...[
              Container(width: 1, height: 36.h, color: AppColors.matGrey200),
              Expanded(child: _cell('Agent Counter',
                  'Rs. ${bid.agentCounterPrice!.toStringAsFixed(0)}',
                  highlight: true)),
            ],
          ]),
          if (bid.agentMessage?.isNotEmpty == true) ...[
            SizedBox(height: 10.h),
            Container(width: double.infinity, padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(color: AppColors.mintCream,
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: AppColors.lightMint)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Icon(Icons.smart_toy_outlined, size: 14.sp,
                      color: AppColors.forestGreen),
                  SizedBox(width: 6.w),
                  Expanded(child: Text(bid.agentMessage!, style: TextStyle(
                      fontSize: 12.sp, color: AppColors.forestGreen, height: 1.4))),
                ])),
          ],
          SizedBox(height: 14.h),
          Divider(color: AppColors.matGrey100),
          SizedBox(height: 10.h),
          StepTracker(stepLabels: _stepLabels, stepsDone: _steps,
              isRejected: bid.status == 'rejected'),
        ]),
      ),
    );
  }

  Widget _cell(String label, String value, {bool highlight = false}) =>
      Padding(padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 11.sp, color: AppColors.matGrey500)),
        SizedBox(height: 2.h),
        Text(value, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700,
            color: highlight ? AppColors.forestGreen : AppColors.almostBlack)),
      ]));
}

// ── Confirmed / Completed orders list ─────────────────────────
class _OrderList extends StatelessWidget {
  final List<ConfirmedOrder> orders;
  final String label;
  const _OrderList({required this.orders, required this.label});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) return _empty(label);
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: orders.length,
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final ConfirmedOrder order;
  const _OrderCard({required this.order});

  String _fmtPrice(double p) => 'Rs. ${p.toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (order.threadId?.isNotEmpty == true) {
          Navigator.push(context, MaterialPageRoute(
              builder: (_) =>
                  NegotiationThreadScreen(threadId: order.threadId!)));
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 14.h),
        decoration: BoxDecoration(color: AppColors.matWhite,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.slate200),
            boxShadow: [BoxShadow(color: AppColors.matBlack.withOpacity(0.04),
                blurRadius: 8, offset: const Offset(0, 2))]),
        child: Padding(padding: EdgeInsets.all(14.w),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(order.cropType,
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700,
                    color: AppColors.almostBlack),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            Container(padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(color: AppColors.green50,
                    borderRadius: BorderRadius.circular(20.r)),
                child: Text('Confirmed', style: TextStyle(fontSize: 11.sp,
                    fontWeight: FontWeight.w600, color: AppColors.forestGreen))),
          ]),
          SizedBox(height: 8.h),
          if (order.farmerName.isNotEmpty)
            Text('Farmer: ${order.farmerName}',
                style: TextStyle(fontSize: 12.sp, color: AppColors.matGrey600)),
          SizedBox(height: 6.h),
          Row(children: [
            Icon(Icons.payments_outlined, size: 14.sp, color: AppColors.matGrey500),
            SizedBox(width: 4.w),
            Text(_fmtPrice(order.totalPrice),
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700,
                    color: AppColors.almostBlack)),
            SizedBox(width: 16.w),
            Icon(Icons.inventory_2_outlined, size: 14.sp,
                color: AppColors.matGrey500),
            SizedBox(width: 4.w),
            Text('${order.agreedQuantity.toStringAsFixed(0)} maund',
                style: TextStyle(fontSize: 13.sp, color: AppColors.matGrey600)),
          ]),
          if (order.threadId?.isNotEmpty == true) ...[
            SizedBox(height: 8.h),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('View Thread →', style: TextStyle(fontSize: 12.sp,
                  color: AppColors.forestGreen, fontWeight: FontWeight.w600)),
            ]),
          ],
        ])),
      ),
    );
  }
}

Widget _empty(String msg) => Center(child: Column(mainAxisSize: MainAxisSize.min,
    children: [
  Icon(Icons.inbox_rounded, size: 52.sp, color: AppColors.matGrey300),
  SizedBox(height: 12.h),
  Text(msg, style: TextStyle(fontSize: 15.sp, color: AppColors.matGrey500)),
]));