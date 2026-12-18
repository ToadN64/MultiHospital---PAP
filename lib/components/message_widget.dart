import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';

class MessageWidget extends StatelessWidget {
  final Key? key;
  final String messageId;
  final String content;
  final String type;
  final String sender;
  final bool isMe;
  final bool isGoogleGemini;
  final Function(String) onReact;
  final List<dynamic> reactions;

  MessageWidget({
    this.key,
    required this.messageId,
    required this.content,
    required this.type,
    required this.sender,
    required this.isMe,
    required this.isGoogleGemini,
    required this.onReact,
    required this.reactions,
  }) : super(key: key);

  static final Map<String, Map<String, dynamic>> _userCache = {};

  Future<Map<String, dynamic>?> _getUserInfo(String email) async {
    if (_userCache.containsKey(email)) {
      return _userCache[email];
    }

    final pacienteDoc = await FirebaseFirestore.instance.collection('Paciente').doc(email).get();
    if (pacienteDoc.exists) {
      _userCache[email] = pacienteDoc.data()!;
      return pacienteDoc.data();
    }

    final medicoDoc = await FirebaseFirestore.instance.collection('Medico').doc(email).get();
    if (medicoDoc.exists) {
      _userCache[email] = medicoDoc.data()!;
      return medicoDoc.data();
    }

    final hospitalDoc = await FirebaseFirestore.instance.collection('Hospital').doc(email).get();
    if (hospitalDoc.exists) {
      _userCache[email] = hospitalDoc.data()!;
      return hospitalDoc.data();
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: isGoogleGemini
          ? Future.value({'Nome': 'Google Gemini', 'Pfp': 'assets/images/ami.png'})
          : _getUserInfo(sender),
      builder: (context, AsyncSnapshot<Map<String, dynamic>?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return CircularProgressIndicator();
        }

        final userInfo = snapshot.data;
        final userName = isGoogleGemini ? 'Google Gemini' : userInfo?['Primeiro Nome'] ?? userInfo?['Nome'] ?? sender;
        final userProfileImage = isGoogleGemini
            ? 'assets/images/ami.png'
            : userInfo?['Pfp'] ?? userInfo?['Foto Perfil'] ?? 'https://via.placeholder.com/150';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
          child: Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe) CircleAvatar(backgroundImage: NetworkImage(userProfileImage)),
              SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(userName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    SizedBox(height: 4),
                    Container(
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isMe ? Colors.blue[100] : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMessageContent(context),
                          SizedBox(height: 4),
                          _buildReactions(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isMe) CircleAvatar(backgroundImage: NetworkImage(userProfileImage)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageContent(BuildContext context) {
    switch (type) {
      case 'text':
        return Text(content);
      case 'image':
        final Uri? imgUri = Uri.tryParse(content.trim());
        if (imgUri == null || imgUri.scheme.toLowerCase() != 'https') {
          return const Text('Imagem indisponível');
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200, maxHeight: 200),
          child: Image.network(content.trim(), fit: BoxFit.cover),
        );
      case 'video':
        return const Text('Video Placeholder');
      case 'file':
        final String safeDisplay = SecurityUtils.sanitizeFileName(
          content.split('/').last.split('?').first,
          fallback: 'anexo',
        );
        return InkWell(
          onTap: () => SecurityUtils.launchSafeHttpsUrl(context, content),
          child: Row(
            children: [
              const Icon(Icons.attach_file),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ficheiro: $safeDisplay',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      case 'audio':
        return const Text('Audio Placeholder');
      default:
        return Text(content);
    }
  }

  Widget _buildReactions() {
    return Wrap(
      spacing: 4,
      children: reactions.map<Widget>((reaction) {
        final reactionUser = reaction['user'];
        final reactionEmoji = reaction['reaction'];
        return Tooltip(
          message: reactionUser,
          child: Text(reactionEmoji),
        );
      }).toList(),
    );
  }
}
