import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import 'FarmerChatScreen.dart';

// ============================================================
// FarmerOrdersScreen
// Lists all negotiation threads for the logged-in farmer via
// GET /api/v1/negotiations/mine/
// Each thread card has a "Chat" button → FarmerChatScreen
// ============================================================

class FarmerOrdersScreen extends ConsumerStatefulWidget {
  const FarmerOrdersScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<FarmerOrdersScreen> createState() => _FarmerOrdersScreenState();
}

class _FarmerOrdersScreenState extends ConsumerState<FarmerOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = ['Active Bids', 'Confirmed', 'Completed'];
  static const _statuses = [
    ['open'],
    ['deal_made'],
    ['closed_by_buyer', 'closed_by_seller'],
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(myThreadsProvider);
  }

  List<ThreadSummary> _filterByTab(
      List<ThreadSummary> all, int tabIndex) {
    final allowed = _statuses[tabIndex];
    return all.where((t) => allowed.contains(t.status)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        surfaceTintColor: AppColors.matTransparent,
        elevation: 0,
        title: Text(
          'My Orders',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: AppColors.almostBlack,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded,
                size: 22.sp, color: AppColors.almostBlack),
            onPressed: _refresh,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.almostBlack,
          unselectedLabelColor: AppColors.matGrey500,
          indicatorColor: AppColors.forestGreen,
          indicatorWeight: 2.5,
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          padding: EdgeInsets.zero,
          labelPadding: EdgeInsets.symmetric(horizontal: 18.w),
          labelStyle: TextStyle(
              fontSize: 14.sp, fontWeight: FontWeight.w700),
          unselectedLabelStyle:
              TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: ref.watch(myThreadsProvider).when(
        data: (all) {
          return RefreshIndicator(
            color: AppColors.forestGreen,
            onRefresh: _refresh,
            child: TabBarView(
              controller: _tabController,
              children: List.generate(
                _tabs.length,
                (i) => _ThreadList(
                  threads: _filterByTab(all, i),
                  emptyMessage: _emptyMessage(i),
                ),
              ),
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.forestGreen),
        ),
        error: (err, stack) => _ErrorView(
          message: err.toString(),
          onRetry: _refresh,
        ),
      ),
    );
  }

  String _emptyMessage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'No active negotiations yet.';
      case 1:
        return 'No deals confirmed yet.';
      default:
        return 'No closed threads.';
    }
  }
}

// ─────────────────────────────────────────────────────────────
// Thread List
// ─────────────────────────────────────────────────────────────

class _ThreadList extends StatelessWidget {
  final List<ThreadSummary> threads;
  final String emptyMessage;

  const _ThreadList({required this.threads, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (threads.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_rounded,
                size: 52.sp, color: AppColors.matGrey300),
            SizedBox(height: 12.h),
            Text(
              emptyMessage,
              style: TextStyle(
                  fontSize: 15.sp, color: AppColors.matGrey500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: threads.length,
      itemBuilder: (_, i) => _ThreadCard(thread: threads[i]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Thread Card
// ─────────────────────────────────────────────────────────────

class _ThreadCard extends StatelessWidget {
  final ThreadSummary thread;
  const _ThreadCard({required this.thread});

  Color get _statusColor {
    switch (thread.status) {
      case 'deal_made':
        return AppColors.forestGreen;
      case 'closed_by_buyer':
      case 'closed_by_seller':
        return AppColors.red800;
      default:
        return AppColors.orange800;
    }
  }

  Color get _statusBg {
    switch (thread.status) {
      case 'deal_made':
        return AppColors.green50;
      case 'closed_by_buyer':
      case 'closed_by_seller':
        return AppColors.red50;
      default:
        return AppColors.orange50;
    }
  }

  String get _statusLabel {
    switch (thread.status) {
      case 'deal_made':
        return 'Deal Made';
      case 'closed_by_buyer':
        return 'Closed by Buyer';
      case 'closed_by_seller':
        return 'Closed by You';
      case 'open':
      default:
        return 'Negotiating';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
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
        padding: EdgeInsets.all(14.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Crop thumbnail or avatar ────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: thread.imageUrl != null
                  ? Image.network(
                      thread.imageUrl!,
                      width: 58.w,
                      height: 58.w,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _avatarFallback(),
                    )
                  : _avatarFallback(),
            ),

            SizedBox(width: 12.w),

            // ── Info ─────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Crop name + status badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.cropType,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.almostBlack,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: _statusBg,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          _statusLabel,
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: _statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 4.h),

                  // Buyer name
                  Text(
                    'Buyer: ${thread.otherPartyName}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.matGrey600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  // Last message preview
                  if (thread.lastMessagePreview != null &&
                      thread.lastMessagePreview!.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      thread.lastMessagePreview!,
                      style: TextStyle(
                          fontSize: 12.sp, color: AppColors.matGrey500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  SizedBox(height: 10.h),

                  // ── Action row ───────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Chat button — only for open threads
                      if (thread.status == 'open')
                        SizedBox(
                          height: 34.h,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FarmerChatScreen(
                                    threadId: thread.id,
                                    buyerName: thread.otherPartyName,
                                    cropType: thread.cropType,
                                  ),
                                ),
                              );
                            },
                            icon: Icon(Icons.chat_bubble_outline_rounded,
                                size: 14.sp, color: AppColors.matWhite),
                            label: Text(
                              'Chat',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.matWhite,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.forestGreen,
                              elevation: 0,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 14.w),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                            ),
                          ),
                        ),

                      // View only badge for closed/deal threads
                      if (thread.status != 'open')
                        SizedBox(
                          height: 34.h,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FarmerChatScreen(
                                    threadId: thread.id,
                                    buyerName: thread.otherPartyName,
                                    cropType: thread.cropType,
                                    readOnly: true,
                                  ),
                                ),
                              );
                            },
                            icon: Icon(Icons.visibility_outlined,
                                size: 14.sp,
                                color: AppColors.almostBlack),
                            label: Text(
                              'View',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.almostBlack,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 14.w),
                              side: BorderSide(
                                  color: AppColors.matGrey300, width: 1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                            ),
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

  Widget _avatarFallback() {
    return Container(
      width: 58.w,
      height: 58.w,
      decoration: BoxDecoration(
        color: AppColors.green50,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Icon(Icons.eco_rounded,
          size: 28.sp, color: AppColors.forestGreen),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Error view helper
// ─────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 48.sp, color: AppColors.matGrey400),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style:
                  TextStyle(fontSize: 14.sp, color: AppColors.matGrey600),
            ),
            SizedBox(height: 16.h),
            TextButton(
              onPressed: onRetry,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
