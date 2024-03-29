import 'package:dr_amigo/components/like_but.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MuroPost extends StatefulWidget {
  final String message;
  final String usernome;
  final String PostId;
  final List<String> likes;
  // final String time;
  const MuroPost({
    super.key,
    required this.message,
    required this.usernome,
    required this.PostId,
    required this.likes,
  });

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
//TODO: Terminar os likes (4:08)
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
              LikeButao(isLiked: false, onTap: () {}),
              //Like Count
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
              Text(widget.message)
            ],
          ),
        ],
      ),
    );
  }
}
