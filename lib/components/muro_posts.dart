import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/components/like_but.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MuroPost extends StatefulWidget {
  final String message;
  final String usernome;
  final String PostId;
  final List<String> likes;

  const MuroPost({
    Key? key,
    required this.message,
    required this.usernome,
    required this.PostId,
    required this.likes,
  }) : super(key: key);

  @override
  State<MuroPost> createState() => _MuroPostState();
}

class _MuroPostState extends State<MuroPost> {
  //user
  final User = FirebaseAuth.instance.currentUser!;
  //like
  bool isLiked = false;

  @override
  void initState() {
    super.initState();
    isLiked = widget.likes.contains(User.email);
  }

  //Ativar o like
  void toggleLike() {
    setState(() {
      isLiked = !isLiked;
    });
    //Accesso a Base de Dados
    DocumentReference postsRef =
        FirebaseFirestore.instance.collection('Posts').doc(widget.PostId);
    if (isLiked) {
      //Se o post tiver like, adicionar o email do user para os likes
      postsRef.update({
        "Likes": FieldValue.arrayUnion([User.email])
      });
    } else {
      //Se não deixar de ter like, o user é removidos dos fields dos "Likes"
      postsRef.update({
        "Likes": FieldValue.arrayRemove([User.email])
      });
    }
  }

  //TODO: Fazer o Perfil do Utilizador, comentarios, apagar os posts e tbm fazer o wrap quando um limite de caracteres for demasiado longo
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.only(top: 25, left: 25, right: 25),
      padding: EdgeInsets.all(25),
      child: Row(
        children: [
          //Foto de perfil
          // Container(
          //   decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[400]),
          //   padding: EdgeInsets.all(10),
          //   child: Icon(Icons.person, color: Colors.white)
          // ),
          //Likes
          Column(
            children: [
              //Like Button
              LikeButao(isLiked: isLiked, onTap: toggleLike),
              const SizedBox(height: 5),
              //Like Count
              Text(widget.likes.length.toString(),
              style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(width: 20),

          //Post e user
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.usernome,
                style: TextStyle(color: Colors.grey[500]),
              ),
              ..._splitIntoLines(widget.message, 5).map((line) => Text(line)).toList(),
            ],
          ),
        ],
      ),
    );
  }

List<String> _splitIntoLines(String text, int wordsPerLine) {
  List<String> words = text.split(' ');
  List<String> lines = <String>[];
  for (var i = 0; i < words.length; i += wordsPerLine) {
    int end = (i + wordsPerLine < words.length) ? i + wordsPerLine : words.length;
    lines.add(words.sublist(i, end).join(' '));
  }
  return lines;
}

}

