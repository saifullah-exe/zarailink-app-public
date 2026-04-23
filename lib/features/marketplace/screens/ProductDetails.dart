import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Productdetails extends StatefulWidget{

  @override
  State<StatefulWidget> createState()=>ProductState();

}

class ProductState extends State<Productdetails>{



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text("Product details"),
      ),
    );
  }

}