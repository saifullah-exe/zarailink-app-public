import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import 'ChatDetailPage.dart';

class ChatPage extends StatefulWidget {
  State<StatefulWidget> createState() => ChatState();
}

class ChatState extends State<ChatPage> {
  // ── Color aliases ──
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  final TextEditingController _searchController = TextEditingController();

  // ── Dummy Conversations ──
  final List<Map<String, dynamic>> _conversations = [
    {
      'name': 'Farmer John',
      'product': 'Premium Wheat - 500kg',
      'lastMessage': 'Yes, exactly 11.8%. Quality is excellent this harvest.',
      'time': '10:05 AM',
      'unread': 1,
      'online': true,
    },
    {
      'name': 'Malik Farms',
      'product': 'Basmati Rice - 5000kg',
      'lastMessage': 'Your bid has been accepted! Please confirm.',
      'time': 'Yesterday',
      'unread': 2,
      'online': false,
    },
    {
      'name': 'Tariq Agro',
      'product': 'Golden Wheat - 200 maunds',
      'lastMessage': 'We can offer a discount for bulk order.',
      'time': '2 days ago',
      'unread': 0,
      'online': false,
    },
    {
      'name': 'Sindh Cotton Co.',
      'product': 'Raw Cotton - 100 maunds',
      'lastMessage': 'The order has been shipped via TCS.',
      'time': '3 days ago',
      'unread': 0,
      'online': true,
    },
    {
      'name': 'Agro Supplies Ltd',
      'product': 'DAP Fertilizer - 50 Bags',
      'lastMessage': 'Sorry, your bid was below our minimum price.',
      'time': '5 days ago',
      'unread': 0,
      'online': false,
    },
  ];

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
              child: Text(
                'Messages',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ),
            SizedBox(height: 14.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: _buildSearchBar(),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                itemCount: _conversations.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: _border),
                itemBuilder: (_, i) => _buildConversationTile(_conversations[i]),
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
      height: 44.h,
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
          contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
          hintText: 'Search conversations...',
          hintStyle: TextStyle(fontSize: 13.sp, color: _textGrey),
          prefixIcon: Icon(Icons.search_rounded, color: _textGrey, size: 20.sp),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Conversation Tile
  // ─────────────────────────────────────────────
  Widget _buildConversationTile(Map<String, dynamic> conv) {
    final bool hasUnread = (conv['unread'] as int) > 0;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(vertical: 10.h),
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 24.r,
            backgroundColor: AppColors.mintCream,
            child: Text(
              (conv['name'] as String)[0],
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: _green,
              ),
            ),
          ),
          if (conv['online'] as bool)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 11.w,
                height: 11.w,
                decoration: BoxDecoration(
                  color: AppColors.successColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.matWhite, width: 1.5),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            conv['name'] as String,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600,
              color: _textDark,
            ),
          ),
          Text(
            conv['time'] as String,
            style: TextStyle(
              fontSize: 11.sp,
              color: hasUnread ? _green : _textGrey,
              fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 2.h),
          Text(
            conv['product'] as String,
            style: TextStyle(
              fontSize: 11.sp,
              color: _green,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  conv['lastMessage'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: hasUnread ? _textDark : _textGrey,
                    fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
              if (hasUnread)
                Container(
                  width: 20.w,
                  height: 20.w,
                  margin: EdgeInsets.only(left: 8.w),
                  decoration: BoxDecoration(
                    color: _green,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${conv['unread']}',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.matWhite,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailPage(
              farmerName: conv['name'] as String,
              product: conv['product'] as String,
            ),
          ),
        );
      },
    );
  }
}