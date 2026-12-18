import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/Pages/tabs/Defi.dart';
import 'package:dr_amigo/Pages/tabs/DefiH.dart';
import 'package:dr_amigo/Pages/tabs/DefiM.dart';
import 'package:dr_amigo/Pages/tabs/HomeH.dart';
import 'package:dr_amigo/Pages/tabs/HomeM.dart';
import 'package:dr_amigo/Pages/tabs/Multi.dart';
import 'package:dr_amigo/Pages/tabs/Social.dart';
import 'package:dr_amigo/Pages/tabs/home.dart';
import 'package:dr_amigo/Pages/tabs/homeA.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

class Homepage extends StatefulWidget {
  final String currentUserEmail;

  const Homepage({Key? key, required this.currentUserEmail}) : super(key: key);

  @override
  _HomepageState createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final user = FirebaseAuth.instance.currentUser!;
  int _currentIndex = 0;
  List<Widget> _pages = [];
  List<GButton> _tabs = [];
  String userType = '';

  @override
  void initState() {
    super.initState();
    determineUserType();
  }

  Future<void> determineUserType() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('Paciente').doc(widget.currentUserEmail).get();
      if (doc.exists) {
        setState(() {
          userType = 'P';
          _pages = [
            UserHome(email: widget.currentUserEmail),
            Defi(currentUserEmail: widget.currentUserEmail, visitedUserEmail: widget.currentUserEmail),
          ];
          _tabs = [
            GButton(
              icon: Icons.home_rounded,
              text: "Página Inicial",
            ),
            GButton(
              icon: Icons.settings,
              text: "Definições",
            ),
          ];
        });
        return;
      }
      
      doc = await FirebaseFirestore.instance.collection('Medico').doc(widget.currentUserEmail).get();
      if (doc.exists) {
        setState(() {
          userType = 'M';
          _pages = [
            HomeM(email: widget.currentUserEmail),
            DefiM(email: widget.currentUserEmail),
          ];
          _tabs = [
            GButton(
              icon: Icons.home_rounded,
              text: "Página Inicial",
            ),
            GButton(
              icon: Icons.settings,
              text: "Definições",
            ),
          ];
        });
        return;
      }

      doc = await FirebaseFirestore.instance.collection('Admin').doc(widget.currentUserEmail).get();
      if (doc.exists) {
        if (!mounted) return;
        final bool verified = await SecurityUtils.confirmAdminPassword(
          context,
          title: 'Verificação de Administrador',
          subtitle: 'Confirme a sua palavra-passe para aceder ao painel de administração.',
        );
        if (!verified) {
          await FirebaseAuth.instance.signOut();
          return;
        }
        if (!mounted) return;
        setState(() {
          userType = 'A';
          _pages = [
            HomeA(email: widget.currentUserEmail),
          ];
          _tabs = [
            GButton(
              icon: Icons.home_rounded,
              text: "Página Inicial",
            ),
          ];
        });
        return;
      }

      doc = await FirebaseFirestore.instance.collection('Hospital').doc(widget.currentUserEmail).get();
      if (doc.exists) {
        setState(() {
          userType = 'H';
          _pages = [
            HomeH(email: widget.currentUserEmail),
            DefiH(currentUserEmail: widget.currentUserEmail, visitedHospitalEmail: widget.currentUserEmail),
          ];
          _tabs = [
            GButton(
              icon: Icons.home_rounded,
              text: "Página Inicial",
            ),
            GButton(
              icon: Icons.settings,
              text: "Definições",
            ),
          ];
        });
        return;
      }
    } catch (e) {
      debugPrint('Error determining user type: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages.isNotEmpty ? _pages[_currentIndex] : Center(child: CircularProgressIndicator()),
      bottomNavigationBar: Container(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 20),
          child: GNav(
            selectedIndex: _currentIndex,
            onTabChange: (index) {
              setState(() {
                _currentIndex = index;
              });
              print(index);
            },
            backgroundColor: Colors.white,
            color: Color.fromARGB(255, 0, 0, 0),
            activeColor: Color.fromARGB(255, 0, 130, 252),
            tabBackgroundColor: Colors.white,
            gap: 8,
            padding: EdgeInsets.all(16),
            tabs: _tabs,
          ),
        ),
      ),
    );
  }
}





// Widget _buildIcon(IconData iconData, String text, int index) {
//   return CircleAvatar(
//     radius: 30,
//     backgroundColor: _selectedIndex == index ? Colors.white : Colors.transparent,
//     child: Icon(iconData, color: _selectedIndex == index ? Colors.blue : Colors.white),
//   );
// }
// mainAxisAlignment: MainAxisAlignment.center,
// children: [
// Text("Iniciado a Sessão como: " + user.email!),
// MaterialButton(
//   onPressed: () {
//     FirebaseAuth.instance.signOut();
//   },
//   color: Colors.blue,
//   child: Text("Sair Sessão"),
// ),
// Listagem de Nome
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
// ],
