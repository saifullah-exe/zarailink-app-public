import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/marketplace/screens/ProductDetails.dart';

import 'InfoChip.dart';

class Sellscreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => SellState();
}

class SellState extends State<Sellscreen> {
  List<Map<String, String>> dummyData = [
    {
      "cropImg": "assets/images/wheatcrop.jpg",
      "name": "Premium Wheat",
      "price": "4,200",
      "unit": "40kg",
      "quantity": "50 maunds",
      "grade": "Grade A",
      "bids": "3",
      "location": "Isb",
      "status":"Manual"
    },
    {
      "cropImg": "assets/images/mazie.webp",
      "name": "Basmati Rice (Super)",
      "price": "5,000",
      "unit": "40kg",
      "quantity": "30 maunds",
      "grade": "Grade A+",
      "bids": "5",
      "location": "Islamabad",
      "status":"ZaraiAgent"
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F0),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 4.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "My Listings",
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A1A),
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "Manage your marketplace offerings and\ntrack active bids.",
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {

                    });
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Listingdetails()),
                    );
                  },
                  icon: Icon(Icons.add, color: Colors.white, size: 20.sp),
                  label: Text(
                    "Create New Listing",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B4332),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50.r),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                itemCount: dummyData.length,
                itemBuilder: (context, index) {
                  final data = dummyData[index];
                  return _ListingCard(data: data);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final Map<String, String> data;

  const _ListingCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {

        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => Productdetails(data: data)),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
              child: Image.asset(
                data['cropImg']!,
                width: double.infinity,
                height: 170.h,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['name']!,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      InfoChip(
                        icon: Icons.hourglass_empty_rounded,
                        label: data['quantity']!,
                      ),
                      SizedBox(width: 16.w),
                      InfoChip(
                        icon: Icons.credit_card_rounded,
                        label: "Rs. ${data['price']} / ${data['unit']}",
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Divider(color: Colors.grey.shade100, thickness: 1),
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.h, top: 2.h),
                    child: Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.gavel_rounded,
                              size: 16.sp,
                              color: Colors.grey.shade600,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              "${data['bids']} Bids Received",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),

                        Text(
                          "${data['status']}",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
