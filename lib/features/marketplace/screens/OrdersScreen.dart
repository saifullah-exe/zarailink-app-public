import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class OrderScreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>OrderState();
}

class OrderState extends State<OrderScreen>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:Center(
        child: Text("Orders"),
      )
    );
  }

}