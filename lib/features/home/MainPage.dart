import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/dieasedetection.dart';
import 'package:zarailink_app/features/home/HomeScreen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';

import '../../../core/theme/app_theme.dart';
import '../marketplace/screens/MarketPlacePage.dart';

class MainPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MainState();
}

class MainState extends State<MainPage> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    SoilAnalysis(),
    DiseaseDetection(),
    Askaiscreen(),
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
                "Home",
                style: TextStyle(
                  fontSize: 18.sp,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.sell, color:AppColors.green800, size: 26.sp),
              onPressed: () {
                setState(() {

                });
                Navigator.push(context, MaterialPageRoute(builder: (context)=>Marketplacepage()));

              },
            ),
          ],
        ),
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
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.landscape),
            label: "Soil",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.eco),
            label: "Disease",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy),
            label: "AI",
          ),
        ],
      ),
    );
  }

}
