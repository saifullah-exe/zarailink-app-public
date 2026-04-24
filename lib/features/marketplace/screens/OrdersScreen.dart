import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class OrderScreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => OrderState();
}

class OrderState extends State<OrderScreen> with SingleTickerProviderStateMixin {

  late TabController tabController;

  List<Map<String, String>> orders = [
    {
      'photo'      : 'assets/images/buyer1.jpg',
      'name'       : 'Zainab Traders',
      'review'     : '4.8',
      'quantity'   : '500 kg',
      'orderNumber': 'Order #4920',
      'cropTag'    : 'Wheat',
      'totalPrice' : 'Rs. 45,000',
      'stepsDone'  : '2',
      'status'     : 'active',
    },
    {
      'photo'      : 'assets/images/buyer2.jpg',
      'name'       : 'Ali Mills Ltd.',
      'review'     : '4.5',
      'quantity'   : '200 Bales',
      'orderNumber': 'Order #4918',
      'cropTag'    : 'Cotton',
      'totalPrice' : 'Rs. 850,000',
      'stepsDone'  : '1',
      'status'     : 'active',
    },
    {
      'photo'      : 'assets/images/buyer3.jpg',
      'name'       : 'Punjab Agri Co.',
      'review'     : '4.9',
      'quantity'   : '1000 kg',
      'orderNumber': 'Order #4910',
      'cropTag'    : 'Rice',
      'totalPrice' : 'Rs. 120,000',
      'stepsDone'  : '4',
      'status'     : 'completed',
    },
    {
      'photo'      : 'assets/images/buyer4.jpg',
      'name'       : 'Green Harvest Ltd.',
      'review'     : '4.7',
      'quantity'   : '300 maunds',
      'orderNumber': 'Order #4905',
      'cropTag'    : 'Maize',
      'totalPrice' : 'Rs. 60,000',
      'stepsDone'  : '4',
      'status'     : 'completed',
    },
    {
      'photo'      : 'assets/images/buyer5.jpg',
      'name'       : 'Sindh Traders',
      'review'     : '3.9',
      'quantity'   : '50 tonnes',
      'orderNumber': 'Order #4899',
      'cropTag'    : 'Sugarcane',
      'totalPrice' : 'Rs. 200,000',
      'stepsDone'  : '0',
      'status'     : 'cancelled',
    },
  ];

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  List<Map<String, String>> getOrders(String status) =>
      orders.where((o) => o['status'] == status).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 0,
        bottom: TabBar(
          controller: tabController,
          labelColor: const Color(0xFF1A1A1A),
          unselectedLabelColor: Colors.grey.shade500,
          indicatorColor: const Color(0xFF1A1A1A),
          indicatorWeight: 2.5,
          tabAlignment: TabAlignment.start,
          isScrollable: true,
          padding: EdgeInsets.zero,
          labelPadding: EdgeInsets.symmetric(horizontal: 16.w),
          labelStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
          unselectedLabelStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500),
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabController,
        children: [
          _buildList('active'),
          _buildList('completed'),
          _buildList('cancelled'),
        ],
      ),
    );
  }

  Widget _buildList(String status) {
    final list = getOrders(status);

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_rounded, size: 52.sp, color: Colors.grey.shade400),
            SizedBox(height: 12.h),
            Text(
              'No orders here',
              style: TextStyle(fontSize: 15.sp, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return _OrderCard(data: list[index]);
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, String> data;

  const _OrderCard({required this.data});

  static const List<String> stepLabels = ['Confirmed', 'Ready', 'Picked Up', 'Completed'];

  @override
  Widget build(BuildContext context) {
    final int stepsDone = int.tryParse(data['stepsDone'] ?? '0') ?? 0;

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                CircleAvatar(
                  radius: 23.r,
                  backgroundColor: const Color(0xFF1E4D2B),
                  backgroundImage: AssetImage(data['photo']!),
                  onBackgroundImageError: (_, __) {},
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name']!,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1A1A1A),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        children: [
                          Text(
                            data['orderNumber']!,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Icon(Icons.star_rounded, color: const Color(0xFFF59E0B), size: 12.sp),
                          SizedBox(width: 2.w),
                          Text(
                            data['review']!,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    data['cropTag']!,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFE65100),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quantity', style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade500)),
                    SizedBox(height: 2.h),
                    Text(
                      data['quantity']!,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Total Price', style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade500)),
                    SizedBox(height: 2.h),
                    Text(
                      data['totalPrice']!,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Divider(color: Colors.grey.shade100, thickness: 1),
            SizedBox(height: 14.h),
            Row(
              children: List.generate(stepLabels.length, (i) {
                final stepNumber = i + 1;
                final isDone = stepsDone >= stepNumber;
                final isLast = i == stepLabels.length - 1;

                return Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: 26.w,
                              height: 26.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDone ? const Color(0xFF1E4D2B) : Colors.white,
                                border: Border.all(
                                  color: isDone ? const Color(0xFF1E4D2B) : Colors.grey.shade300,
                                  width: 1.5,
                                ),
                              ),
                              child: isDone
                                  ? Icon(Icons.check_rounded, color: Colors.white, size: 14.sp)
                                  : null,
                            ),
                            SizedBox(height: 5.h),
                            Text(
                              stepLabels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9.5.sp,
                                color: isDone ? const Color(0xFF1E4D2B) : Colors.grey.shade400,
                                fontWeight: isDone ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isLast)
                        Padding(
                          padding: EdgeInsets.only(bottom: 18.h),
                          child: Container(
                            width: 14.w,
                            height: 1.5,
                            color: stepsDone >= stepNumber + 1
                                ? const Color(0xFF1E4D2B)
                                : Colors.grey.shade300,
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ),
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {},
                icon: Icon(Icons.phone_rounded, size: 16.sp, color: Colors.white),
                label: Text(
                  'WhatsApp',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
