import 'package:flutter/material.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../widgets/negotiation_chat.dart';

class ChatDetailPage extends StatelessWidget {
  final String farmerName;
  final String product;
  final String? threadId;

  const ChatDetailPage({super.key, required this.farmerName, required this.product, this.threadId});

  @override
  Widget build(BuildContext context) {
    if (threadId != null) {
      return NegotiationChat(threadId: threadId!, myRole: 'buyer', otherNameHint: farmerName, cropHint: product);
    }
    return ZScaffold(
      titleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(farmerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.h3),
          Text(context.trValue(product), maxLines: 1, style: ZType.caption),
        ],
      ),
      body: ZPage(
        child: Center(
          child: ZEmptyState(
            icon: ZIcons.chat,
            title: context.tr('chat_none_title'),
            message: context.tr('chat_none_body'),
          ),
        ),
      ),
    );
  }
}
