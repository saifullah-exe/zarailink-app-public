import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/screens/BuySccreen.dart';
import 'package:zarailink_app/features/marketplace/screens/InsightsScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/OrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';
import 'package:zarailink_app/constants/AppColors.dart';

class Marketplacepage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MarketPage();

}

class MarketPage extends State<Marketplacepage> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: 0,
      child: Scaffold(
        backgroundColor:Appcolors.backgroundColor ,
        appBar: AppBar(
          backgroundColor: Appcolors.backgroundColor,
          title: Row(
            children: [

              Text("MarketPlace")
            ],
          ),
          bottom: TabBar(
             isScrollable: true,
             tabAlignment: TabAlignment.start,
              labelColor:   Appcolors.labelColor,
              unselectedLabelColor: Appcolors.gray700,
              indicatorColor: Appcolors.cropGreen,
              tabs: [
            Tab(
              child: Text("Sell"),
            ),
            Tab(
              child: Text("Buy"),
            ),
            Tab(
              child: Text("Orders"),

            ),
            Tab(
              child: Text("Insights"),
            )
          ]),
        ),

        body:TabBarView(children: [
          Sellscreen(),
          Buyscreen(),
          OrderScreen(),
          Insightscreen()
        ])
      ),
    );
  }


}
