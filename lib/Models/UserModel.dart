import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String id;
  String fn;
  String ln;
  String DN;
  String Nif;
  String email;
  String Username;
  String Bio;
  String Pfp;
  String coverImage;

  UserModel(
      {
      required this.id,
      required this.fn,
      required this.ln,
      required this.DN,
      required this.Nif,
      required this.email,
      required this.Username,
      required this.Bio,
      required this.Pfp,
      required this.coverImage});

  factory UserModel.fromDoc(DocumentSnapshot doc) {
    return UserModel(
      id: doc.id,
      fn: doc["Primeiro Nome"],
      ln: doc["Ultimo Nome"],
      DN: doc["Data Nascimento"],
      Nif: doc["Nif"],
      email: doc["Email"],
      Username: doc["Username"],
      Bio: doc["Bio"],
      Pfp: doc["Pfp"],
      coverImage: doc["coverImg"], // Adicionei este campo
    );
  }
}

