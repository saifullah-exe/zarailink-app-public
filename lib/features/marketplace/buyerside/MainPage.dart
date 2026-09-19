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

  // IndexedStack keeps all screens alive — preserves scroll & state
  final List<Widget> _screens = [
    HomePage(),
    MarketPage(),
    NegotiationInboxScreen(),
    BidsPage(),
    ProfilePage(),
  ];

  static const _titles = ['Home', 'Market', 'Negotiate', 'My Bids', 'Profile'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          _titles[_currentIndex],
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.matBlack.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: AppColors.matWhite,
          selectedItemColor: AppColors.forestGreen,
          unselectedItemColor: AppColors.gray700,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront_rounded),
              label: 'Market',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.forum_outlined),
              activeIcon: Icon(Icons.forum_rounded),
              label: 'Negotiate',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.gavel_outlined),
              activeIcon: Icon(Icons.gavel_rounded),
              label: 'Bids',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
