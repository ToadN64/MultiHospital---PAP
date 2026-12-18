import 'package:dr_amigo/Pages/tabs/ChatBody.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_state.dart';

class ChatPage extends ConsumerWidget {
  final String roomId;

  ChatPage({required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatState = ref.read(chatProvider.notifier);
      chatState.initialize(roomId);
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('Chat'),
        backgroundColor: Colors.blue,
      ),
      body: ChatBody(),
    );
  }
}
