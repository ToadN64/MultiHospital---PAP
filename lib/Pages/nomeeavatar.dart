// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// class NomeEAvatar extends StatefulWidget {
//   final String uid;

//   NomeEAvatar({required this.uid});

//   @override
//   _NomeEAvatarState createState() => _NomeEAvatarState();
// }

// class _NomeEAvatarState extends State<NomeEAvatar> {
//   late Future<DocumentSnapshot> _future;

//   @override
//   void initState() {
//     super.initState();
//     _future =
//         FirebaseFirestore.instance.collection('Paciente').doc(widget.uid).get();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color.fromARGB(255, 255, 255, 255),
//       body: SafeArea(
//         child: SingleChildScrollView(
//           child: Center(
//             child: FutureBuilder<DocumentSnapshot>(
//               future: _future,
//               builder:
//                   (BuildContext context, AsyncSnapshot<DocumentSnapshot> snapshot) {
//                 if (snapshot.connectionState == ConnectionState.done) {
//                   if (snapshot.hasError) {
//                     return Text("Erro: ${snapshot.error}");
//                   }

//                   Map<String, dynamic> data =
//                       snapshot.data!.data() as Map<String, dynamic>;
//                   return Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: <Widget>[
//                       const SizedBox(height: 50),
//                       //Logo
//                       const Image(
//                         image: AssetImage('assets/images/ami.png'),
//                         width: 100,
//                         height: 100,
//                       ),

//                       const SizedBox(height: 50),
//                       //Olá
//                       const Padding(
//                         padding: EdgeInsets.symmetric(vertical: 8.0),
//                         child: Text("Bem-Vindo!",
//                             style: TextStyle(
//                               color: Colors.black,
//                               fontSize: 16,
//                             )),
//                       ),
//                       //Email textfield
//                       TextFormField(
//                         initialValue: 'Email: ${data['EmailPaci']}',
//                         decoration: InputDecoration(
//                           labelText: 'Email',
//                         ),
//                         readOnly: true,
//                       ),
//                       const SizedBox(height: 10),
//                       //NIF textfield
//                       TextFormField(
//                         initialValue: 'NIF: ${data['NIFP']}',
//                         decoration: InputDecoration(
//                           labelText: 'NIF',
//                         ),
//                         readOnly: true,
//                       ),
//                       const SizedBox(height: 10),
//                       //Data de Nascimento
//                       TextFormField(
//                         initialValue: 'Data de Nascimento: ${data['DataNasciP']}',
//                         decoration: InputDecoration(
//                           labelText: 'Data de Nascimento',
//                         ),
//                         readOnly: true,
//                       ),
//                       const SizedBox(height: 25),
//                       //butão de iniciar sessao
//                       const SizedBox(height: 50),
//                       //não usa Dr.Amigo? Inscreve!
//                       const Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Text(
//                             "Já está inscrito?",
//                             style: TextStyle(color: Colors.black),
//                           ),
//                           SizedBox(width: 4),
//                           Text(
//                             "Inicia a tua sessão!",
//                             style: TextStyle(
//                                 color: Color.fromARGB(255, 0, 0, 0),
//                                 fontWeight: FontWeight.bold),
//                           ),
//                         ],
//                       )
//                     ],
//                   );
//                 } else if (snapshot.connectionState == ConnectionState.none) {
//                   return Text('Nenhum dado foi encontrado');
//                 }

//                 return CircularProgressIndicator();
//               },
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

//Aqui vai ser a pagina de Alterar as definições da Conta