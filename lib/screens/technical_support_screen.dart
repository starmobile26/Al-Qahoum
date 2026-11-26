import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' hide TextDirection;
import 'package:url_launcher/url_launcher.dart';

import 'package:myapp/services/auth_service.dart';
import 'package:myapp/theme/star_theme.dart';

class TechnicalSupportScreen extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onBackToHome;

  const TechnicalSupportScreen({
    super.key,
    this.showBackButton = true,
    this.onBackToHome,
  });

  @override
  State<TechnicalSupportScreen> createState() => _TechnicalSupportScreenState();
}

class _TechnicalSupportScreenState extends State<TechnicalSupportScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  bool _showEmojiBar = false;
  String? _lastSentMsgId;

  static const String _supportPhone = '771042329';
  static const String _supportWhatsApp = '967771042329';

  final List<Map<String, dynamic>> _localMessages = [];

  static const List<String> _quickEmojis = [
    '👍',
    '🌹',
    '❤️',
    '😊',
    '🙏',
    '👏',
    '🔥',
    '🌸',
    '✨',
    '👌',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri.parse('tel:$phone');
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إجراء الاتصال الهاتفي')),
        );
      }
    }
  }

  Future<void> _launchWhatsAppChat(String myAccount) async {
    final msg = Uri.encodeComponent(
      'السلام عليكم فريق الدعم الفني،\n'
      'أحتاج إلى مساعدة بخصوص حسابي رقم: $myAccount\n',
    );
    final uri = Uri.parse('https://wa.me/$_supportWhatsApp?text=$msg');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح تطبيق واتساب')),
        );
      }
    }
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    DateTime dt;
    if (timestamp is Timestamp) {
      dt = timestamp.toDate();
    } else if (timestamp is String) {
      dt = DateTime.tryParse(timestamp) ?? DateTime.now();
    } else if (timestamp is DateTime) {
      dt = timestamp;
    } else {
      dt = DateTime.now();
    }

    try {
      return DateFormat('hh:mm a', 'ar').format(dt);
    } catch (_) {
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ampm = dt.hour >= 12 ? 'م' : 'ص';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute $ampm';
    }
  }

  Future<void> _sendMessage(String text, String myAccount, String myName) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _messageController.clear();
    HapticFeedback.lightImpact();

    final uid = AuthService.instance.currentUser?.uid;
    final msgId = 'msg_${DateTime.now().microsecondsSinceEpoch}';
    setState(() => _lastSentMsgId = msgId);

    final newMsg = {
      'id': msgId,
      'text': trimmed,
      'sender': 'user',
      'senderName': myName,
      'createdAt': DateTime.now().toIso8601String(),
    };

    if (uid != null) {
      try {
        final docRef =
            FirebaseFirestore.instance.collection('users').doc(uid).collection('support_chats').doc(uid);
        final docSnap = await docRef.get();

        List<dynamic> list = [];
        if (docSnap.exists && docSnap.data()?['messages'] != null) {
          list = List.from(docSnap.data()!['messages']);
        }

        list.add(newMsg);

        if (list.length > 10) {
          list = list.sublist(list.length - 10);
        }

        await docRef.set({
          'userId': uid,
          'accountNumber': myAccount,
          'customerName': myName,
          'lastMessage': trimmed,
          'updatedAt': FieldValue.serverTimestamp(),
          'messages': list,
          'unreadByAdmin': true,
          'unreadByAdminCount': FieldValue.increment(1),
          'adminUnreadCount': FieldValue.increment(1),
        }, SetOptions(merge: true));

        unawaited(_notifyAdminOfSupportMessage(
          userName: myName,
          accountNumber: myAccount,
          message: trimmed,
          userId: uid,
        ));
      } catch (_) {
        setState(() => _localMessages.add(newMsg));
      }
    } else {
      setState(() => _localMessages.add(newMsg));
    }

    _scrollToBottom();
  }

  Future<void> _notifyAdminOfSupportMessage({
    required String userName,
    required String accountNumber,
    required String message,
    required String? userId,
  }) async {
    try {
      final uri = Uri.parse('https://alqahoum2.vercel.app/api/webhook');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'admin_support_message',
          'title': 'رسالة دعم فني جديدة من $userName',
          'body': message,
          'userId': userId ?? '',
          'accountNumber': accountNumber,
          'senderName': userName,
        }),
      ).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<void> _deleteMessage(String msgId, String? uid) async {
    if (uid == null) {
      setState(() {
        _localMessages.removeWhere((m) => m['id'] == msgId);
      });
      return;
    }

    try {
      final docRef =
          FirebaseFirestore.instance.collection('users').doc(uid).collection('support_chats').doc(uid);
      final docSnap = await docRef.get();
      if (!docSnap.exists) return;

      final list = List<dynamic>.from(docSnap.data()?['messages'] ?? []);
      list.removeWhere((m) => m['id'] == msgId);

      await docRef.update({'messages': list});
    } catch (_) {}
  }

  void _showMessageOptions(Map<String, dynamic> msg, String? uid) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                dense: true,
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Colors.red, size: 24),
                title: Text(
                  'حذف الرسالة',
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.red,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteMessage(msg['id']?.toString() ?? '', uid);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.copy_rounded,
                    color: StarTheme.textDark, size: 22),
                title: Text(
                  'نسخ نص الرسالة',
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: StarTheme.textDark,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(
                      ClipboardData(text: msg['text']?.toString() ?? ''));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم نسخ النص'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: AuthService.instance.watchProfile(),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data ?? {};
        final myAccount = profile['accountNumber']?.toString() ?? '150000000';
        final myName = profile['fullName'] ?? profile['name'] ?? 'مشترك';
        final uid = AuthService.instance.currentUser?.uid;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light, // بطارية وتغطية وساعة باللون الأبيض
            statusBarBrightness: Brightness.dark,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              backgroundColor: const Color(0xFFF7F4F6),
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(66),
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: const SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.light, // بطارية وتغطية وساعة باللون الأبيض
                    statusBarBrightness: Brightness.dark,
                  ),
                  child: Container(
                decoration: const BoxDecoration(
                  gradient: StarTheme.cardGradient,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x33B20443),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        if (widget.showBackButton)
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: Colors.white, size: 20),
                            onPressed: () {
                              if (widget.onBackToHome != null) {
                                widget.onBackToHome!();
                              } else {
                                Navigator.maybePop(context);
                              }
                            },
                          )
                        else
                          const SizedBox(width: 14),

                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            color: Colors.white,
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.support_agent_rounded,
                                color: StarTheme.primaryBerry,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'القحوم موبايل',
                                    style: StarTheme.font(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'متصل الآن',
                                style: StarTheme.font(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          icon: const Icon(Icons.phone_rounded,
                              color: Colors.white, size: 22),
                          tooltip: 'اتصال هاتفي',
                          onPressed: () => _launchCall(_supportPhone),
                        ),

                        IconButton(
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              color: Colors.white, size: 22),
                          tooltip: 'محادثة واتساب',
                          onPressed: () => _launchWhatsAppChat(myAccount),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

            body: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: Column(
                children: [
                  Expanded(
                    child: uid == null
                        ? _buildMessagesList(_localMessages, uid)
                        : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .collection('support_chats')
                                .doc(uid)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData ||
                                  !snapshot.data!.exists ||
                                  snapshot.data!.data()?['messages'] == null) {
                                return _buildMessagesList(_localMessages, uid);
                              }

                              final rawList =
                                  snapshot.data!.data()!['messages'] as List<dynamic>;
                              final messages = rawList
                                  .map((m) => Map<String, dynamic>.from(m as Map))
                                  .toList();

                              return _buildMessagesList(messages, uid);
                            },
                          ),
                  ),

                  if (_showEmojiBar) _buildEmojiBar(),

                  _buildInputBar(myAccount, myName),
                ],
              ),
            ),
          ),
        ),
      );
    },
    );
  }

  Widget _buildMessagesList(List<Map<String, dynamic>> messages, String? uid) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return ListView.builder(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      itemCount: messages.length + 1, // +1 for the date header
      itemBuilder: (context, index) {
        if (index == 0) {
          return Center(
            child: Container(
              margin: const EdgeInsets.only(top: 4, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                'اليوم',
                style: StarTheme.font(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: StarTheme.textMuted,
                ),
              ),
            ),
          );
        }

        final msg = messages[index - 1];
        final isUser = msg['sender'] == 'user';
        final isNewlySent = msg['id'] != null && msg['id'] == _lastSentMsgId;
        final text = msg['text']?.toString() ?? '';
        final timeStr = _formatTime(msg['createdAt']);

        final bubbleWidget = Align(
          alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            decoration: BoxDecoration(
              gradient: isUser ? StarTheme.cardGradient : null,
              color: isUser ? null : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft:
                    isUser ? const Radius.circular(2) : const Radius.circular(16),
                bottomRight:
                    isUser ? const Radius.circular(16) : const Radius.circular(2),
              ),
              boxShadow: [
                BoxShadow(
                  color: isUser
                      ? StarTheme.primaryBerry.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onLongPress: () => _showMessageOptions(msg, uid),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment:
                        isUser ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                    children: [
                      Text(
                        text,
                        style: StarTheme.font(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isUser ? Colors.white : StarTheme.textDark,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            timeStr,
                            style: StarTheme.font(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isUser
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : StarTheme.textMuted,
                            ),
                          ),
                          if (isUser) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.done_all_rounded,
                              size: 15,
                              color: Colors.white, // صحين باللون الأبيض الصافي
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        if (isNewlySent) {
          return _WhatsAppBubbleSlideAnimation(
            key: ValueKey(msg['id']),
            child: bubbleWidget,
          );
        }

        return bubbleWidget;
      },
    );
  }

  Widget _buildEmojiBar() {
    return Container(
      height: 44,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _quickEmojis.length,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (context, i) {
          final emoji = _quickEmojis[i];
          return InkWell(
            onTap: () {
              _focusNode.unfocus(); // منع ظهور الكيبورد عند اختيار إيموجي
              final text = _messageController.text;
              final selection = _messageController.selection;
              if (selection.isValid && selection.start >= 0) {
                final newText =
                    text.replaceRange(selection.start, selection.end, emoji);
                _messageController.value = TextEditingValue(
                  text: newText,
                  selection: TextSelection.collapsed(
                      offset: selection.start + emoji.length),
                );
              } else {
                _messageController.text += emoji;
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInputBar(String myAccount, String myName) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.sentiment_satisfied_alt_rounded,
                        color: StarTheme.textMuted,
                        size: 24,
                      ),
                      tooltip: 'إيموجي',
                      onPressed: () {
                        _focusNode.unfocus(); // إخفاء لوحة المفاتيح عند فتح الإيموجي
                        setState(() => _showEmojiBar = !_showEmojiBar);
                      },
                    ),

                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        focusNode: _focusNode,
                        autofocus: false, // لا تظهر لوحة المفاتيح إلا عند الضغط المباشر
                        textInputAction: TextInputAction.send,
                        maxLines: 4,
                        minLines: 1,
                        style: StarTheme.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textDark,
                        ),
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالة',
                          hintStyle: StarTheme.font(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: StarTheme.textMuted,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onSubmitted: (val) => _handleSend(myAccount, myName),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: StarTheme.cardGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: StarTheme.primaryBerry.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _handleSend(myAccount, myName),
                  child: const Center(
                    child: Icon(
                      Icons.send_rounded,
                      textDirection: TextDirection.rtl, // سهم متجه لليسار
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSend(String myAccount, String myName) {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _sendMessage(text, myAccount, myName);
  }
}

class _WhatsAppBubbleSlideAnimation extends StatefulWidget {
  final Widget child;

  const _WhatsAppBubbleSlideAnimation({
    super.key,
    required this.child,
  });

  @override
  State<_WhatsAppBubbleSlideAnimation> createState() =>
      _WhatsAppBubbleSlideAnimationState();
}

class _WhatsAppBubbleSlideAnimationState
    extends State<_WhatsAppBubbleSlideAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0.0, 0.4), // تصعد الرسالة من الأسفل بسلاسة
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: widget.child,
      ),
    );
  }
}
