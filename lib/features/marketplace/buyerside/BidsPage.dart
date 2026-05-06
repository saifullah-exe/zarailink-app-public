import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class BidsPage extends StatefulWidget {
  State<StatefulWidget> createState() => BidsState();
}

class BidsState extends State<BidsPage> {
  // ── Color aliases ──
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  int _selectedTab = 0;
  final List<String> _tabs = ['Active', 'Pending', 'Completed', 'Rejected'];

  // ── Dummy Bids ──
  final List<Map<String, dynamic>> _bids = [
    {
      'image': 'assets/images/wheatcrop.jpg',
      'name': 'Premium Basmati Rice',
      'farmer': 'Malik Farms',
      'location': 'Punjab, Pakistan',
      'offerPrice': '315',
      'askingPrice': '320',
      'quantity': '5,000 kg',
      'totalValue': '1,590,750',
      'status': 'Active',
      'statusColor': AppColors.pineGreen,
      'statusBg': AppColors.mintCream,
      'date': 'Today, 09:30 AM',
    },
    {
      'image': 'assets/images/mazie.webp',
      'name': 'Golden Wheat',
      'farmer': 'Tariq Agro',
      'location': 'Multan, Punjab',
      'offerPrice': '4,100',
      'askingPrice': '4,200',
      'quantity': '200 maunds',
      'totalValue': '820,000',
      'status': 'Pending',
      'statusColor': AppColors.orange800,
      'statusBg': AppColors.orange50,
      'date': 'Yesterday, 02:15 PM',
    },
    {
      'image': 'assets/images/wheatcrop.jpg',
      'name': 'Raw Seed Cotton',
      'farmer': 'Sindh Cotton Co.',
      'location': 'Sukkur, Sindh',
      'offerPrice': '8,200',
      'askingPrice': '8,500',
      'quantity': '100 maunds',
      'totalValue': '820,000',
      'status': 'Completed',
      'statusColor': AppColors.blue800,
      'statusBg': Color(0xFFE3F2FD),
      'date': '3 days ago',
    },
    {
      'image': 'assets/images/mazie.webp',
      'name': 'DAP Fertilizer',
      'farmer': 'Agro Supplies Ltd',
      'location': 'Lahore, Punjab',
      'offerPrice': '11,000',
      'askingPrice': '12,000',
      'quantity': '50 Bags',
      'totalValue': '550,000',
      'status': 'Rejected',
      'statusColor': AppColors.red800,
      'statusBg': AppColors.red50,
      'date': '5 days ago',
    },
  ];

  List<Map<String, dynamic>> get _filtered {
    final tab = _tabs[_selectedTab];
    return _bids.where((b) => b['status'] == tab).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              child: Text(
                'My Bids',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ),
            SizedBox(height: 14.h),
            _buildTabBar(),
            SizedBox(height: 12.h),
            Expanded(
              child: _filtered.isEmpty
                  ? _buildEmptyState()
                  : ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => SizedBox(height: 12.h),
                      itemBuilder: (_, i) => _buildBidCard(_filtered[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Tab Bar
  // ─────────────────────────────────────────────
  Widget _buildTabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: List.generate(_tabs.length, (i) {
          final isSelected = _selectedTab == i;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = i),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isSelected ? _green : AppColors.matWhite,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: isSelected ? _green : _border),
                ),
                child: Text(
                  _tabs[i],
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
  // Empty State
  // ─────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.gavel_rounded, size: 60.sp, color: AppColors.slate300),
          SizedBox(height: 12.h),
          Text(
            'No ${_tabs[_selectedTab]} bids',
            style: TextStyle(fontSize: 16.sp, color: _textGrey, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6.h),
          Text(
            'Your bids will appear here',
            style: TextStyle(fontSize: 13.sp, color: _textGrey),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Bid Card
  // ─────────────────────────────────────────────
  Widget _buildBidCard(Map<String, dynamic> bid) {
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
        children: [
          // Header row: image + info + status
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.asset(
                    bid['image'] as String,
                    width: 60.w,
                    height: 60.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 60.w,
                      height: 60.w,
                      color: AppColors.bone,
                      child: Icon(Icons.image, color: _textGrey),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              bid['name'] as String,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: bid['statusBg'] as Color,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              bid['status'] as String,
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: bid['statusColor'] as Color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 3.h),
                      Row(
                        children: [
                          Icon(Icons.storefront_outlined, size: 11.sp, color: _textGrey),
                          SizedBox(width: 2.w),
                          Text(
                            bid['farmer'] as String,
                            style: TextStyle(fontSize: 11.sp, color: _textGrey),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 11.sp, color: _textGrey),
                          SizedBox(width: 2.w),
                          Text(
                            bid['location'] as String,
                            style: TextStyle(fontSize: 11.sp, color: _textGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: _border),
          // Details row
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                _buildBidDetail('Offer', 'Rs. ${bid['offerPrice']}'),
                _buildDividerV(),
                _buildBidDetail('Asking', 'Rs. ${bid['askingPrice']}'),
                _buildDividerV(),
                _buildBidDetail('Qty', bid['quantity'] as String),
              ],
            ),
          ),
          Divider(height: 1, color: _border),
          // Footer: total + date + actions
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Value',
                      style: TextStyle(fontSize: 10.sp, color: _textGrey),
                    ),
                    Text(
                      'Rs. ${bid['totalValue']}',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                  ],
                ),
                Text(
                  bid['date'] as String,
                  style: TextStyle(fontSize: 10.sp, color: _textGrey),
                ),
                if (bid['status'] == 'Active')
                  Row(
                    children: [
                      _buildActionBtn('Cancel', AppColors.red50, AppColors.red800),
                      SizedBox(width: 6.w),
                      _buildActionBtn('Track', AppColors.mintCream, _green),
                    ],
                  ),
                if (bid['status'] == 'Pending')
                  _buildActionBtn('View', AppColors.orange50, AppColors.orange800),
                if (bid['status'] == 'Completed')
                  _buildActionBtn('Reorder', AppColors.mintCream, _green),
                if (bid['status'] == 'Rejected')
                  _buildActionBtn('Rebid', AppColors.slate100, _textGrey),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBidDetail(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10.sp, color: _textGrey)),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: _textDark),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDividerV() {
    return Container(width: 1, height: 28.h, color: _border);
  }

  Widget _buildActionBtn(String label, Color bg, Color text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: text),
      ),
    );
  }
}