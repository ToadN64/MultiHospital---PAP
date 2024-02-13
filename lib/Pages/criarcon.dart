import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:flutter/material.dart';
import 'package:dr_amigo/components/meu_dateTime.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:dr_amigo/Pages/nomeeavatar.dart';

class PagiCria extends StatefulWidget {
  final VoidCallback showPagiLogin;

  const PagiCria({Key? key, required this.showPagiLogin}) : super(key: key);
  //Falta agora enviar os dados ao FireStore
  @override
  State<PagiCria> createState() => _PagiCriaState();
}

class _PagiCriaState extends State<PagiCria> {
  final emailcontroler = TextEditingController();
  // final nifcontroler = TextEditingController();
  final passwordcontroler = TextEditingController();
  final confirmpasswordcontroler = TextEditingController();
  final primeironomecontroler = TextEditingController();
  final ultimonomecontroler = TextEditingController();
  final nifcontroler = TextEditingController();
  final datanascicontroler = TextEditingController();

  @override
  void dispose() {
    emailcontroler.dispose();
    passwordcontroler.dispose();
    confirmpasswordcontroler.dispose();
    primeironomecontroler.dispose();
    ultimonomecontroler.dispose();
    nifcontroler.dispose();
    datanascicontroler.dispose();
    super.dispose();
  }

  Future iniciarS() async {
    if (PasswordConfirmed() == true) {
      //Criar Utilizador
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailcontroler.text.trim(),
        password: passwordcontroler.text.trim(),
      );
      //Adicionar Informações ao User
      try {
        // List<String> dateParts = datanascicontroler.text.trim().split('/');
        // String formattedDate = '${dateParts[2]}-${dateParts[1]}-${dateParts[0]}';
        DateTime parsedDate = DateTime.parse(datanascicontroler.text);
        AddInfoUser(
          primeironomecontroler.text.trim(),
          ultimonomecontroler.text.trim(),
          parsedDate,
          nifcontroler.text.trim(), 
          emailcontroler.text.trim(),
        );
      } catch (e) {
        print("Formato de data inválido");
      }
    } else {
      print("Palavra-passe não é igual");
    }
  }

  Future AddInfoUser(String primeinome, String ultinome, DateTime datanasci, String nif, String email) async {
    await FirebaseFirestore.instance.collection("Paciente").add({
      "Primeiro Nome": primeinome,
      "Ultimo Nome": ultinome,
      "Data Nascimento": datanasci,
      "Nif": nif,
      "Email": email,
    });
  }

  bool PasswordConfirmed() {
    if (passwordcontroler.text.trim() == confirmpasswordcontroler.text.trim()) {
      return true;
    } else {
      return false;
    }
  }
@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[300],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 50),
                //Logo
                // const Image(
                //   image: AssetImage('assets/images/ami.png'),
                //   width: 100,
                //   height: 100,
                // ),
                //Olá De novo
                const SizedBox(height: 50),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text("Bem-Vindo!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      )),
                ),
                //Email textfield
                MeuTextField(
                  controller: emailcontroler,
                  pedido: "Email",
                  Textesconde: false,
                ),
                //Nif textfield
                const SizedBox(height: 10),
                MeuTextFieldNumerico(
                  controller: nifcontroler,
                ),
                //Primeiro Nome
                const SizedBox(height: 10),
                MeuTextField(
                  controller: primeironomecontroler,
                  pedido: "Primeiro Nome",
                  Textesconde: false,
                ),
                //Ultimo Nome
                const SizedBox(height: 10),
                MeuTextField(
                  controller: ultimonomecontroler,
                  pedido: "Ultimo Nome",
                  Textesconde: false,
                ),
                //Data de Nascimento
                const SizedBox(height: 10),
                Meu_DateTimePick(
                  controler: datanascicontroler,
                  pedido: "Data de Nascimento",
                ),
                //Password
                const SizedBox(height: 10),
                MeuTextField(
                  controller: passwordcontroler,
                  pedido: "Password",
                  Textesconde: true,
                ),
                //Confirmar a Password
                const SizedBox(height: 10),
                MeuTextField(
                  controller: confirmpasswordcontroler,
                  pedido: "Confirma a Password",
                  Textesconde: true,
                ),
                //butão de iniciar sessao
                const SizedBox(height: 25),
                MeuButao2(
                  onTap: iniciarS,
                  textoBotao: "Criar Conta",
                  emailController: emailcontroler,
                  passwordController: passwordcontroler,
                  confirmpasscontrol: confirmpasswordcontroler,
                  nifcontrol: nifcontroler,
                  primeironomecontrol: primeironomecontroler,
                  ultimonomecontrol: ultimonomecontroler,
                  datanascicontrol: datanascicontroler,
                ),
                //não usa Dr.Amigo? Inscreve!
                const SizedBox(height: 50),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Já está inscrito? ",
                      style: TextStyle(color: Colors.white),
                    ),
                    GestureDetector(
                      onTap: widget.showPagiLogin,
                      child: Text(
                        "Inicia Sessão",
                        style: TextStyle(
                            color: Color.fromARGB(255, 255, 255, 255),
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

}

// class _PagiCriaState extends State<PagiCria> {
//   final emailcontroler = TextEditingController();
//   final NomeControler = TextEditingController();
//   final nifcontroler = TextEditingController();
//   final passwordcontroler = TextEditingController();
//   String _uid = '';

//   @override
//   void dispose() {
//     emailcontroler.dispose();
//     NomeControler.dispose();
//     nifcontroler.dispose();
//     passwordcontroler.dispose();
//     super.dispose();
//   }

//CriarConta
// Future<String?> CriarC(BuildContext context) async {
//   try {
//     String selectedDate =
//         Meu_DateTimePick(pedido: "Data de Nascimento").getSelectedDate();
//     UserCredential userCredential =
//         await FirebaseAuth.instance.createUserWithEmailAndPassword(
//       email: emailcontroler.text,
//       password: passwordcontroler.text,
//     );

//     if (userCredential.user != null) {
//       await FirebaseFirestore.instance
//           .collection('Paciente')
//           .doc(userCredential.user!.uid)
//           .set({
//         'EmailPaci': emailcontroler.text,
//         'DataNasciP': selectedDate,
//         'NIFP': nifcontroler.text, // Use the text value directly
//         'PassP': passwordcontroler.text,
//       });

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Dados enviados com sucesso!'),
//         ),
//       );

//       return userCredential.user!.uid;
//     }
//   } on FirebaseAuthException catch (e) {
//     if (e.code == 'weak-password') {
//       print('The password provided is too weak.');
//     } else if (e.code == 'email-already-in-use') {
//       print('The account already exists for that email.');
//     }
//   } catch (e) {
//     print(e);
//   }

//   return null;
// }

// @override
// Widget build(BuildContext context) {
//   return Scaffold(
//     backgroundColor: const Color.fromARGB(255, 255, 255, 255),
//     body: SafeArea(
//       child: Center(
//         child: SingleChildScrollView(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const SizedBox(height: 50),
//               //Logo
//               const Image(
//                 image: AssetImage('assets/images/ami.png'),
//                 width: 100,
//                 height: 100,
//               ),

//               const SizedBox(height: 50),
//               //Olá
//               const Padding(
//                 padding: EdgeInsets.symmetric(vertical: 8.0),
//                 child: Text("Bem-Vindo!",
//                     style: TextStyle(
//                       color: Colors.black,
//                       fontSize: 16,
//                     )),
//               ),
//               //Email textfield
//               MeuTextField(
//                 controller: emailcontroler,
//                 pedido: "Email",
//                 Textesconde: false,
//               ),
//               const SizedBox(height: 10),
//               //Nif textfield
//               const MeuTextFieldNumerico(),
//               const SizedBox(height: 10),
//               //Password
//               MeuTextField(
//                 controller: passwordcontroler,
//                 pedido: "Password",
//                 Textesconde: true,
//               ),
//               const SizedBox(height: 10),
//               //Data de Nascimento
//               const Meu_DateTimePick(
//                 pedido: "Data de Nascimento",
//               ),
//               const SizedBox(height: 10),
//               const SizedBox(height: 25),
//               //butão de iniciar sessao
//               // MeuButao(
//               //   onTap: () async {
//               //     String? uid = await CriarC(context);
//               //     if (uid != null) {
//               //       setState(() {
//               //         _uid = uid;
//               //       });
//               //       Navigator.push(
//               //         context,
//               //         MaterialPageRoute(
//               //             builder: (context) => NomeEAvatar(uid: _uid)),
//               //       );
//               //     }
//               //   },
//               //   textoBotao: "Criar Conta",
//               // ),
//               const SizedBox(height: 50),
//               //não usa Dr.Amigo? Inscreve!
//               const Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     "Já está inscrito?",
//                     style: TextStyle(color: Colors.black),
//                   ),
//                   SizedBox(width: 4),
//                   Text(
//                     "Inicia a tua sessão!",
//                     style: TextStyle(
//                         color: Color.fromARGB(255, 0, 0, 0),
//                         fontWeight: FontWeight.bold),
//                   ),
//                 ],
//               )
//             ],
//           ),
//         ),
//       ),
//     ),
//   );
// }

// import 'package:flutter/material.dart';

// class PagiCria extends StatefulWidget {
//   const PagiCria({Key? key}) : super(key: key);
//   @override
//   State<PagiCria> createState() => _PagiCriaState();
// }

// class _PagiCriaState extends State<PagiCria> {
//   bool showLoginPage = true;

//   @override
//   Widget build(BuildContext){
//     if(showLoginPage)
//     {
//       return PagiLogin(show)
//     }
//   }
// }
