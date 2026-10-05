import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/screens/BuySccreen.dart';
import 'package:zarailink_app/features/marketplace/screens/FarmerOrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationInboxScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/OrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';

import '../../../core/theme/app_theme.dart';

// ============================================================
// MarketPlacePage
// Farmer:  Sell | Browse | Negotiations | Orders
// Buyer:   Sell | Browse | Negotiations | Orders
// ============================================================

class Marketplacepage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MarketPage();
}

class MarketPage extends State<Marketplacepage> {
  int _currentIndex = 0;
  bool _isFarmer = true;

  @override
  void initState() {
    super.initState();
    _resolveRole();
  }

  Future<void> _resolveRole() async {
    final prefs = await SharedPreferences.getInstance();
    final rolesRaw = prefs.getString('user_roles') ?? '';
    final roles = rolesRaw.split(',').map((r) => r.trim()).toList();

    // Auto-fix for existing users who haven't logged out:
    // If local storage says they are a buyer, double check with the backend.
    if (!roles.contains('farmer')) {
      try {
        final profileRaw = await UserRepository.instance.getUserProfile();
        
        // Handle potential "data" wrapper just in case
        final profile = profileRaw.containsKey('data') ? profileRaw['data'] : profileRaw;
        
        bool isBackendFarmer = false;
        
        // Check "role" string
        if (profile['role'] == 'farmer') {
          isBackendFarmer = true;
        } 
        // Check "roles" list
        else if (profile['roles'] is List) {
          final List backendRoles = profile['roles'];
          if (backendRoles.contains('farmer')) {
            isBackendFarmer = true;
          }
        }

        if (isBackendFarmer) {
          await prefs.setString('user_roles', 'farmer');
          if (mounted) setState(() => _isFarmer = true);
          return;
        } else {
          debugPrint('[ZaraiLink] Backend says user is NOT a farmer: $profile');
        }
      } catch (e) {
        debugPrint('[ZaraiLink] Auto-role sync failed: $e');
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text('${context.tr('profile_sync_error')}: $e')),
           );
        }
      }
    }

    if (mounted) setState(() => _isFarmer = roles.contains('farmer'));
  }

  List<Widget> get _screens => [
        Sellscreen(),
        // Buyscreen(),
        const NegotiationInboxScreen(),
        OrderScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(context.tr('marketplace'),
                  style: TextStyle(fontSize: 18.sp, color: AppColors.textPrimary)),
            ),
            IconButton(
              icon: Icon(Icons.home_filled, color: AppColors.green800, size: 26.sp),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => MainPage())),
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
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.sell), label: context.tr('sell')),
          BottomNavigationBarItem(
              icon: Icon(Icons.forum_outlined), label: context.tr('negotiate')),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long), label: context.tr('orders')),
        ],
      ),
    );
  }
}
