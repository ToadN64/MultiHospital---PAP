import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class ChatProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot>? _messagesSubscription;
  List<DocumentSnapshot> _messages = [];
  bool _loadingMessages = true;
  bool _isSendingMessage = false;
  bool _isAtBottom = true;
  String? roomId;

  List<DocumentSnapshot> get messages => _messages;
  bool get loadingMessages => _loadingMessages;
  bool get isSendingMessage => _isSendingMessage;
  bool get isAtBottom => _isAtBottom;

  void initialize(String newRoomId) {
    if (roomId == newRoomId && _messagesSubscription != null) return;
    roomId = newRoomId;
    _loadMessages(newRoomId);
  }

  Future<void> _loadMessages(String targetRoomId) async {
    await _messagesSubscription?.cancel();
    _loadingMessages = true;
    notifyListeners();

    try {
      final messagesSnapshot = await _firestore
          .collection('Chat')
          .doc(targetRoomId)
          .collection('Messages')
          .orderBy('timestamp')
          .get();

      _messages = messagesSnapshot.docs;
    } catch (e) {
      debugPrint('Erro ao carregar mensagens: $e');
      _messages = [];
    }

    _loadingMessages = false;
    notifyListeners();

    _messagesSubscription = _firestore
        .collection('Chat')
        .doc(targetRoomId)
        .collection('Messages')
        .orderBy('timestamp')
        .snapshots()
        .listen((snapshot) {
      _messages = snapshot.docs;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Erro na subscrição de mensagens: $error');
    });
  }

  Future<void> sendMessage(String content, String type) async {
    final User? currentUser = _auth.currentUser;
    final String? activeRoomId = roomId;
    final String trimmed = content.trim();

    if (currentUser == null ||
        currentUser.email == null ||
        activeRoomId == null ||
        trimmed.isEmpty ||
        trimmed.length > 4000) {
      return;
    }

    final messageId = const Uuid().v4();
    await _firestore
        .collection('Chat')
        .doc(activeRoomId)
        .collection('Messages')
        .doc(messageId)
        .set({
      'content': trimmed,
      'type': type,
      'sender': currentUser.email!,
      'timestamp': FieldValue.serverTimestamp(),
      'reactions': [],
    });

    _isAtBottom = true;
    notifyListeners();
  }

  void updateScrollPosition(bool isAtBottom) {
    _isAtBottom = isAtBottom;
    notifyListeners();
  }

  void setSendingMessage(bool isSending) {
    _isSendingMessage = isSending;
    notifyListeners();
  }

  Future<void> handleReaction(String messageId, String reaction) async {
    final User? currentUser = _auth.currentUser;
    final String? activeRoomId = roomId;
    if (currentUser == null || currentUser.email == null || activeRoomId == null) {
      return;
    }

    final messageDoc = _firestore
        .collection('Chat')
        .doc(activeRoomId)
        .collection('Messages')
        .doc(messageId);
    await messageDoc.update({
      'reactions': FieldValue.arrayUnion([
        {'user': currentUser.email!, 'reaction': reaction}
      ])
    });
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    super.dispose();
  }
}
