import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Askaiscreen  extends StatefulWidget{
  @override
  State<StatefulWidget> createState()=>AIState();
}

class AIState extends State<Askaiscreen>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text("AI"),
      ),
    );
  }

}