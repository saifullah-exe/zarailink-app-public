import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/constants/AppColors.dart';

class Listingdetails extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return ListingState();
  }

}

class ListingState extends State<Listingdetails>{
  final List<String> crops=["Corn","Wheat","Maize","Rice"];
  String? selectedCrop="Wheat";
  String? selectedUnit="Maund";
  final List<String> units=["Maund","Kgs"];
  TextEditingController quantity=TextEditingController();
  TextEditingController pricepu=TextEditingController();
  TextEditingController location=TextEditingController();
  TextEditingController variety=TextEditingController();
  final List<String> qualityGrades=["Premium","Standard","Economy"];
  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Appcolors.backgroundColor,
      body:SingleChildScrollView(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: .start,
                  children: [
                    Text("Add Crop Details"),
                  ],
                ),
              ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Text("Crop")
                    ],

                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: DropdownMenu<String>(
                    inputDecorationTheme:InputDecorationTheme(
                      filled: true,
                      fillColor: Appcolors.textLight,
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15.r),
                          borderSide: BorderSide(
                              color: Appcolors.sunYellow,
                              width: 1.sp
                          )
                      ),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Appcolors.cropGreen,
                              width: 2.sp,
                            ),
                            borderRadius: BorderRadius.circular(18.r)
                        ),


                    ) ,
                      menuStyle: MenuStyle(
                        backgroundColor: WidgetStatePropertyAll(Colors.white),
                        elevation: WidgetStatePropertyAll(8), // Shadow depth
                      ),
                    expandedInsets: EdgeInsets.zero,
                    initialSelection: selectedCrop,
                      onSelected: (String? value){
                      setState(() {
                        selectedCrop=value;
                      });
                      },
                      dropdownMenuEntries: crops.map((crop)=>DropdownMenuEntry(value: crop, label:crop)).toList()
                  ),
                ),
          
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Text("Variety")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  width: double.infinity,
                  height: 52.h,
                  child: TextField(
                    controller: variety,
                    decoration: InputDecoration(
                      hintText: "e.g Supreme",
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15.r),
                        borderSide: BorderSide(
                          color: Appcolors.sunYellow,
                          width: 1.sp
                        )
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Appcolors.cropGreen,
                          width: 2.sp,
                        ),
                        borderRadius: BorderRadius.circular(18.r)
                      )
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: .start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                            Text("Quantity"),
                            TextField(
                               controller: quantity,
                              decoration: InputDecoration(
                                hintText: "50",
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18.r),
                                  borderSide: BorderSide(
                                    color: Appcolors.cropGreen,
                                    width: 2.sp
                                  )
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Appcolors.sunYellow,
                                    width: 1.sp
                                  ),
                                  borderRadius: BorderRadius.circular(15.r)
                                )
                              ),
                            )
                        ],
                      ),
                    ),
                    SizedBox(width: 15.w),
                    Expanded(
                      child: Column(
                        children: [
                          Text("Unit"),
                          DropdownMenu<String>(
                              inputDecorationTheme:InputDecorationTheme(
                                filled: true,
                                fillColor: Appcolors.textLight,
                                enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15.r),
                                    borderSide: BorderSide(
                                        color: Appcolors.sunYellow,
                                        width: 1.sp
                                    )
                                ),
                                focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Appcolors.cropGreen,
                                      width: 2.sp,
                                    ),
                                    borderRadius: BorderRadius.circular(18.r)
                                ),


                              ) ,
                              menuStyle: MenuStyle(
                                backgroundColor: WidgetStatePropertyAll(Colors.white),
                                elevation: WidgetStatePropertyAll(8), // Shadow depth
                              ),
                              initialSelection: selectedUnit,
                              onSelected: (String? value){
                                setState(() {
                                  selectedUnit=value;
                                });
                              },
                              dropdownMenuEntries: units.map((crop)=>DropdownMenuEntry(value: crop, label:crop)).toList()
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Text("Price Per Unit")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: pricepu,
                  decoration: InputDecoration(
                    hintText: "4500",
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15.r),
                      borderSide: BorderSide(
                        color: Appcolors.sunYellow,
                        width: 1.sp
                      )
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Appcolors.cropGreen,
                        width: 2.sp
                      ),
                      borderRadius: BorderRadius.circular(18.r)
                    )
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Text("Quality Grades")
                  ],
                ),

              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: List.generate(qualityGrades.length, (index){
                    final bool isSelected=selectedIndex==index;

                    return InkWell(
                      borderRadius: BorderRadius.circular(20.r),
                      onTap: (){
                        setState(() {

                        });
                        selectedIndex=index;

                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: isSelected ?Appcolors.cropGreen : Appcolors.gray600
                          ),
                          color: isSelected ? Appcolors.buttonbg : Appcolors.gray700
                        ),
                        child: Text(qualityGrades[index]),
                      ),
                    );
                  }),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Text("Pick Up Location")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: location,
                  decoration: InputDecoration(
                      hintText: "Islamabad,Federal",
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15.r),
                          borderSide: BorderSide(
                              color: Appcolors.sunYellow,
                              width: 1.sp
                          )
                      ),
                      focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                              color: Appcolors.cropGreen,
                              width: 2.sp
                          ),
                          borderRadius: BorderRadius.circular(18.r)
                      )
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Text("Photos")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [

                  ],
                ),
              )




          
            ],
          ),
        ),

      ),
    );
  }

}