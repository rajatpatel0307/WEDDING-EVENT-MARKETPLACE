import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/vendor_theme.dart';
import '../../domain/chat_models.dart';

/// Existing conversation colors, shared by the header, timeline and composer.
abstract final class ConversationThreadColors {
  static const background = Color(0xfffbfaf6);
  static const sent = Color(0xff365441);
  static const receivedText = Color(0xff5c6352);
  static const border = Color(0xffeae3d7);
  static const composerBorder = Color(0xffded5c3);
  static const gold = Color(0xffb09a72);
  static const date = Color(0xffaa9572);
  static const read = Color(0xffd4e4c1);
}

class ConversationThreadHeader extends StatelessWidget {
  const ConversationThreadHeader({
    super.key,
    required this.conversation,
    required this.avatar,
    required this.online,
    required this.connectionStatus,
  });
  final Conversation conversation;
  final Widget avatar, connectionStatus;
  final bool? online;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(
        bottom: BorderSide(color: ConversationThreadColors.border),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            avatar,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      conversation.name.isEmpty
                          ? 'Conversation'
                          : conversation.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily:
                            Theme.of(context)
                                    .extension<VendorWorkspaceStyle>() !=
                                null
                            ? 'Inter'
                            : 'Gelasio',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                        color: const Color(0xff3d513b),
                      ),
                    ),
                  ),
                  if (online != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 6,
                            color: online!
                                ? const Color(0xff7e9e71)
                                : ConversationThreadColors.date,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            online! ? 'Online' : 'Offline',
                            style: const TextStyle(
                              fontSize: 11,
                              color: ConversationThreadColors.receivedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (conversation.booking.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.calendar,
                            size: 13,
                            color: ConversationThreadColors.gold,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              conversation.booking,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: ConversationThreadColors.receivedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        connectionStatus,
      ],
    ),
  );
}

class ConversationDateDivider extends StatelessWidget {
  const ConversationDateDivider({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 18),
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          const Expanded(
            child: Divider(color: ConversationThreadColors.border),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * .75),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: ConversationThreadColors.border),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: ConversationThreadColors.date,
                ),
              ),
            ),
          ),
          const Expanded(
            child: Divider(color: ConversationThreadColors.border),
          ),
        ],
      ),
    ),
  );
}

class ConversationThreadEmpty extends StatelessWidget {
  const ConversationThreadEmpty({super.key, required this.vendor});
  final bool vendor;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ConversationThreadColors.border),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              AppIcons.chat,
              size: 30,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Every celebration starts with a hello',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            vendor
                ? 'No messages yet. Say hello to your customer.'
                : 'No messages yet. Say hello to your vendor.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.7,
              color: ConversationThreadColors.receivedText,
            ),
          ),
        ],
      ),
    ),
  );
}

class ConversationComposer extends StatelessWidget {
  const ConversationComposer({
    super.key,
    required this.controller,
    required this.busy,
    required this.locked,
    required this.hasAttachment,
    required this.maxLines,
    required this.onAttach,
    required this.onChanged,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool busy, locked, hasAttachment;
  final int maxLines;
  final ValueChanged<bool> onAttach;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, value, _) => Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: ConversationThreadColors.composerBorder),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: ConversationThreadColors.sent.withValues(alpha: .035),
            blurRadius: 16,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          PopupMenuButton<bool>(
            tooltip: 'Attach image or document',
            enabled: !busy && !locked,
            icon: const Icon(
              AppIcons.attach,
              color: ConversationThreadColors.gold,
              size: 22,
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: true, child: Text('Choose image')),
              PopupMenuItem(value: false, child: Text('Choose PDF or image')),
            ],
            onSelected: onAttach,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: !busy && !locked,
              minLines: 1,
              maxLines: maxLines,
              maxLength: 5000,
              style: const TextStyle(fontSize: 14, height: 1.5),
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Write a message…',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 13,
                ),
                counterText: '',
              ),
              onChanged: onChanged,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filled(
            tooltip: busy ? 'Sending message' : 'Send message',
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: const CircleBorder(),
            ),
            onPressed:
                busy || locked || (value.text.trim().isEmpty && !hasAttachment)
                ? null
                : onSend,
            icon: busy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  )
                : const Icon(AppIcons.send, color: Colors.white, size: 21),
          ),
        ],
      ),
    ),
  );
}

class ConversationAttachmentPreview extends StatelessWidget {
  const ConversationAttachmentPreview({
    super.key,
    required this.name,
    required this.onRemove,
  });
  final String name;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    padding: const EdgeInsets.only(left: 14, top: 5, bottom: 5, right: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: ConversationThreadColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Icon(
          AppIcons.document,
          size: 21,
          color: ConversationThreadColors.gold,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            maxLines: MediaQuery.textScalerOf(context).scale(12) > 18 ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.5),
          ),
        ),
        IconButton(
          tooltip: 'Remove attachment',
          onPressed: onRemove,
          icon: const Icon(AppIcons.close, size: 18),
        ),
      ],
    ),
  );
}
