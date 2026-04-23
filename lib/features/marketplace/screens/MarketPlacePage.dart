import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/screens/BuySccreen.dart';
import 'package:zarailink_app/features/marketplace/screens/InsightsScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/marketplace/screens/OrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';
import 'package:zarailink_app/constants/AppColors.dart';

class Marketplacepage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MarketPage();
}

class MarketPage extends State<Marketplacepage> {

  int _currentIndex = 0;

  final List<Widget> _screens = [
    Sellscreen(),
    Buyscreen(),
    OrderScreen(),
    Insightscreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundColor,

      appBar: AppBar(
        backgroundColor: Appcolors.backgroundColor,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Image.asset("assets/images/back.png", width: 25.w, height: 30.h),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Image.asset("assets/images/market.png", width: 25.w, height: 30.h),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "MarketPlace",
                    style: TextStyle(
                      fontSize: 18.sp,
                      color: Appcolors.textPrimary,
                    ),
                  ),
                )
              ],
            ),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Listingdetails()),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Image.asset("assets/images/plus.png", width: 20.w, height: 20.h),
              ),
            )
          ],
        ),
      ),

      body: _screens[_currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: Appcolors.backgroundColor,
        selectedItemColor: Appcolors.cropGreen,
        unselectedItemColor: Appcolors.gray700,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sell),
            label: "Sell",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "Buy",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: "Orders",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "Insights",
          ),
        ],
      ),
    );
  }
}