import 'package:dr_amigo/Constants/Constants.dart';
import 'package:dr_amigo/Models/UserModel.dart';
import 'package:dr_amigo/Pages/auth/DatabaseService.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/number_symbols.dart';
import '../Conta.dart'; // Certifique-se de importar o arquivo Conta.dart

class Defi extends StatefulWidget {
  final String currentUserEmail;
  final String visitedUserEmail;

  const Defi(
      {Key? key, required this.currentUserEmail, required this.visitedUserEmail})
      : super(key: key);

  @override
  _DefiState createState() => _DefiState();
}

class _DefiState extends State<Defi> {
  int _followersCount = 0;
  int _FollowingCount = 0;

  getFollowersCount() async {
    int followersCount =
        await DatabaseServices.followersNum(widget.visitedUserEmail);
    if (mounted) {
      setState(() {
        _followersCount = followersCount;
      });
    }
  }

  getFollowingCount() async {
    int followingCount =
        await DatabaseServices.followingNum(widget.visitedUserEmail);
    if (mounted) {
      setState(() {
        _FollowingCount = followingCount;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    getFollowersCount();
    getFollowingCount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
        body: FutureBuilder(
          future: usersRef.doc(widget.visitedUserEmail).get(),
          builder: (BuildContext context, AsyncSnapshot snapshot) {
            if (!snapshot.hasData) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(KtweeterColor),
                ),
              );
            }
            UserModel userModel = UserModel.fromDoc(snapshot.data);
            return ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            children: [
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: KtweeterColor,
                  image: userModel.coverImage.isEmpty
                  ?null:DecorationImage(fit: BoxFit.cover,
                  image: NetworkImage(userModel.coverImage),
                  
                  ),
                ),
              )
            ],
            );
          },
        ));
  }
}

