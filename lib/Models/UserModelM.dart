import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String email;
  List<String> cargos;
  String cartaOrdem;
  DateTime dataNascimento;
  String nif;
  String nomeProfissional;
  String emailPessoal;
  String localidade;
  String numeroTelemovel;
  String? Pfp;
  List<String> documentUrls;

  UserModel({
    required this.email,
    required this.cargos,
    required this.cartaOrdem,
    required this.dataNascimento,
    required this.nif,
    required this.nomeProfissional,
    required this.emailPessoal,
    required this.localidade,
    required this.numeroTelemovel,
    this.Pfp,
    required this.documentUrls,
  });

  factory UserModel.fromDoc(DocumentSnapshot doc) {
    return UserModel(
      email: doc['Email'] ?? '',
      cargos: List<String>.from(doc['Cargos'] ?? []),
      cartaOrdem: doc['CartaOrdem'] ?? '',
      dataNascimento: (doc['DataNascimento'] as Timestamp?)?.toDate() ?? DateTime.now(),
      nif: doc['Nif'] ?? '',
      nomeProfissional: doc['NomeProfissional'] ?? '',
      emailPessoal: doc['EmailPessoal'] ?? '',
      localidade: doc['Localidade'] ?? '',
      numeroTelemovel: doc['NumeroTelemovel'] ?? '',
      Pfp: doc['Pfp'] ?? '',
      documentUrls: List<String>.from(doc['DocumentUrls'] ?? []),
    );
  }

  static Future<UserModel> getUserModel(String email) async {
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection('Medico')
        .where('Email', isEqualTo: email)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      DocumentSnapshot doc = querySnapshot.docs.first;
      return UserModel.fromDoc(doc);
    } else {
      throw Exception('Nenhum documento encontrado com esse email');
    }
  }
}
