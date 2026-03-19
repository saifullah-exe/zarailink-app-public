import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Buyscreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>BuyState();
}

class BuyState extends State<Buyscreen>{
  @override
  Widget build(BuildContext context) {
      return Scaffold(
        body: Center(
          child: Text("Buys"),
        ),
      );
  }

}