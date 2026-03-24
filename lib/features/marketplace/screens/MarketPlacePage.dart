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
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: 0,
      child: Scaffold(
        backgroundColor:Appcolors.backgroundColor ,
        appBar: AppBar(
          backgroundColor: Appcolors.backgroundColor,
          title: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Image.asset("assets/images/back.png",width: 25.w,height: 30.h,),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Image.asset("assets/images/market.png",width: 25.w,height: 30.h,),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text("MarketPlace",style: TextStyle(fontSize: 18.sp,color: Appcolors.textPrimary),),
                  )
                ],
              ),
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                        onTap: (){
                          Navigator.push(context, MaterialPageRoute(builder: (context)=>Listingdetails()));
                        },
                        child: Image.asset("assets/images/plus.png",width: 20.w,height: 20.h,)),
                  )
                ],
              )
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
            // Tab(
            //   child: Text("Buy"),
            // ),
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
          // Buyscreen(),
          OrderScreen(),
          Insightscreen()
        ])
      ),
    );
  }


}
