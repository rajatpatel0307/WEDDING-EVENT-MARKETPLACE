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
  @override
  Widget build(BuildContext context) {
    final provider = conversationsProvider((page: page, search: search));
    return WorkspaceScaffold(
      allowVendor: true,
      title: 'Messages',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
          await settleWorkspaceRefresh(ref.read(provider.future));
        },
        child: ListView(
          padding: const EdgeInsets.all(21),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            WorkspaceHeading(
              'Messages',
              description:
                  ref.watch(authSessionProvider).asData?.value?.role == 'Vendor'
                  ? 'Your conversations with customers.'
                  : 'Your conversations with vendors.',
            ),
            const ChatConnectionStatus(),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search conversations',
                prefixIcon: Icon(AppIcons.search),
              ),
              onSubmitted: (v) => setState(() {
                search = v.trim();
                page = 1;
              }),
            ),
            const SizedBox(height: 14),
            WorkspaceAsync(
              value: ref.watch(provider),
              retry: () => ref.invalidate(provider),
              builder: (data) => Column(
                children: [
                  if (data.rows.isEmpty)
                    WorkspacePanel(
                      title: 'Start a conversation',
                      child: Column(
                        children: [
                          const Text(
                            'Select a chat or find a vendor to get started.',
                          ),
                          TextButton(
                            onPressed: () => context.go('/explore'),
                            child: const Text('Explore vendors'),
                          ),
                        ],
                      ),
                    ),
                  for (final c in data.rows)
                    WorkspacePanel(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ConversationAvatar(conversation: c),
                        title: Text(c.name),
                        subtitle: Text(
                          '${c.lastMessage}\n${workspaceDate(c.updatedAt)}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: c.unread > 0
                            ? Semantics(
                                label: '${c.unread} unread messages',
                                child: Badge(label: Text('${c.unread}')),
                              )
                            : const Icon(AppIcons.forward),
                        onTap: () => context.push(
                          communicationPath(
                            '/chat/${c.id}',
                            ref.read(authSessionProvider).asData?.value?.role ??
                                'Customer',
                          ),
                        ),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: page > 1
                            ? () => setState(() => page--)
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page $page'),
                      TextButton(
                        onPressed: data.hasMore
                            ? () => setState(() => page++)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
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
  const ChatConnectionStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(socketConnectedProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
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
        color: const Color(0xfffbfaf6),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkspaceAsync(
                    value: ref.watch(conversationProvider(id)),
                    retry: () => ref.invalidate(conversationProvider(id)),
                    builder: (c) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ConversationAvatar(conversation: c),
                      title: Text(
                        c.name,
                        style: const TextStyle(
                          fontFamily: 'Gelasio',
                          color: Color(0xff3d513b),
                        ),
                      ),
                      subtitle: Text(
                        state.online == null
                            ? c.booking
                            : state.online!
                            ? 'Online'
                            : 'Offline',
                      ),
                    ),
                  ),
                  const ChatConnectionStatus(),
                ],
              ),
            ),
            if (state.error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 21),
                child: WorkspaceProblem(
                  message: state.error,
                  retry: () => flow.refresh(),
                ),
              ),
            if (state.loading) const LinearProgressIndicator(),
            if (state.sending && state.uploadProgress != null)
              LinearProgressIndicator(value: state.uploadProgress),
            Expanded(
              child: state.messages.isEmpty && !state.loading
                  ? const Center(
                      child: Text('No messages yet. Say hello to your vendor.'),
                    )
                  : ListView.builder(
                      reverse: true,
                      controller: scroll,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 21,
                        vertical: 10,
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
                                    .toIso8601String()
                                    .split('T')
                                    .first !=
                                m.createdAt.toIso8601String().split('T').first;
                        return Column(
                          children: [
                            if (showDate)
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  workspaceDate(m.createdAt.toIso8601String()),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xffaa9572),
                                  ),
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
            if (newMessages)
              TextButton(
                onPressed: () {
                  scroll.animateTo(
                    0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                  );
                  setState(() => newMessages = false);
                },
                child: const Text('New messages ↓'),
              ),
            if (state.typing)
              const Padding(
                padding: EdgeInsets.all(7),
                child: Text(
                  'Vendor is typing…',
                  style: TextStyle(color: Color(0xffa19070), fontSize: 11),
                ),
              ),
            if (state.attachmentName.isNotEmpty)
              ListTile(
                dense: true,
                title: Text(state.attachmentName),
                trailing: IconButton(
                  tooltip: 'Remove attachment',
                  onPressed: state.pending == null
                      ? flow.cancelAttachment
                      : null,
                  icon: const Icon(AppIcons.close),
                ),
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
            SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 7, 14, 7),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xffded5c3)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    PopupMenuButton<bool>(
                      tooltip: 'Attach image or document',
                      enabled: !state.sending && state.pending == null,
                      icon: const Icon(
                        AppIcons.attach,
                        color: Color(0xffb09a72),
                      ),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: true,
                          child: Text('Choose image'),
                        ),
                        const PopupMenuItem(
                          value: false,
                          child: Text('Choose PDF or image'),
                        ),
                      ],
                      onSelected: attach,
                    ),
                    Expanded(
                      child: TextField(
                        controller: composer,
                        enabled: !state.sending && state.pending == null,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 5000,
                        decoration: const InputDecoration(
                          hintText: 'Write a message…',
                          border: InputBorder.none,
                          counterText: '',
                        ),
                        onChanged: (v) => typing?.changed(v),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: state.sending
                          ? 'Sending message'
                          : 'Send message',
                      onPressed: state.sending || state.pending != null
                          ? null
                          : () async {
                              typing?.stop();
                              if (await flow.send(composer.text) && mounted) {
                                composer.clear();
                              }
                            },
                      icon: state.sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(AppIcons.send, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConversationAvatar extends StatelessWidget {
  const ConversationAvatar({super.key, required this.conversation});
  final Conversation conversation;
  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final fallback = CircleAvatar(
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
      width: 40,
      height: 40,
      imageBuilder: (_, image) => CircleAvatar(backgroundImage: image),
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
    final m = message, color = m.mine ? Colors.white : const Color(0xff5c6352);
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: m.mine ? const Color(0xff365441) : Colors.white,
          border: Border.all(
            color: m.mine ? const Color(0xff365441) : const Color(0xffeae3d7),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                  style: TextStyle(color: color, fontSize: 12, height: 1.8),
                ),
              if (m.hasAttachment)
                TextButton.icon(
                  onPressed: onAttachment,
                  icon: Icon(AppIcons.document, color: color, size: 17),
                  label: Text(m.attachmentName, style: TextStyle(color: color)),
                ),
            ],
            const SizedBox(height: 5),
            Wrap(
              spacing: 7,
              children: [
                Text(
                  '${m.createdAt.toLocal().hour.toString().padLeft(2, '0')}:${m.createdAt.toLocal().minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: color.withValues(alpha: .7),
                    fontSize: 9,
                  ),
                ),
                if (m.mine)
                  Semantics(
                    label: 'Message ${m.status}',
                    child: Text(
                      m.status,
                      style: TextStyle(
                        color: m.status == 'Read'
                            ? const Color(0xffd4e4c1)
                            : color.withValues(alpha: .7),
                        fontSize: 9,
                      ),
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
