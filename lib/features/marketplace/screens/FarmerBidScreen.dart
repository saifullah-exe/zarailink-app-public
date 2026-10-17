import 'package:flutter/material.dart';

import '../buyerside/PlaceBidPage.dart';
import '../models/negotiation_models.dart';

/// Bid on a listing from the farmer side (farmers can also buy). The same
/// bid form buyers use, so both send real offers the same way.
class FarmerBidScreen extends StatelessWidget {
  final MarketListing listing;
  const FarmerBidScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) => PlaceBidPage(listing: listing);
}
