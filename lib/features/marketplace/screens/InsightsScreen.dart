import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Insightscreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>InsightState();
}

class InsightState extends State<Insightscreen>{
  @override
  Widget build(BuildContext context) {
   return Scaffold(
     body: Center(
       child: Text("Insights"),
     ),
   );
  }

}