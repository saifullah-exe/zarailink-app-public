import 'package:flutter/material.dart';
import 'package:zarailink_app/features/marketplace/buyerside/BidsPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/HomePage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MarketPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/ProfilePage.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationInboxScreen.dart';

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
    NegotiationInboxScreen(),
    BidsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: AppColors.backgroundColor,
        selectedItemColor: AppColors.deepGreen,
        unselectedItemColor: AppColors.gray700,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined), label: 'Market'),
          BottomNavigationBarItem(
              icon: Icon(Icons.forum_outlined), label: 'Negotiate'),
          BottomNavigationBarItem(
              icon: Icon(Icons.gavel_rounded), label: 'Bids'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
