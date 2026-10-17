import 'package:flutter/material.dart';

import '../widgets/account_view.dart';

/// Farmer dashboard → Profile tab.
class FarmerProfileScreen extends StatelessWidget {
  const FarmerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => const AccountView(side: 'farmer');
}
