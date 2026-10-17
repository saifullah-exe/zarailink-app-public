import 'package:flutter/material.dart';

import '../../profile/widgets/account_view.dart';

/// Buyer dashboard → Profile tab.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => const AccountView(side: 'buyer');
}
