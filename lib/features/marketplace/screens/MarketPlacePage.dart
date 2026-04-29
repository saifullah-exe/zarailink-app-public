import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/screens/BuySccreen.dart';
import 'package:zarailink_app/features/marketplace/screens/OrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';

import '../../../core/theme/app_theme.dart';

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
    // Insightscreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,

      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        title: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "MarketPlace",
                style: TextStyle(
                  fontSize: 18.sp,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.home_filled, color:AppColors.green800, size: 26.sp),
              onPressed: () {
                setState(() {

                });
                Navigator.push(context, MaterialPageRoute(builder: (context)=>MainPage()));

              },
            ),
          ],
        ),
      ),

      body: _screens[_currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: AppColors.backgroundColor,
        selectedItemColor: AppColors.cropGreen,
        unselectedItemColor: AppColors.gray700,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.sell), label: "Sell"),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "Buy",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: "Orders",
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.bar_chart),
          //   label: "Insights",
          // ),
        ],
      ),
    );
  }
}
