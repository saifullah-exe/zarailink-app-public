import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zarailink_app/constants/AppColors.dart';



final supabase = Supabase.instance.client;
final isSubmittingProvider = StateProvider<bool>((ref) => false);
class Listingdetails extends ConsumerStatefulWidget {
  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return ListingState();
  }

}

class ListingState extends ConsumerState<Listingdetails>{
  final List<String> crops=["Corn","Wheat","Maize","Rice"];
  final List<String> province=["Punjab","Sindh","KPK","Balochistan","Federal"];
  List<File?> images = [null, null, null];
  final ImagePicker _picker = ImagePicker();
  String? selectedCrop="Wheat";
  DateTime? selectedDateTime;
  String? selectedUnit="Maund";
  String? selectedprovince="Punjab";
  final List<String> units=["Maund","Kgs"];
  TextEditingController quantity=TextEditingController();
  TextEditingController pricepu=TextEditingController();
  TextEditingController location=TextEditingController();
  TextEditingController variety=TextEditingController();
  TextEditingController dateController= TextEditingController();
  final List<String> qualityGrades=["Premium","Standard","Economy"];
  int selectedIndex = 0;
  @override
  Widget build(BuildContext context) {
    final isSubmitting=ref.watch(isSubmittingProvider);
    return Scaffold(
      backgroundColor: Appcolors.backgroundColor,
      body:SingleChildScrollView(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: .center,
                  children: [
                    Container(
                      width:160.w,
                      height: 30.h,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Appcolors.sunYellow
                        ),
                        color: Appcolors.buttonbg
                      ),
                      child: Center(
                        child: Text("Add Crop Details",style: TextStyle(
                          fontSize: 18.sp,
                          color: Appcolors.textLight
                        ),),
                      ),
                    )
                  ],
                ),
              ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Image.asset("assets/images/crops.png",height: 25.h,),
                      SizedBox(width: 5.w,),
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
                        elevation: WidgetStatePropertyAll(8),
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
                  mainAxisAlignment: .start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                            Row(
                              children: [
                                Image.asset("assets/images/quantity.png",height: 25.h,),
                                SizedBox(width: 5.w,),
                                Text("Quantity"),
                              ],
                            ),
                            TextField(
                               controller: quantity,
                              decoration: InputDecoration(
                                hint:Text("50",style: TextStyle(fontSize: 18.sp,color: Appcolors.gray500),),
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
                          Row(
                            children: [
                              Image.asset("assets/images/unit.png",height: 25.h,width: 25.w,),
                              SizedBox(width: 5.w,),
                              Text("Unit"),
                            ],
                          ),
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
                    Image.asset("assets/images/quantity.png"),
                    SizedBox(width: 5.w,),
                    Text("Price Per Unit")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: pricepu,
                  decoration: InputDecoration(
                      hint:Text("4550",style: TextStyle(fontSize: 18.sp,color: Appcolors.gray500),),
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
                    Image.asset("assets/images/grades.png",height: 28.h,),
                    SizedBox(width: 5.w,),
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
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Container(
                          width: 90.w,
                          height: 28.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: isSelected ?Appcolors.cropGreen : Appcolors.gray600
                            ),
                            color: isSelected ? Appcolors.buttonbg : Appcolors.gray400
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2.0),
                            child: Center(
                              child: Text(qualityGrades[index],style: TextStyle(
                                fontSize: 15.sp,color: Appcolors.textLight
                              ),),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Image.asset("assets/images/province.png"),
                    SizedBox(width: 5.w,),
                    Text("Province")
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
                      elevation: WidgetStatePropertyAll(8),
                    ),
                    expandedInsets: EdgeInsets.zero,
                    initialSelection: selectedprovince,
                    onSelected: (String? value){
                      setState(() {
                        selectedprovince=value;
                      });
                    },
                    dropdownMenuEntries: province.map((pro)=>DropdownMenuEntry(value: pro, label:pro)).toList()
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Image.asset("assets/images/city.png",height: 25.h,),
                    SizedBox(width: 5.w,),
                    Text("City")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: location,
                  decoration: InputDecoration(
                      hint:Text("Islamabad",style: TextStyle(fontSize: 18.sp,color: Appcolors.gray500),),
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

              //date picker....//
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Image.asset("assets/images/expiray.png",height: 25.h,),
                    SizedBox(width: 5.w,),
                    Text("Expires At")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: dateController,
                  onTap: datepicker,
                  decoration: InputDecoration(
                      hint:Text("dd/mm/yyyy",style: TextStyle(fontSize: 18.sp,color: Appcolors.gray500),),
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
                    Image.asset("assets/images/gallery.png"),
                    SizedBox(width: 5.w,),
                    Text("Photos")
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Wrap(
                  children:[ Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: (){
                          _showImageSourceSheet(0);
                      },
                      child: Container(
                        width:100.w,
                        height:80.h ,
                        decoration: BoxDecoration(
                          color: Appcolors.gray200,
                          borderRadius: BorderRadius.circular(20.r)
                        ),
                        child:images[0]!=null ? ClipRRect(
                          borderRadius: BorderRadius.circular(18.r),
                          child: Image.file(
                            images[0]!,
                            fit: BoxFit.fill,

                          ),
                        ): Center(child: Image.asset("assets/images/camera.png",width: 30.w,height: 30.h,)),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: (){
                        _showImageSourceSheet(1);
                      },
                      child: Container(
                        width:100.w,
                        height:80.h ,
                        decoration: BoxDecoration(
                            color: Appcolors.gray200,
                            borderRadius: BorderRadius.circular(20.r)
                        ),
                        child:images[1] !=null ? ClipRRect(
                          child: Image.file(images[1]!,fit: BoxFit.fill,),
                        ):Center(child: Image.asset("assets/images/camera.png",width: 30.w,height: 30.h,)),
                      ),
                    ),
                  ),


                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: (){
                        _showImageSourceSheet(2);
                      },
                      child: Container(
                        width:100.w,
                        height:80.h ,
                        decoration: BoxDecoration(
                            color: Appcolors.gray200,
                            borderRadius: BorderRadius.circular(20.r)
                        ),
                        child: images[2]!=null ? ClipRRect(
                          borderRadius: BorderRadius.circular(18.r),
                          child:Image.file(images[2]!,fit: BoxFit.fill,),) : Center(child: Image.asset("assets/images/camera.png",width: 30.w,height: 30.h,)),
                      ),
                    ),
                  ),
                  ]
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  width:double.infinity,
                  height: 50.h,
                  child: ElevatedButton(onPressed: (){
                    //_PublishingData();
                  },style: ElevatedButton.styleFrom(
                    foregroundColor: Appcolors.textLight,
                    backgroundColor: Appcolors.buttonbg,
                    elevation: 5.sp,
                    shadowColor: Appcolors.cropGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.sp)
                    )
                  ), child: Text('Publish Details',style: TextStyle(
                    fontSize: 18.sp
                  ),)),
                ),
              ),
             SizedBox(height: 10.h,width: double.infinity,)


            ],
          ),
        ),

      ),
    );
  }

  Future<void> datepicker() async{
    DateTime? date=await showDatePicker(context: context,
        firstDate: DateTime.now(),
        initialDate: DateTime.now(),
        lastDate: DateTime(2100)

    );

    if(date!=null){
      setState(() {
        dateController.text="${date.day}/${date.month}/${date.year}";
      });
    }

  }

  Future<void> _ImagePicker(int index,ImageSource source) async{
    final XFile? pickedImage=await _picker.pickImage(source: source,imageQuality: 75);
    if(pickedImage!=null){
      setState(() {
        images[index]=File(pickedImage.path);
      });
    }

    
  }

  void _showImageSourceSheet(int index) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Select Image Source",
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Camera option
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _ImagePicker(index, ImageSource.camera);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 60.w,
                        height: 60.h,
                        decoration: BoxDecoration(
                          color: Appcolors.buttonbg,
                          borderRadius: BorderRadius.circular(15.r),
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          color: Appcolors.textLight,
                          size: 30.sp,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text("Camera", style: TextStyle(fontSize: 13.sp)),
                    ],
                  ),
                ),
                // Gallery option
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _ImagePicker(index, ImageSource.gallery);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 60.w,
                        height: 60.h,
                        decoration: BoxDecoration(
                          color: Appcolors.buttonbg,
                          borderRadius: BorderRadius.circular(15.r),
                        ),
                        child: Icon(
                          Icons.photo_library,
                          color: Appcolors.textLight,
                          size: 30.sp,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text("Gallery", style: TextStyle(fontSize: 13.sp)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  //backend methods to store the date to
  //cloudinary and the supabase
  Future<String?> _UploadDatatoCloud(File image) async{
    final cloudname=dotenv.env['CLOUDINARY_CLOUD_NAME']!;
    const uploadPreset='zarailink_listings';
    final uri=Uri.parse('https://api.cloudinary.com/v1_1/$cloudname/image/upload');
    final request=http.MultipartRequest('POST',uri)
    ..fields['upload_preset']=uploadPreset
    ..fields['folder']='zarailink/listings'
    ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final response=await request.send();
    final body=jsonDecode(await response.stream.bytesToString());
    return body['secure_url'] as String;
  }

  //now publishing the data code
  Future<void> _PublishingData()async{
    ref.read(isSubmittingProvider.notifier).state=true;
    try{
      List<String> photosUrls=[];
      for(var image in images){
        if(image!=null){
          final url=await _UploadDatatoCloud(image);
          if(url!=null){
            photosUrls.add(url);
          }
        }

        //conversions of maund in kgs
        double quant=double.parse(quantity.text);
        final double quantKgs=selectedUnit=='Maund'? quant * 40 : quant;
        String title="${selectedCrop}";
        final dateparts=dateController.text.split('/');
        final expiresAt=DateTime(int.parse(dateparts[2]),
        int.parse(dateparts[1]),
        int.parse(dateparts[0])
        );

        //storing the data in supabase
        await supabase.from("listings").insert({
          'farmer_id':supabase.auth.currentUser!.id,
          'crop_type':selectedCrop.toString(),
          'title':title.toString(),
          "quantity_kg":quantKgs,
          "quantity_available_kg":quantKgs,
          "unit_price_pkr":double.parse(pricepu.text),
          'quality_grade': qualityGrades[selectedIndex].toLowerCase(),
          'photos_json': photosUrls,
          'province': selectedprovince,
          'district': location.text.trim(),
          'status': 'active',
          'expires_at': expiresAt.toIso8601String(),
        });

        if(!mounted) return;
        ScaffoldMessenger.of(context) .showSnackBar(SnackBar(content: Text("Listing Published! ")));

      }
    }catch(e){
      ScaffoldMessenger.of(context) .showSnackBar(SnackBar(content: Text("${e}")));

    }finally{
        if(mounted){
          ref.read(isSubmittingProvider.notifier).state=false;
        }
    }
  }

}