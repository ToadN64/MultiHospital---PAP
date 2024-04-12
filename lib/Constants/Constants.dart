import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

const Color KtweeterColor = Color(0xff00acee);

final _FireStore = FirebaseFirestore.instance;

final usersRef = _FireStore.collection("Paciente");

final followersRef = _FireStore.collection("Seguidores");

final followingRef = _FireStore.collection("Following");
