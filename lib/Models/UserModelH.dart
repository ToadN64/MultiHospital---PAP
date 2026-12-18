import 'package:cloud_firestore/cloud_firestore.dart';

class HospitalModel {
  String email;
  String nome;
  String numeroTelemovel;
  String nif;
  String localidade;
  String tipoEstabelecimento;
  String fotoPerfil;
  List<String> medicosAssociados;

  HospitalModel({
    required this.email,
    required this.nome,
    required this.numeroTelemovel,
    required this.nif,
    required this.localidade,
    required this.tipoEstabelecimento,
    required this.fotoPerfil,
    required this.medicosAssociados,
  });

  factory HospitalModel.fromDoc(DocumentSnapshot doc) {
    return HospitalModel(
      email: doc['Email'] ?? '',
      nome: doc['Nome'] ?? '',
      numeroTelemovel: doc['Numero Telemovel'] ?? '',
      nif: doc['Nif'] ?? '',
      localidade: doc['Localidade'] ?? '',
      tipoEstabelecimento: doc['Tipo de Estabelecimento'] ?? '',
      fotoPerfil: doc['Foto Perfil'] ?? '',
      medicosAssociados: List<String>.from(doc['Medicos Associados'] ?? []),
    );
  }

  static Future<HospitalModel> getHospitalModel(String email) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(email)
          .get();

      if (doc.exists) {
        return HospitalModel.fromDoc(doc);
      } else {
        throw Exception('Nenhum documento encontrado com esse email');
      }
    } catch (e) {
      throw Exception('Erro ao buscar detalhes do hospital: $e');
    }
  }
}

