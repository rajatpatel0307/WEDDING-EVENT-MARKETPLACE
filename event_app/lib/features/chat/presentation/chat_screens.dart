import '../../vendor_workspace/presentation/vendor_components.dart';
import '../../auth/auth_ui.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/presentation/app_feedback.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../shared/widgets/workspace_widgets.dart';
import '../../../core/network/socket_client.dart';
import '../../invoices/invoices_ui.dart';
import '../domain/chat_models.dart';
import 'chat_providers.dart';
import 'chat_controller.dart';
import 'widgets/conversation_inbox.dart';
import 'widgets/conversation_thread.dart';

class StartConversationButton extends ConsumerStatefulWidget {
  const StartConversationButton({
    super.key,
    required this.contextData,
    this.label,
    this.icon = AppIcons.chat,
    this.iconSize = 17,
    this.style,
    this.enabled = true,
  });
  final Map<String, Object?> contextData;
  final String? label;
  final IconData icon;
  final double iconSize;
  final ButtonStyle? style;
  final bool enabled;
  @override
  ConsumerState<StartConversationButton> createState() =>
      _StartConversationButtonState();
}

class _StartConversationButtonState
    extends ConsumerState<StartConversationButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: widget.style,
    icon: Icon(widget.icon, size: widget.iconSize),
    label: Text(
      busy
          ? 'Opening conversation…'
          : widget.label ??
                (ref.watch(authSessionProvider).asData?.value?.role == 'Vendor'
                    ? 'Message customer'
                    : 'Message vendor'),
    ),
    onPressed: busy || !widget.enabled
        ? null
        : () async {
            final owner = ref.read(communicationIdentityProvider);
            if (owner == null) {
              context.push('/auth/login');
              return;
            }
            setState(() => busy = true);
            try {
              final id = await ref
                  .read(chatRepositoryProvider)
                  .start(widget.contextData);
              if (context.mounted &&
                  owner == ref.read(communicationIdentityProvider)) {
                context.push(
                  communicationPath(
                    '/chat/$id',
                    ref.read(authSessionProvider).asData?.value?.role ??
                        'Customer',
                  ),
                );
              }
            } catch (error) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  AppSnackBar(content: Text(workspaceError(error))),
                );
              }
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
  );
}

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});
  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  int page = 1;
  String search = '';
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  void _applySearch(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query == search && page == 1) return;
    setState(() {
      search = query;
      page = 1;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _applySearch('');
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = conversationsProvider((page: page, search: search));
    final role =
        ref.watch(authSessionProvider).asData?.value?.role ?? 'Customer';
    final vendor = role == 'Vendor';
    return WorkspaceScaffold(
      allowVendor: true,
      title: 'Messages',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: vendor
              ? vendorPagePadding(context)
              : const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ConversationInboxHeader(vendor: vendor),
            const SizedBox(height: 12),
            const ChatConnectionStatus(compact: true),
            const SizedBox(height: 18),
            ConversationSearch(
              controller: _searchController,
              onChanged: (value) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(
                  const Duration(milliseconds: 350),
                  () => _applySearch(value),
                );
              },
              onSubmitted: _applySearch,
              onClear: _clearSearch,
            ),
            const SizedBox(height: 24),
            WorkspaceAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.rows.isEmpty)
                    ConversationInboxEmpty(
                      searching: search.isNotEmpty,
                      vendor: vendor,
                      onAction: search.isNotEmpty
                          ? _clearSearch
                          : () => context.go(
                              vendor ? '/vendor/bookings' : '/explore',
                            ),
                    )
                  else
                    ConversationInboxList(
                      rows: data.rows,
                      avatarBuilder: (c) =>
                          ConversationAvatar(conversation: c, radius: 24),
                      onOpen: (c) => context.push(
                        communicationPath('/chat/${c.id}', role),
                      ),
                    ),
                  if (page > 1 || data.hasMore) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: page > 1
                              ? () => setState(() => page--)
                              : null,
                          icon: const Icon(AppIcons.back, size: 15),
                          label: const Text('Previous'),
                        ),
                        Text(
                          'Page $page',
                          style: const TextStyle(fontSize: 11),
                        ),
                        TextButton.icon(
                          onPressed: data.hasMore
                              ? () => setState(() => page++)
                              : null,
                          icon: const Icon(AppIcons.forward, size: 15),
                          label: const Text('Next'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatConnectionStatus extends ConsumerWidget {
  const ChatConnectionStatus({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(socketConnectedProvider);
    final status = Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 5 : 10),
      child: Row(
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: connected
                ? const Color(0xff7e9e71)
                : const Color(0xffc1a163),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              connected
                  ? 'Live updates connected'
                  : 'Reconnecting · messages remain saved',
              style: const TextStyle(fontSize: 11),
            ),
          ),
          if (!connected)
            IconButton(
              tooltip: 'Reconnect',
              onPressed: () => ref.read(socketClientProvider)?.resume(),
              icon: const Icon(AppIcons.refresh, size: 18),
            ),
        ],
      ),
    );
    if (!compact) return status;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.fromBorderSide(
          (Theme.of(context).cardTheme.shape as RoundedRectangleBorder).side,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: status,
      ),
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final composer = TextEditingController(), scroll = ScrollController();
  TypingThrottle? typing;
  SocketClient? socketClient;
  VisibleConversation? visibleConversation;
  bool active = false, newMessages = false;
  String? owner;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      owner = ref.read(communicationIdentityProvider);
      visibleConversation = ref.read(visibleConversationProvider.notifier);
      final socket = socketClient = ref.read(socketClientProvider);
      typing = TypingThrottle((v) => socket?.typing(widget.id, v));
      socket?.subscribe(widget.id);
      active = true;
      ref.read(chatControllerProvider(widget.id).notifier).setVisible(true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    typing?.dispose();
    socketClient?.leave(widget.id);
    composer.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    typing?.stop();
    visibleConversation?.hide(widget.id);
    super.deactivate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    active = s == AppLifecycleState.resumed;
    typing?.stop();
    if (mounted) {
      ref.read(chatControllerProvider(widget.id).notifier).setVisible(active);
    }
  }

  Future<void> attach(bool image) async {
    try {
      String name;
      Uint8List bytes;
      if (image) {
        final file = await ImagePicker().pickImage(source: ImageSource.gallery);
        if (file == null || await file.length() > 5 * 1024 * 1024) return;
        name = file.name;
        bytes = await file.readAsBytes();
      } else {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
        );
        if (file == null ||
            (await file.length() ?? 6 * 1024 * 1024) > 5 * 1024 * 1024) {
          return;
        }
        name = file.name;
        bytes = await file.readAsBytes();
      }
      if (mounted && owner == ref.read(communicationIdentityProvider)) {
        await ref
            .read(chatControllerProvider(widget.id).notifier)
            .attach(name, bytes);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const AppSnackBar(
            content: Text(
              'Unable to select this file. Choose a PDF, PNG or JPEG under 5 MB.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVendor =
        ref.watch(authSessionProvider).asData?.value?.role == 'Vendor';
    final id = widget.id,
        state = ref.watch(chatControllerProvider(id)),
        flow = ref.read(chatControllerProvider(id).notifier);
    final isVisible =
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
    if (active != isVisible) {
      active = isVisible;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) flow.setVisible(isVisible);
      });
    }
    ref.listen(communicationIdentityProvider, (_, next) {
      if (owner != next) {
        composer.clear();
        typing?.dispose();
        typing = null;
      }
    });
    ref.listen(chatControllerProvider(id), (previous, next) {
      if (next.messages.length <= (previous?.messages.length ?? 0)) return;
      if (previous != null &&
          previous.messages.isNotEmpty &&
          next.messages.last.id == previous.messages.last.id) {
        return;
      }
      final atBottom = !scroll.hasClients || scroll.offset < 120;
      final oldOffset = scroll.hasClients ? scroll.offset : 0.0;
      final oldExtent = scroll.hasClients
          ? scroll.position.maxScrollExtent
          : 0.0;
      if (atBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) {
            scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
            );
          }
        });
      } else if (mounted) {
        setState(() => newMessages = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) {
            scroll.jumpTo(
              (oldOffset + scroll.position.maxScrollExtent - oldExtent).clamp(
                0.0,
                scroll.position.maxScrollExtent,
              ),
            );
          }
        });
      }
    });
    return WorkspaceScaffold(
      allowVendor: true,
      title: 'Messages',
      child: ColoredBox(
        color: ConversationThreadColors.background,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * .36,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      WorkspaceAsync(
                        value: ref.watch(conversationProvider(id)),
                        retry: () => ref.invalidate(conversationProvider(id)),
                        builder: (c) => ConversationThreadHeader(
                          conversation: c,
                          avatar: ConversationAvatar(
                            conversation: c,
                            radius: 24,
                          ),
                          online: state.online,
                          connectionStatus: const ChatConnectionStatus(
                            compact: true,
                          ),
                        ),
                      ),
                      if (state.error.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                          child: WorkspaceProblem(
                            message: state.error,
                            retry: () => flow.refresh(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (state.loading) const LinearProgressIndicator(),
              if (state.sending && state.uploadProgress != null)
                LinearProgressIndicator(value: state.uploadProgress),
              Expanded(
                child: state.messages.isEmpty && !state.loading
                    ? ConversationThreadEmpty(vendor: isVendor)
                    : ListView.builder(
                        reverse: true,
                        controller: scroll,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        itemCount:
                            state.messages.length + (state.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.messages.length) {
                            return TextButton(
                              onPressed: state.loading
                                  ? null
                                  : () => flow.refresh(older: true),
                              child: const Text('Load older messages'),
                            );
                          }
                          final m =
                              state.messages[state.messages.length - 1 - index];
                          final previous = state.messages.length - 2 - index;
                          final showDate =
                              previous < 0 ||
                              state.messages[previous].createdAt
                                      .toLocal()
                                      .toIso8601String()
                                      .split('T')
                                      .first !=
                                  m.createdAt
                                      .toLocal()
                                      .toIso8601String()
                                      .split('T')
                                      .first;
                          return Column(
                            children: [
                              if (showDate)
                                ConversationDateDivider(
                                  label: workspaceDate(
                                    m.createdAt.toLocal().toIso8601String(),
                                  ),
                                ),
                              MessageBubble(
                                message: m,
                                onAttachment: () async {
                                  flow.setVisible(false);
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => DocumentScreen(
                                        path:
                                            '/api/communication/conversations/$id/messages/${m.id}/file',
                                        extension: m.mime == 'application/pdf'
                                            ? 'pdf'
                                            : m.mime == 'image/png'
                                            ? 'png'
                                            : 'jpg',
                                        title: 'Private attachment',
                                      ),
                                    ),
                                  );
                                  if (mounted) flow.setVisible(true);
                                },
                              ),
                            ],
                          );
                        },
                      ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      constraints.maxHeight *
                      (constraints.maxHeight < 560 ? .55 : .45),
                ),
                child: SingleChildScrollView(
                  reverse: true,
                  child: Column(
                    children: [
                      if (newMessages)
                        TextButton.icon(
                          onPressed: () {
                            if (scroll.hasClients) {
                              scroll.animateTo(
                                0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                              );
                            }
                            setState(() => newMessages = false);
                          },
                          icon: const Icon(AppIcons.chevron, size: 16),
                          label: const Text('New messages'),
                        ),
                      if (state.typing)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isVendor
                                  ? 'Customer is typing…'
                                  : 'Vendor is typing…',
                              style: const TextStyle(
                                color: Color(0xffa19070),
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      if (state.attachmentName.isNotEmpty)
                        ConversationAttachmentPreview(
                          name: state.attachmentName,
                          onRemove: state.pending == null
                              ? flow.cancelAttachment
                              : null,
                        ),
                      if (state.pending != null && !state.sending)
                        TextButton(
                          onPressed: () async {
                            if (await flow.send('', retry: true) && mounted) {
                              composer.clear();
                            }
                          },
                          child: const Text('Reconcile / retry same message'),
                        ),
                      ConversationComposer(
                        controller: composer,
                        busy: state.sending,
                        locked: state.pending != null,
                        hasAttachment: state.attachment != null,
                        maxLines: constraints.maxHeight < 340
                            ? 1
                            : constraints.maxHeight < 560
                            ? 2
                            : 4,
                        onAttach: attach,
                        onChanged: (v) => typing?.changed(v),
                        onSend: () async {
                          typing?.stop();
                          if (await flow.send(composer.text) && mounted) {
                            composer.clear();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConversationAvatar extends StatelessWidget {
  const ConversationAvatar({
    super.key,
    required this.conversation,
    this.radius = 20,
  });
  final Conversation conversation;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xfff2ecdf),
      foregroundColor: const Color(0xffa38b60),
      child: Text(c.name.isEmpty ? 'V' : c.name.substring(0, 1)),
    );
    final uri = Uri.tryParse(c.image);
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty) {
      return fallback;
    }
    return CachedNetworkImage(
      imageUrl: c.image,
      width: radius * 2,
      height: radius * 2,
      imageBuilder: (_, image) =>
          CircleAvatar(radius: radius, backgroundImage: image),
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, this.onAttachment});
  final ChatMessage message;
  final VoidCallback? onAttachment;
  @override
  Widget build(BuildContext context) {
    final m = message;
    final color = m.mine ? Colors.white : ConversationThreadColors.receivedText;
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: m.mine ? ConversationThreadColors.sent : Colors.white,
          border: Border.all(
            color: m.mine
                ? ConversationThreadColors.sent
                : ConversationThreadColors.border,
          ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(m.mine ? 18 : 5),
            bottomRight: Radius.circular(m.mine ? 5 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.deleted)
              Text(
                'Message deleted',
                style: TextStyle(color: color, fontStyle: FontStyle.italic),
              )
            else ...[
              if (m.text.isNotEmpty)
                Text(
                  m.text,
                  style: TextStyle(color: color, fontSize: 14, height: 1.55),
                ),
              if (m.hasAttachment)
                TextButton.icon(
                  onPressed: onAttachment,
                  icon: Icon(AppIcons.document, color: color, size: 17),
                  label: Text(
                    m.attachmentName,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ),
            ],
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              children: [
                Text(
                  '${m.createdAt.toLocal().hour.toString().padLeft(2, '0')}:${m.createdAt.toLocal().minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: color.withValues(alpha: .7),
                    fontSize: 10,
                  ),
                ),
                if (m.mine)
                  Semantics(
                    label: 'Message ${m.status}',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          m.status == 'Read' || m.status == 'Delivered'
                              ? Icons.done_all
                              : AppIcons.check,
                          size: 13,
                          color: m.status == 'Read'
                              ? ConversationThreadColors.read
                              : color.withValues(alpha: .7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          m.status,
                          style: TextStyle(
                            color: m.status == 'Read'
                                ? ConversationThreadColors.read
                                : color.withValues(alpha: .7),
                            fontSize: 10,
                          ),
                        ),
                      ],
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
