
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:dr_amigo/components/meu_textfield.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:path/path.dart';

// class Conta extends StatefulWidget {
//   const Conta({super.key});

//   @override
//   State<Conta> createState() => _ContaState();
// }

// class _ContaState extends State<Conta> {
//   final currentUser = FirebaseAuth.instance.currentUser!;

//   // editar butao
//   Future<void> ediField(String field) async {}
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text("Conas"),
//         backgroundColor: Colors.grey[900],
//       ),
//       body: StreamBuilder<DocumentSnapshot>(
//         stream: FirebaseFirestore.instance
//             .collection("Paciente")
//             .doc(currentUser.email)
//             .snapshots(),
//         builder: (context, snapshot) {
//           if (snapshot.hasData && snapshot.data!.exists) {
//             //get user data
//             final UserData = snapshot.data!.data() as Map<String, dynamic>;
//             return ListView(
//               children: [
//                 const SizedBox(height: 50),
//                 //profile pic
//                 Icon(
//                   Icons.person_2,
//                   size: 72,
//                 ),

//                 const SizedBox(height: 50),
//                 //User email
//                 Text(
//                   currentUser.email!,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(color: Colors.grey[700]),
//                 ),

//                 const SizedBox(height: 50),
//                 //User Details
//                 Padding(
//                   padding: const EdgeInsets.only(left: 25.0),
//                   child: Text(
//                     "My Details",
//                     style: TextStyle(color: Colors.grey[600]),
//                   ),
//                 ),
//                 const SizedBox(height: 50),
//                 //Username
//                 MeuBox(
//                     text: UserData["Username"], // Acesse o campo "Username" aqui
//                     sectionName: "Username",
//                     onPressed: () => ediField("Username")),

//                 const SizedBox(height: 50),
//                 //Bio
//                 MeuBox(
//                     text: UserData["Bio"], // Acesse o campo "Bio" aqui
//                     sectionName: "Bio",
//                     onPressed: () => ediField("Bio")),

//                 const SizedBox(height: 50),
//                 //User Posts
//                 Padding(
//                   padding: const EdgeInsets.only(left: 25.0),
//                   child: Text(
//                     "Meus Posts",
//                     style: TextStyle(color: Colors.grey[600]),
//                   ),
//                 ),
//               ],
//             );
//           } else {
//             return Center(
//               child: Text("Error" + snapshot.error.toString()),
//             );
//           }
//         },
//       ),
//     );
//   }
// }
