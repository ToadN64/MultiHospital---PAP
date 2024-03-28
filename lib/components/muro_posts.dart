import 'package:flutter/material.dart';

class MuroPost extends StatelessWidget {
  final String message;
  final String usernome;
  // final String time;
  const MuroPost({
    super.key,
    required this.message,
    required this.usernome,
    // required this.time,
    });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.only(top: 25, left: 25, right: 25),
      padding: EdgeInsets.all(25),
      child: Row(
        children: [
          //Foto de perfil
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[400]),
            padding: EdgeInsets.all(10),
            child: Icon(Icons.person, color: Colors.white)
          ),
          const SizedBox(width: 20),

          //Post e user
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(usernome,style: TextStyle(color: Colors.grey[500]),),
              Text(message)
            ],
          ),
        ],
      ),
    );
  }
}
