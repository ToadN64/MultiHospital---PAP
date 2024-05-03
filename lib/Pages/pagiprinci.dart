import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/Pages/tabs/Defi.dart';
import 'package:dr_amigo/Pages/tabs/Multi.dart';
import 'package:dr_amigo/Pages/tabs/Social.dart';
import 'package:dr_amigo/Pages/tabs/home.dart';
import 'package:dr_amigo/leituradados/obter_nome_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
// import 'package:audioplayers/audioplayers.dart';

class Homepage extends StatefulWidget {
  const Homepage({Key? key}) : super(key: key);

  @override
  _HomepageState createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold();
  }
}

// class _MyHomePageState extends State<Homepage> {
//   final user = FirebaseAuth.instance.currentUser!;
//   int _currentIndex = 0;
//   List<Widget> _pages = [];

//   // AudioPlayer audioPlayer = AudioPlayer();

//   //Documentar ID's
//   List<String> docuIDs = [];

//   // ter docuID's
//   Future getDocId() async {
//     await FirebaseFirestore.instance.collection("Paciente").get().then(
//           (snapshot) => snapshot.docs.forEach((documento) {
//             print(documento.reference);
//             docuIDs.add(documento.reference.id);
//           }),
//         );
//   }

// // void playMusic() async {
// //   await audioPlayer.setVolume(0.6);
// //   await audioPlayer.setReleaseMode(ReleaseMode.LOOP);

// //   int result = await audioPlayer.play('assets/audio/miiverse.mp3');
// //   if (result == 1) {
// //     // sucesso!
// //   } else {
// //     print('Erro ao tocar música');
// //   }
// // }

//   @override
//   void initState() {
//     super.initState();
//     _pages = [
//       UserHome(),
//       SocialH(),
//       MultiH(),
//       Defi(
//           currentUserId: widget.currentUserId,
//           visitedUserId: widget.currentUserId),
//     ];
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: _pages[_currentIndex],
//       bottomNavigationBar: Container(
//         color: Colors.lightBlue,
//         child: Padding(
//           padding: const EdgeInsets.symmetric(
//             horizontal: 15.0,
//             vertical: 20,
//           ),
//           child: GNav(
//             selectedIndex:
//                 _currentIndex, // Use selectedIndex instead of currentIndex
//             onTabChange: (index) {
//               setState(() {
//                 _currentIndex =
//                     index; // Update the current index when a tab is clicked
//               });
//               print(index);
//             },
//             backgroundColor: Colors.lightBlue,
//             color: Colors.white,
//             activeColor: Colors.white,
//             tabBackgroundColor: Color.fromARGB(255, 0, 130, 252),
//             gap: 8,
//             padding: EdgeInsets.all(16),

//             tabs: const [
//               GButton(
//                 icon: Icons.home_rounded,
//                 text: "Home",
//               ),
//               GButton(
//                 icon: Icons.chat_bubble_rounded,
//                 text: "Social",
//               ),
//               GButton(
//                 icon: Icons.local_hospital_rounded,
//                 text: "MultiHospital",
//               ),
//               GButton(
//                 icon: Icons.settings,
//                 text: "Definições",
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// Widget _buildIcon(IconData iconData, String text, int index) {
//   return CircleAvatar(
//     radius: 30,
//     backgroundColor: _selectedIndex == index ? Colors.white : Colors.transparent,
//     child: Icon(iconData, color: _selectedIndex == index ? Colors.blue : Colors.white),
//   );
// }
//mainAxisAlignment: MainAxisAlignment.center,
//children: [
// Text("Iniciado a Sessão como: " + user.email!),
// MaterialButton(
//   onPressed: () {
//     FirebaseAuth.instance.signOut();
//   },
//   color: Colors.blue,
//   child: Text("Sair Sessão"),
// ),
//Listagem de Nome
// Expanded(
//   child: FutureBuilder(
//     future: getDocId(),
//     builder: (context, snapshot) {
//       if (snapshot.connectionState == ConnectionState.waiting) {
//         return const Image(
//           image: AssetImage('assets/images/ami.png'),
//           width: 100,
//           height: 100,
//         );
//       } else if (snapshot.hasError) {
//         return Text('Error: ${snapshot.error}');
//       } else {
//         return ListView.builder(
//           itemCount: docuIDs.length,
//           itemBuilder: (context, index) {
//             return ListTile(
//               title: TerNomeUser(documentId: docuIDs[index]),
//             );
//           },
//         );
//       }
//     },
//   ),
// )
//],
