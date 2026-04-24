import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'BidCompleteScreen.dart';


class FarmerBidScreen extends StatefulWidget {
  final Map<String, String> data;

  const FarmerBidScreen({Key? key, required this.data}) : super(key: key);

  @override
  State<StatefulWidget> createState() => FarmerBidState();
}

class FarmerBidState extends State<FarmerBidScreen> {
  final TextEditingController bidController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  String selectedUnit = 'kg';
  final List<String> units = ['kg', 'maunds', 'tonnes', 'bales'];

  @override
  void dispose() {
    bidController.dispose();
    quantityController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.data['name'] ?? 'Product';
    final price = widget.data['price'] ?? '0';
    final unit = widget.data['unit'] ?? '40kg';
    final photo = widget.data['photo'] ?? '';
    final location = widget.data['location'] ?? 'Punjab, PK';
    final quantity = widget.data['quantity'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18.sp, color: const Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Place a Bid',
          style: TextStyle(
            fontSize: 17.sp,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProductSummaryCard(
              name: name,
              price: price,
              unit: unit,
              photo: photo,
              location: location,
              quantity: quantity,
            ),
            SizedBox(height: 20.h),
            Text(
              'Your Bid',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bid Price (per $unit)',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F0),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14.w),
                            child: Text(
                              'Rs.',
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                          Container(width: 1, height: 40.h, color: Colors.grey.shade200),
                          Expanded(
                            child: TextField(
                              controller: bidController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1A1A1A),
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: price,
                                hintStyle: TextStyle(
                                  fontSize: 15.sp,
                                  color: Colors.grey.shade400,
                                ),
                                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Divider(color: Colors.grey.shade100, thickness: 1),
                    SizedBox(height: 16.h),
                    Text(
                      'Quantity',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F0),
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: TextField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1A1A1A),
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: '0',
                                hintStyle: TextStyle(
                                  fontSize: 15.sp,
                                  color: Colors.grey.shade400,
                                ),
                                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F0),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedUnit,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1A1A1A),
                              ),
                              icon: Icon(Icons.keyboard_arrow_down_rounded, size: 20.sp, color: Colors.grey.shade600),
                              items: units.map((u) {
                                return DropdownMenuItem(value: u, child: Text(u));
                              }).toList(),
                              onChanged: (val) => setState(() => selectedUnit = val!),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    Divider(color: Colors.grey.shade100, thickness: 1),
                    SizedBox(height: 16.h),
                    Text(
                      'Note to Seller (optional)',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F0),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: TextField(
                        controller: noteController,
                        maxLines: 3,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: const Color(0xFF1A1A1A),
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Add any terms or conditions...',
                          hintStyle: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey.shade400,
                          ),
                          contentPadding: EdgeInsets.all(14.w),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20.h),
            _BidSummaryCard(
              listedPrice: price,
              unit: unit,
              bidPrice: bidController.text,
              quantity: quantityController.text,
              selectedUnit: selectedUnit,
            ),
            SizedBox(height: 28.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (bidController.text.isEmpty || quantityController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill in bid price and quantity.')),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BidPlacedScreen(
                        data: widget.data,
                        bidPrice: bidController.text,
                        quantity: quantityController.text,
                        unit: selectedUnit,
                        note: noteController.text,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50.r),
                  ),
                ),
                child: Text(
                  'Submit Bid',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }
}

class _ProductSummaryCard extends StatelessWidget {
  final String name, price, unit, photo, location, quantity;

  const _ProductSummaryCard({
    required this.name,
    required this.price,
    required this.unit,
    required this.photo,
    required this.location,
    required this.quantity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16.r),
              topRight: Radius.circular(16.r),
            ),
            child: Image.asset(
              photo,
              width: double.infinity,
              height: 150.h,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 150.h,
                color: const Color(0xFFF0EDE6),
                child: Center(
                  child: Icon(Icons.image_rounded, color: Colors.grey.shade400, size: 40.sp),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'Available',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1B4332),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  'Rs. $price / $unit',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1B4332),
                  ),
                ),
                SizedBox(height: 10.h),
                Divider(color: Colors.grey.shade100, thickness: 1),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 14.sp, color: Colors.grey.shade500),
                    SizedBox(width: 5.w),
                    Text(
                      quantity,
                      style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(width: 16.w),
                    Icon(Icons.location_on_outlined, size: 14.sp, color: Colors.grey.shade500),
                    SizedBox(width: 5.w),
                    Text(
                      location,
                      style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BidSummaryCard extends StatelessWidget {
  final String listedPrice, unit, bidPrice, quantity, selectedUnit;

  const _BidSummaryCard({
    required this.listedPrice,
    required this.unit,
    required this.bidPrice,
    required this.quantity,
    required this.selectedUnit,
  });

  @override
  Widget build(BuildContext context) {
    final int listed = int.tryParse(listedPrice.replaceAll(',', '')) ?? 0;
    final int bid = int.tryParse(bidPrice.replaceAll(',', '')) ?? 0;
    final int qty = int.tryParse(quantity) ?? 0;
    final int total = bid * qty;

    final bool bidLower = bid > 0 && bid < listed;
    final bool bidHigher = bid > 0 && bid >= listed;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bid Summary',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Listed Price', style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600)),
                Text(
                  'Rs. $listedPrice / $unit',
                  style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: const Color(0xFF1A1A1A)),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your Bid', style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600)),
                Row(
                  children: [
                    if (bidLower)
                      Icon(Icons.arrow_downward_rounded, size: 13.sp, color: Colors.red.shade400),
                    if (bidHigher)
                      Icon(Icons.arrow_upward_rounded, size: 13.sp, color: Colors.green.shade600),
                    SizedBox(width: 3.w),
                    Text(
                      bid > 0 ? 'Rs. $bidPrice / $unit' : '—',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: bidLower
                            ? Colors.red.shade400
                            : bidHigher
                            ? Colors.green.shade700
                            : Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Quantity', style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600)),
                Text(
                  qty > 0 ? '$qty $selectedUnit' : '—',
                  style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: const Color(0xFF1A1A1A)),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Divider(color: Colors.grey.shade100, thickness: 1),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Estimated Total',
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: const Color(0xFF1A1A1A)),
                ),
                Text(
                  total > 0 ? 'Rs. ${total.toString()}' : '—',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1B4332),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
