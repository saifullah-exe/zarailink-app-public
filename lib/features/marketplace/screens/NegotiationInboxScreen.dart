import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import 'NegotiationThreadScreen.dart';

class NegotiationInboxScreen extends ConsumerStatefulWidget {
  const NegotiationInboxScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<NegotiationInboxScreen> createState() => _NegotiationInboxScreenState();
}

class _NegotiationInboxScreenState extends ConsumerState<NegotiationInboxScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late Future<List<ThreadSummary>> _future;

  static const _tabs = ['tab_active', 'tab_deals', 'tab_closed'];
  static const _statuses = [
    ['open', 'active'],
    ['deal_made'],
    ['closed_by_buyer', 'closed_by_seller'],
  ];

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
    ref.invalidate(myThreadsProvider);
  }

  List<ThreadSummary> _filter(List<ThreadSummary> all, int i) {
    final allowed = _statuses[i];
    return all.where((t) => allowed.contains(t.status)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.floralWhite,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.matWhite,
              child: TabBar(
                controller: _tab,
                labelColor: AppColors.almostBlack,
                unselectedLabelColor: AppColors.matGrey500,
                indicatorColor: AppColors.forestGreen,
                indicatorWeight: 2.5,
                tabs: _tabs.map((t) => Tab(text: context.tr(t))).toList(),
              ),
            ),
            Expanded(
              child: ref.watch(myThreadsProvider).when(
                data: (all) {
                  return RefreshIndicator(
                    color: AppColors.forestGreen,
                    onRefresh: _refresh,
                    child: TabBarView(
                      controller: _tab,
                      children: List.generate(3,
                              (i) => _ThreadList(threads: _filter(all, i), tabIdx: i)),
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
                      Text(err.toString(), textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13.sp, color: AppColors.matGrey600)),
                      TextButton(onPressed: _refresh, child: Text(context.tr('retry'))),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadList extends StatelessWidget {
  final List<ThreadSummary> threads;
  final int tabIdx;
  const _ThreadList({required this.threads, required this.tabIdx});

  @override
  Widget build(BuildContext context) {
    if (threads.isEmpty) {
      final msgs = [context.tr('no_active_neg'), context.tr('no_deals'), context.tr('no_closed')];
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.forum_outlined, size: 52.sp, color: AppColors.matGrey300),
        SizedBox(height: 12.h),
        Text(msgs[tabIdx],
            style: TextStyle(fontSize: 15.sp, color: AppColors.matGrey500)),
      ]));
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: threads.length,
      itemBuilder: (_, i) => _ThreadCard(thread: threads[i]),
    );
  }
}

class _ThreadCard extends StatelessWidget {
  final ThreadSummary thread;
  const _ThreadCard({required this.thread});

  Color get _statusColor {
    switch (thread.status) {
      case 'deal_made': return AppColors.forestGreen;
      case 'closed_by_buyer':
      case 'closed_by_seller': return AppColors.slate500;
      default: return AppColors.orange800;
    }
  }

  Color get _statusBg {
    switch (thread.status) {
      case 'deal_made': return AppColors.green50;
      case 'closed_by_buyer':
      case 'closed_by_seller': return AppColors.slate100;
      default: return AppColors.orange50;
    }
  }

  String get _statusLabel {
    switch (thread.status) {
      case 'deal_made': return 'st_inbox_deal';
      case 'closed_by_buyer': return 'st_inbox_closed';
      case 'closed_by_seller': return 'st_inbox_closed_seller';
      case 'open':
      case 'active':
      default: return 'st_inbox_negotiating';
    }
  }

  bool get _isActive =>
      thread.status == 'open' || thread.status == 'active';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) =>
              NegotiationThreadScreen(threadId: thread.id))),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        decoration: BoxDecoration(
          color: AppColors.matWhite,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.slate200),
          boxShadow: [BoxShadow(
              color: AppColors.matBlack.withOpacity(0.04),
              blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Padding(
          padding: EdgeInsets.all(14.w),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: thread.imageUrl != null
                  ? Image.network(thread.imageUrl!, width: 56.w, height: 56.w,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _thumb())
                  : _thumb(),
            ),
            SizedBox(width: 12.w),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(thread.cropType,
                        style: TextStyle(fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.almostBlack),
                        maxLines: 1, overflow: TextOverflow.ellipsis)),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(color: _statusBg,
                          borderRadius: BorderRadius.circular(20.r)),
                      child: Text(context.tr(_statusLabel),
                          style: TextStyle(fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: _statusColor)),
                    ),
                  ]),
                  SizedBox(height: 3.h),
                  Text(thread.otherPartyName,
                      style: TextStyle(fontSize: 12.sp,
                          color: AppColors.matGrey600,
                          fontWeight: FontWeight.w500)),
                  if (thread.lastMessagePreview?.isNotEmpty == true) ...[
                    SizedBox(height: 3.h),
                    Text(thread.lastMessagePreview!,
                        style: TextStyle(fontSize: 12.sp,
                            color: AppColors.matGrey500),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  SizedBox(height: 4.h),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Icon(Icons.chevron_right, size: 18.sp,
                        color: _isActive ? AppColors.forestGreen
                            : AppColors.matGrey400),
                  ]),
                ])),
          ]),
        ),
      ),
    );
  }

  Widget _thumb() => Container(
    width: 56.w, height: 56.w,
    decoration: BoxDecoration(color: AppColors.green50,
        borderRadius: BorderRadius.circular(10.r)),
    child: Icon(Icons.eco_rounded, size: 26.sp, color: AppColors.forestGreen),
  );
}
