import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/dieasedetection.dart';
import 'package:zarailink_app/features/home/HomeScreen.dart';
import 'package:zarailink_app/features/marketplace/buyerside/BidsPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/HomePage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MarketPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/ProfilePage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/chatPage.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';

import '../../../core/theme/app_theme.dart';


class MainPageBuyer extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MainState();
}

class MainState extends State<MainPageBuyer> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    HomePage(),
    MarketPage(),
    BidsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,

      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        title: Text(
          'MarketPlace',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.chat_bubble_outline_rounded, color: AppColors.green800, size: 24.sp),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => ChatPage()));
            },
          ),
        ],
      ),

      body: _screens[_currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: AppColors.backgroundColor,
        selectedItemColor: AppColors.deepGreen,
        unselectedItemColor: AppColors.gray700,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            label: "Market",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.gavel_rounded),
            label: "Bids",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: "Profile",
          ),
        ],
      ),
    );
  }

}
