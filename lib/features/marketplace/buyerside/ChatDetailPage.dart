import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class ChatDetailPage extends StatefulWidget {
  final String farmerName;
  final String product;

  const ChatDetailPage({
    Key? key,
    required this.farmerName,
    required this.product,
  }) : super(key: key);

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;
  static const Color _bg = AppColors.floralWhite;

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // ── Dummy Messages ──
  late List<Map<String, dynamic>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = [
      {
        'isSender': false,
        'text': 'Hello! The Premium Wheat you inquired about is ready for inspection. When would you like to visit?',
        'time': '09:15 AM',
        'image': null,
      },
      {
        'isSender': true,
        'text': 'Good morning John. I can come by tomorrow afternoon. Is the moisture content around 12% as discussed?',
        'time': '09:30 AM',
        'image': null,
      },
      {
        'isSender': false,
        'text': 'Yes, exactly 11.8%. Here is a recent sample. Quality is excellent this harvest.',
        'time': '10:05 AM',
        'image': 'assets/images/wheatcrop.jpg',
      },
    ];
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add({
        'isSender': true,
        'text': text,
        'time': 'Just now',
        'image': null,
      });
    });
    _messageController.clear();
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              itemCount: _messages.length + 1, // +1 for date separator
              itemBuilder: (context, index) {
                if (index == 0) return _buildDateBadge('Today');
                final msg = _messages[index - 1];
                return _buildMessage(msg);
              },
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // AppBar
  // ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.matWhite,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: _border,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: _textDark, size: 22.sp),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            widget.farmerName,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          Text(
            widget.product,
            style: TextStyle(fontSize: 11.sp, color: _textGrey),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Icon(Icons.more_vert, color: _textDark, size: 22.sp),
          onPressed: () {},
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Date Badge
  // ─────────────────────────────────────────────
  Widget _buildDateBadge(String label) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: AppColors.slate200,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 11.sp, color: _textGrey, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Message Bubble
  // ─────────────────────────────────────────────
  Widget _buildMessage(Map<String, dynamic> msg) {
    final bool isSender = msg['isSender'] as bool;
    final String? image = msg['image'] as String?;

    return Align(
      alignment: isSender ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 12.h,
          left: isSender ? 60.w : 0,
          right: isSender ? 0 : 60.w,
        ),
        child: Column(
          crossAxisAlignment: isSender ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (image != null) ...[
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: _border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.asset(
                    image,
                    width: 200.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 200.w,
                      height: 120.h,
                      color: AppColors.bone,
                      child: Icon(Icons.image, color: _textGrey, size: 32.sp),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 4.h),
            ],
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: isSender ? _green : AppColors.matWhite,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16.r),
                  topRight: Radius.circular(16.r),
                  bottomLeft: Radius.circular(isSender ? 16.r : 4.r),
                  bottomRight: Radius.circular(isSender ? 4.r : 16.r),
                ),
                border: isSender ? null : Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.matBlack.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                msg['text'] as String,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: isSender ? AppColors.matWhite : _textDark,
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              msg['time'] as String,
              style: TextStyle(fontSize: 10.sp, color: _textGrey),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Input Bar
  // ─────────────────────────────────────────────
  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              onPressed: () {},
              icon: Icon(Icons.add_circle_outline, color: _textGrey, size: 24.sp),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            SizedBox(width: 8.w),
            IconButton(
              onPressed: () {},
              icon: Icon(Icons.camera_alt_outlined, color: _textGrey, size: 24.sp),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: TextField(
                controller: _messageController,
                style: TextStyle(fontSize: 14.sp, color: _textDark),
                decoration: InputDecoration(
                  hintText: 'Message ${widget.farmerName}...',
                  hintStyle: TextStyle(fontSize: 13.sp, color: _textGrey),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            SizedBox(width: 10.w),
            GestureDetector(
              onTap: _sendMessage,
              child: Icon(Icons.send_rounded, color: _green, size: 24.sp),
            ),
          ],
        ),
      ),
    );
  }
}
