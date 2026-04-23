import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/constants/AppColors.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
class Sellscreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>SellState();
}

class SellState extends State<Sellscreen>{
  //loading the dummy data

  List<Map<String,String>> dummyData=[{"cropImg":"assets/images/crops.png","name":"Wheat","price":"4500","Quantity":"50 maund","bids":"3"}];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:Appcolors.backgroundColor ,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: .center,
              crossAxisAlignment: .center,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: (){
                        Navigator.push(context, MaterialPageRoute(builder: (context)=>Listingdetails()));
                  },style: ElevatedButton.styleFrom(
                    backgroundColor: Appcolors.buttonbg,
                    elevation: 8.sp,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadiusGeometry.circular(15.r)
                    )
                  ), child: Row(
                    mainAxisAlignment: .center,
                    crossAxisAlignment: .center,
                    children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Image.asset("assets/images/plus.png",height: 30.h,width: 20.w,color: Appcolors.textLight,),
                          ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text("Create Listings",style: TextStyle(fontSize: 20.sp,color: Appcolors.textLight),),
                      )
                    ],
                  ),),
                )
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Image.asset("assets/images/orders.png",height: 30.h,width: 30.w,),
                ),
                Text("My Listings",style: TextStyle(fontSize: 15.sp,color: Appcolors.textPrimary),),
                ListView.builder(itemBuilder:(builder,index){
                  final data=dummyData[index];
                  return Container(
                    decoration: BoxDecoration(
                    ),
                    child: Row(
                      children: [
                        Column(
                          children: [
                            Image.asset(data['cropImg']!)
                          ],
                        ),
                        Column(
                          children: [
                            Text('${data['name']}'),
                            Text("Rs ${data['price']}"),
                            Text("${data['Quantity']}")
                          ],
                        )
                      ],
                    ),
                  );
                },itemCount: dummyData.length,)
              ],
            ),
          ),

        ],
      )
      );
  }

}