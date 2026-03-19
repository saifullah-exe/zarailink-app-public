import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Sellscreen extends StatefulWidget{
  @override
  State<StatefulWidget> createState() =>SellState();
}

class SellState extends State<Sellscreen>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child:Text(
          "Sell"
        )
      ),
    );
  }

}