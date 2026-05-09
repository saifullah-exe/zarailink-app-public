import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SoilAnalysis  extends StatefulWidget{
  @override
  State<StatefulWidget> createState()=>SoilState();
}

class SoilState extends State<SoilAnalysis>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text("Soil"),
      ),
    );
  }

}