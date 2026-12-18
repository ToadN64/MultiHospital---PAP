import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String email;
  String fn;
  String ln;
  DateTime DN;
  String Nif;
  String Username;
  String Bio;
  String Pfp;
  String coverImage;

  UserModel(
      {
      required this.email,
      required this.fn,
      required this.ln,
      required this.DN,
      required this.Nif,
      required this.Username,
      required this.Bio,
      required this.Pfp,
      required this.coverImage});

  factory UserModel.fromDoc(DocumentSnapshot doc) {
    return UserModel(
      email: doc.id,
      fn: doc["Primeiro Nome"],
      ln: doc["Ultimo Nome"],
      DN: (doc["Data Nascimento"] as Timestamp).toDate(), 
      Nif: doc["Nif"],
      Username: doc["Username"],
      Bio: doc["Bio"],
      Pfp: doc["Pfp"],
      coverImage: doc["CoverImg"], 
    );
  }

  static Future<UserModel> getUserModel(String email) async {
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Paciente')
        .where('Email', isEqualTo: email)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      DocumentSnapshot doc = querySnapshot.docs.first;
      if (doc.id == email) {
        return UserModel.fromDoc(doc);
      } else {
        throw Exception('O ID do documento não corresponde ao email');
      }
    } else {
      throw Exception('Nenhum documento encontrado com esse email');
    }
  }
}

