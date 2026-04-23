import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/constants/AppColors.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/marketplace/screens/ProductDetails.dart';

class Sellscreen extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => SellState();
}

class SellState extends State<Sellscreen> {
  List<Map<String, String>> dummyData = [
    {
      "cropImg": "assets/images/wheatcrop.jpg",
      "name": "Wheat",
      "price": "4500",
      "Quantity": "50 maund",
      "bids": "3",
      "method": "Manual"
    },
    {
      "cropImg": "assets/images/maize.webp",
      "name": "Maize",
      "price": "5500",
      "Quantity": "80 maund",
      "bids": "2",
      "method": "zarai-agent"
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Row(
                children: [
                  Icon(Icons.list_alt, color: Appcolors.textPrimary, size: 22.sp),
                  SizedBox(width: 8.w),
                  Text(
                    "My Listings",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: Appcolors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(12.w),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => Listingdetails()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Appcolors.buttonbg,
                  elevation: 5,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: Appcolors.textLight, size: 22.sp),
                    SizedBox(width: 8.w),
                    Text(
                      "Create Listing",
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
                        color: Appcolors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                itemCount: dummyData.length,
                itemBuilder: (context, index) {
                  final data = dummyData[index];

                  bool isManual = data['method']!.toLowerCase() == "manual";
                  Color methodColor = isManual ? Colors.yellow : Colors.purple;

                  return Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16.r),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16.r),
                      splashColor: Appcolors.labelColor,
                      highlightColor: Appcolors.labelColor,
                      child: Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.r),
                          boxShadow: [
                            BoxShadow(
                              color: Appcolors.gray300,
                              blurRadius: 2,
                              spreadRadius: 1,
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Image on TOP ──
                            ClipRRect(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(16.r),
                                topRight: Radius.circular(16.r),
                              ),
                              child: Image.asset(
                                data['cropImg']!,
                                width: double.infinity,
                                height: 160.h,
                                fit: BoxFit.cover,
                              ),
                            ),

                            // ── Details below image ──
                            Padding(
                              padding: EdgeInsets.all(12.w),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          data['name']!,
                                          style: TextStyle(
                                            fontSize: 20.sp,
                                            fontWeight: FontWeight.bold,
                                            color: Appcolors.textPrimary,
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          "Rs ${data['price']}/Kg",
                                          style: TextStyle(
                                            fontSize: 18.sp,
                                            color: Colors.green,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          data['Quantity']!,
                                          style: TextStyle(
                                            fontSize: 14.sp,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        SizedBox(height: 8.h),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 10.w, vertical: 4.h),
                                          decoration: BoxDecoration(
                                            color: methodColor,
                                            borderRadius: BorderRadius.circular(20.r),
                                          ),
                                          child: Text(
                                            data['method']!,
                                            style: TextStyle(
                                              fontSize: 13.sp,
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // ── Bids Badge ──
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 10.w, vertical: 6.h),
                                    decoration: BoxDecoration(
                                      color: Appcolors.buttonbg,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Text(
                                      "${data['bids']} bids",
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}