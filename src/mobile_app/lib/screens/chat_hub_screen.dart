import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ChatHubScreen extends StatefulWidget {
  final AppUser user;
  final SmartAutoCareApi api;
  final List<Workshop> workshops;
  final void Function(Workshop? workshop, String? serviceType)? onQuickBook;

  const ChatHubScreen({
    super.key,
    required this.user,
    required this.api,
    required this.workshops,
    this.onQuickBook,
  });

  @override
  State<ChatHubScreen> createState() => _ChatHubScreenState();
}

class _ChatHubScreenState extends State<ChatHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Live Threads state
  List<ChatThread> _threads = [];
  bool _loadingThreads = true;

  // Smart Assistant state
  final _assistantController = TextEditingController();
  final List<_AssistantBubble> _assistantMessages = [
    const _AssistantBubble(
      isUser: false,
      text:
          'Assalam-o-Alaikum! I am your Smart Auto Care Diagnostic Assistant.\n\nTap a symptom below or describe any issue with your vehicle to get an instant diagnosis, PKR cost estimate, and verified workshop recommendation.',
    ),
  ];
  bool _thinking = false;

  static const List<String> _quickPrompts = [
    'Brakes squeaking when stopping',
    'Oil change schedule & cost',
    'AC is not cooling well',
    'Engine overheating warning',
    'Car battery weak to start',
    'Steering vibrates at 80 km/h',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadThreads();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _assistantController.dispose();
    super.dispose();
  }

  Future<void> _loadThreads() async {
    setState(() => _loadingThreads = true);
    try {
      final list = await widget.api.fetchChatThreads();
      if (!mounted) return;
      setState(() {
        _threads = list;
        _loadingThreads = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingThreads = false);
    }
  }

  Future<void> _askAssistant(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _assistantController.clear();
    setState(() {
      _assistantMessages.add(_AssistantBubble(isUser: true, text: trimmed));
      _thinking = true;
    });

    try {
      final reply = await widget.api.askAssistant(trimmed);
      if (!mounted) return;
      setState(() {
        _assistantMessages.add(
          _AssistantBubble(
            isUser: false,
            text: reply.reply,
            replyMeta: reply,
          ),
        );
        _thinking = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _assistantMessages.add(
          _AssistantBubble(
            isUser: false,
            text: 'Assistant error: ${err.toString().replaceFirst('Exception: ', '')}',
          ),
        );
        _thinking = false;
      });
    }
  }

  Future<void> _openThread(ChatThread thread) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatConversationScreen(
          thread: thread,
          user: widget.user,
          api: widget.api,
        ),
      ),
    );
    await _loadThreads();
  }

  Future<void> _startNewWorkshopChat() async {
    if (widget.workshops.isEmpty) return;
    final picked = await showModalBottomSheet<Workshop>(
      context: context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Message a Verified Workshop',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 10),
          ...widget.workshops.map(
            (w) => ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.lightBlue,
                child: Icon(Icons.storefront_rounded, color: AppTheme.primaryBlue),
              ),
              title: Text(w.name),
              subtitle: Text(w.location),
              onTap: () => Navigator.pop(ctx, w),
            ),
          ),
        ],
      ),
    );
    if (picked != null) {
      final thread = await widget.api.startChatThread(
        workshopId: picked.id,
        workshopName: picked.name,
        subject: 'Inquiry — ${picked.name}',
      );
      await _openThread(thread);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryBlue,
            unselectedLabelColor: Colors.blueGrey,
            indicatorColor: AppTheme.primaryBlue,
            tabs: const [
              Tab(
                icon: Icon(Icons.auto_awesome_rounded, size: 18),
                text: 'AI Mechanic Assistant',
              ),
              Tab(
                icon: Icon(Icons.forum_rounded, size: 18),
                text: 'Workshop Messages',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildAssistantTab(),
              _buildThreadsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAssistantTab() {
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: _quickPrompts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) => ActionChip(
              label: Text(
                _quickPrompts[idx],
                style: const TextStyle(fontSize: 11),
              ),
              backgroundColor: AppTheme.lightBlue,
              side: BorderSide.none,
              onPressed: () => _askAssistant(_quickPrompts[idx]),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _assistantMessages.length + (_thinking ? 1 : 0),
            itemBuilder: (_, idx) {
              if (_thinking && idx == _assistantMessages.length) {
                return const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      'Analyzing vehicle symptoms...',
                      style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                    ),
                  ),
                );
              }
              final msg = _assistantMessages[idx];
              return Align(
                alignment:
                    msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  constraints: const BoxConstraints(maxWidth: 310),
                  decoration: BoxDecoration(
                    color: msg.isUser ? AppTheme.primaryBlue : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: msg.isUser ? null : Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: msg.isUser ? Colors.white : AppTheme.navy,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      if (msg.replyMeta != null && widget.onQuickBook != null) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Chip(
                              label: Text(
                                'Urgency: ${msg.replyMeta!.urgency}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: AppTheme.lightBlue,
                              side: BorderSide.none,
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () => widget.onQuickBook!(
                                msg.replyMeta!.suggestedWorkshop,
                                msg.replyMeta!.recommendedService,
                              ),
                              icon: const Icon(Icons.calendar_month, size: 16),
                              label: Text(
                                'Book ${msg.replyMeta!.recommendedService}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _assistantController,
                  decoration: const InputDecoration(
                    hintText: 'Ask about symptoms, cost, oil, brakes...',
                  ),
                  onSubmitted: _askAssistant,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                ),
                onPressed: () => _askAssistant(_assistantController.text),
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildThreadsTab() {
    if (_loadingThreads) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        if (widget.user.role == UserRole.owner)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: OutlinedButton.icon(
              onPressed: _startNewWorkshopChat,
              icon: const Icon(Icons.add_comment_rounded),
              label: const Text('Start New Workshop Conversation'),
            ),
          ),
        Expanded(
          child: _threads.isEmpty
              ? const Center(
                  child: Text(
                    'No workshop chat threads yet.',
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadThreads,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _threads.length,
                    itemBuilder: (_, idx) {
                      final t = _threads[idx];
                      final title = widget.user.role == UserRole.owner
                          ? t.workshopName
                          : '${t.ownerName} (${t.workshopName})';
                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppTheme.lightBlue,
                            child: Icon(
                              Icons.chat_rounded,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          title: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${t.subject}\n${t.lastMessage}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _openThread(t),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class ChatConversationScreen extends StatefulWidget {
  final ChatThread thread;
  final AppUser user;
  final SmartAutoCareApi api;

  const ChatConversationScreen({
    super.key,
    required this.thread,
    required this.user,
    required this.api,
  });

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final _inputController = TextEditingController();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() => _loading = true);
    try {
      final list = await widget.api.fetchChatMessages(widget.thread.id);
      if (!mounted) return;
      setState(() {
        _messages = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    try {
      final msg = await widget.api.sendChatMessage(widget.thread.id, text);
      _inputController.clear();
      if (!mounted) return;
      setState(() {
        _messages.add(msg);
        _sending = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.user.role == UserRole.owner
                  ? widget.thread.workshopName
                  : widget.thread.ownerName,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              widget.thread.subject,
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadMessages,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length,
                    itemBuilder: (_, idx) {
                      final m = _messages[idx];
                      final mine = m.senderId == widget.user.id;
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 290),
                          decoration: BoxDecoration(
                            color: mine ? AppTheme.primaryBlue : Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: mine
                                ? null
                                : Border.all(color: AppTheme.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m.senderName} (${m.senderRole})',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: mine
                                      ? Colors.white70
                                      : AppTheme.primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.text,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: mine ? Colors.white : AppTheme.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    decoration: const InputDecoration(
                      hintText: 'Write a message (saved to Firestore)...',
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                  ),
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AssistantBubble {
  final bool isUser;
  final String text;
  final AssistantReply? replyMeta;

  const _AssistantBubble({
    required this.isUser,
    required this.text,
    this.replyMeta,
  });
}
