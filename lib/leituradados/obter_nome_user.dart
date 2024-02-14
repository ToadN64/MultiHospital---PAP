import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TerNomeUser extends StatelessWidget {
  final String documentId;
  TerNomeUser({required this.documentId});
  @override
  Widget build(BuildContext context) {
    //Ter a Tabela
    CollectionReference users =
        FirebaseFirestore.instance.collection("Paciente");

    return FutureBuilder<DocumentSnapshot>(
      future:
          users.doc(documentId).get(), // Você precisa fornecer seu Future aqui
      builder: ((context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
            Map<String, dynamic> data =
            snapshot.data!.data() as Map<String, dynamic>;
          return Text("Primeiro Nome: ${data['Primeiro Nome']}");
        } else{
          return Text(
              'Erro: ${snapshot.error}'); // Mostrar mensagem de erro se algo der errado
        } 
      }),
    );
  }
}
