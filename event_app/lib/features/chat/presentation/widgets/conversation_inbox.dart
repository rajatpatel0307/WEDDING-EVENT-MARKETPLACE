import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/vendor_theme.dart';
import '../../../../core/theme/workspace_theme.dart';
import '../../../../shared/widgets/workspace_widgets.dart';
import '../../domain/chat_models.dart';

class ConversationInboxHeader extends StatelessWidget {
  const ConversationInboxHeader({super.key, required this.vendor});
  final bool vendor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          vendor
              ? 'YOUR BUSINESS, BEAUTIFULLY CONNECTED'
              : 'YOUR CELEBRATION, BEAUTIFULLY PLANNED',
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.6,
            color: WorkspaceColors.eyebrow,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Messages',
                style: vendor
                    ? TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.9,
                        color: theme.colorScheme.primary,
                      )
                    : AppTypography.display.copyWith(
                        fontSize: 34,
                        color: theme.colorScheme.primary,
                      ),
              ),
            ),
            if (MediaQuery.textScalerOf(context).scale(34) < 45) ...[
              const SizedBox(width: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: vendor ? VendorColors.tint : WorkspaceColors.tint,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Icon(
                    AppIcons.chat,
                    size: 25,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          vendor
              ? 'Your conversations with customers.'
              : 'Your conversations with vendors.',
          style: const TextStyle(fontSize: 12, height: 1.7),
        ),
      ],
    );
  }
}

class ConversationSearch extends StatelessWidget {
  const ConversationSearch({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });
  final TextEditingController controller;
  final ValueChanged<String> onChanged, onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search conversations',
            prefixIcon: const Icon(AppIcons.search, size: 20),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: onClear,
                    icon: const Icon(AppIcons.close, size: 18),
                  ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
          ),
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        ),
      );
}

class ConversationInboxList extends StatelessWidget {
  const ConversationInboxList({
    super.key,
    required this.rows,
    required this.avatarBuilder,
    required this.onOpen,
  });
  final List<Conversation> rows;
  final Widget Function(Conversation) avatarBuilder;
  final ValueChanged<Conversation> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vendor = theme.extension<VendorWorkspaceStyle>() != null;
    final border = vendor ? VendorColors.border : WorkspaceColors.border;
    final muted = vendor ? VendorColors.muted : WorkspaceColors.muted;
    final largeText = MediaQuery.textScalerOf(context).scale(13) > 18;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12, left: 2, right: 2),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              const Text(
                'Conversations',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                '${rows.length} on this page',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, indent: 78, endIndent: 16, color: border),
                Builder(
                  builder: (context) {
                    final c = rows[i];
                    final unread = c.unread > 0;
                    return InkWell(
                      key: ValueKey('conversation-${c.id}'),
                      onTap: () => onOpen(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: avatarBuilder(c),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.name.isEmpty
                                              ? 'Conversation'
                                              : c.name,
                                          maxLines: largeText ? 3 : 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            height: 1.4,
                                            fontWeight: unread
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (!largeText) ...[
                                        const SizedBox(width: 10),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 3,
                                          ),
                                          child: Text(
                                            workspaceDate(c.updatedAt),
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: muted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.lastMessage.trim().isEmpty
                                              ? 'Open conversation'
                                              : c.lastMessage,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            height: 1.6,
                                            color: unread ? null : muted,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (unread)
                                        Semantics(
                                          label: '${c.unread} unread messages',
                                          excludeSemantics: true,
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 22,
                                              minHeight: 22,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.colorScheme.primary,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              c.unread > 99
                                                  ? '99+'
                                                  : '${c.unread}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Icon(
                                          AppIcons.chevronRight,
                                          size: 17,
                                          color: muted,
                                        ),
                                    ],
                                  ),
                                  if (largeText)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        workspaceDate(c.updatedAt),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: muted,
                                        ),
                                      ),
                                    ),
                                  if (c.booking.trim().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 9),
                                      child: Row(
                                        children: [
                                          Icon(
                                            AppIcons.calendar,
                                            size: 12,
                                            color: muted,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              c.booking,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: muted,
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
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ConversationInboxEmpty extends StatelessWidget {
  const ConversationInboxEmpty({
    super.key,
    required this.searching,
    required this.vendor,
    required this.onAction,
  });
  final bool searching, vendor;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => WorkspacePanel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(
            searching ? AppIcons.search : AppIcons.chat,
            size: 30,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            searching ? 'No conversations found' : 'Start a conversation',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            searching
                ? 'Try another name or clear your search.'
                : vendor
                ? 'Open a booking to start a conversation with your customer.'
                : 'Find a vendor and start planning your celebration together.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, height: 1.7),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onAction,
            child: Text(
              searching
                  ? 'Clear search'
                  : vendor
                  ? 'Manage bookings'
                  : 'Explore vendors',
            ),
          ),
        ],
      ),
    ),
  );
}
