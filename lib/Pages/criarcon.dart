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

  @override
  void dispose() {
    emailcontroler.dispose();
    passwordcontroler.dispose();
    super.dispose();
  }

Future iniciarS() async {
  try {
    // Cria um novo usuário
    UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: emailcontroler.text.trim(),
      password: passwordcontroler.text.trim(),
    );

    // Verifica se o usuário não é nulo antes de acessar uid
    if (userCredential.user != null) {
      // Adiciona informações do usuário ao Firestore
FirebaseFirestore.instance.collection('Paciente').doc(userCredential.user!.uid).set({
  'email': emailcontroler.text.trim(),
  // Adicione aqui outros campos que você deseja salvar
});

    }
  } on FirebaseAuthException catch (e) {
    if (e.code == 'weak-password') {
      print('A senha fornecida é muito fraca.');
    } else if (e.code == 'email-already-in-use') {
      print('A conta já existe para esse email.');
    } else if (e.code == 'invalid-email') {
      print('O email fornecido é inválido.');
    } else {
      print('Ocorreu um erro desconhecido: $e');
    }
  } catch (e) {
    print(e);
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
                const Image(
                  image: AssetImage('assets/images/ami.png'),
                  width: 100,
                  height: 100,
                ),

                const SizedBox(height: 50),
                //Olá De novo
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
                const SizedBox(height: 10),
                //Nif textfield
                const MeuTextFieldNumerico(),
                const SizedBox(height: 10),
                //Data de Nascimento
                const Meu_DateTimePick(
                  pedido: "Data de Nascimento",
                ),
                //Password~
                const SizedBox(height: 10),
                MeuTextField(
                  controller: passwordcontroler,
                  pedido: "Password",
                  Textesconde: true,
                ),
                const SizedBox(height: 25),
                //butão de iniciar sessao
                MeuButao(
                  onTap: iniciarS,
                  textoBotao: "Criar Conta",
                  emailController: emailcontroler,
                  passwordController: passwordcontroler,
                ),
                const SizedBox(height: 50),
                //não usa Dr.Amigo? Inscreve!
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
                        "Criar Conta",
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
