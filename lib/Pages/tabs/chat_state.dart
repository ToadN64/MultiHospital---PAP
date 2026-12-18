import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

final chatProvider = ChangeNotifierProvider<ChatState>((ref) => ChatState());

class ChatState extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  List<DocumentSnapshot> _messages = [];
  bool _loadingMessages = true;
  bool _isAtBottom = true;
  late String roomId;
  StreamSubscription? _subscription;

  List<DocumentSnapshot> get messages => _messages;
  bool get loadingMessages => _loadingMessages;
  bool get isAtBottom => _isAtBottom;

  void initialize(String roomId) {
    this.roomId = roomId;
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    _subscription?.cancel();
    _loadingMessages = true;
    notifyListeners();

    final initialSnapshot = await _firestore
        .collection('Chat')
        .doc(roomId)
        .collection('Messages')
        .orderBy('timestamp')
        .get();
    _messages = initialSnapshot.docs;
    _loadingMessages = false;
    notifyListeners();

    _subscription = _firestore
        .collection('Chat')
        .doc(roomId)
        .collection('Messages')
        .orderBy('timestamp')
        .snapshots()
        .listen((snapshot) {
      final newMessages = snapshot.docChanges
          .where((change) => change.type == DocumentChangeType.added)
          .map((change) => change.doc)
          .toList();
      if (newMessages.isNotEmpty) {
        _messages.addAll(newMessages);
        _messages.sort((a, b) => a['timestamp'].compareTo(b['timestamp']));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          notifyListeners();
        });
      }
    }, onError: (error) {
      _loadingMessages = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
      print('Error loading messages: $error');
    });
  }

  Future<void> sendMessage(String content, String type, [String? sender]) async {
    final messageId = Uuid().v4();
    await _firestore
        .collection('Chat')
        .doc(roomId)
        .collection('Messages')
        .doc(messageId)
        .set({
      'content': content,
      'type': type,
      'sender': sender ?? _auth.currentUser!.email!,
      'timestamp': FieldValue.serverTimestamp(),
      'reactions': [],
    });

    _isAtBottom = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  Future<void> handleReaction(String messageId, String reaction) async {
    final messageDoc = _firestore
        .collection('Chat')
        .doc(roomId)
        .collection('Messages')
        .doc(messageId);
    await messageDoc.update({
      'reactions': FieldValue.arrayUnion([
        {'user': _auth.currentUser!.email!, 'reaction': reaction}
      ])
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  void updateScrollPosition(bool isAtBottom) {
    _isAtBottom = isAtBottom;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
