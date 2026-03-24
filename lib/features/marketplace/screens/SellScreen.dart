import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:zarailink_app/constants/AppColors.dart';
class Sellscreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>SellState();
}

class SellState extends State<Sellscreen>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:Appcolors.backgroundColor ,
      body: Column(
        children: [
          Row(
            mainAxisAlignment: .center,
            crossAxisAlignment: .center,
            children: [
              ElevatedButton(onPressed: (){

              }, child: Row(
                children: [
                      Image.asset("assets/images/plus.png"),
                  Text("Create Listings")
                ],
              ))
            ],
          ),
          Row(
            children: [
              Image.asset("assets/images/listings.png"),
              Text("My Listings")
            ],
          ),

        ],
      )
      );
  }

}