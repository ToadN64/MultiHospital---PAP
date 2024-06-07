import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/components/alert.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MeuButao extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;
  final TextEditingController emailController;
  final TextEditingController passwordController;

  Future SignIn() async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        print('No user found for that email.');
      } else if (e.code == 'wrong-password') {
        print('Wrong password provided for that user.');
      } else if (e.code == 'invalid-credential') {
        print(
            'The supplied auth credential is incorrect, malformed or has expired.');
      }
    } catch (e) {
      print(e);
    }
  }

  const MeuButao({
    super.key,
    required this.textoBotao,
    required this.emailController,
    required this.passwordController,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600,
        child: GestureDetector(
          onTap: SignIn,
          child: Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 0, 153, 255),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                textoBotao,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MeuButao2 extends StatefulWidget {
  final Function()? onTap;
  final String textoBotao;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmpasscontrol;
  final TextEditingController primeironomecontrol;
  final TextEditingController ultimonomecontrol;
  final TextEditingController datanascicontrol;
  final TextEditingController nifcontrol;

  const MeuButao2({
    Key? key,
    required this.onTap,
    required this.textoBotao,
    required this.emailController,
    required this.passwordController,
    required this.confirmpasscontrol,
    required this.primeironomecontrol,
    required this.ultimonomecontrol,
    required this.nifcontrol,
    required this.datanascicontrol,
  }) : super(key: key);

  @override
  _MeuButao2State createState() => _MeuButao2State();
}

class _MeuButao2State extends State<MeuButao2> {
  Future SignUp() async {
    if (PasswordConfirmed() && isValidNIF(widget.nifcontrol.text.trim()) && isValidAge(widget.datanascicontrol.text.trim())) {
      try {
        // Verificar se já existe uma conta com o email fornecido
        List<String> methods = await FirebaseAuth.instance.fetchSignInMethodsForEmail(widget.emailController.text.trim());
        if (methods.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            customSnackBar('Já existe uma conta com este email'),
          );
          return;
        }

        // Verificar se já existe um NIF na base de dados
        QuerySnapshot nifSnapshot = await FirebaseFirestore.instance
            .collection("Paciente")
            .where("Nif", isEqualTo: widget.nifcontrol.text.trim())
            .get();

        if (nifSnapshot.docs.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            customSnackBar('Já existe uma conta com este NIF'),
          );
          return;
        }

        // Criar o usuário
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: widget.emailController.text.trim(),
          password: widget.passwordController.text.trim(),
        );

        // Adicionar informações ao usuário
        DateTime parsedDate = DateTime.parse(widget.datanascicontrol.text);
        await AddInfoUser(
          widget.primeironomecontrol.text.trim(),
          widget.ultimonomecontrol.text.trim(),
          parsedDate,
          widget.nifcontrol.text.trim(),
          widget.emailController.text.trim(),
        );
      } on FirebaseAuthException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Erro ao criar conta: ${e.message}'),
        );
      } catch (e) {
        print("Erro ao criar conta: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Erro ao criar conta: $e'),
        );
      }
    } else {
      if (!isValidNIF(widget.nifcontrol.text.trim())) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF Invalido'),
        );
      }
      if (!PasswordConfirmed()) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Palavra-passe não igual'),
        );
      }
      if (!isValidAge(widget.datanascicontrol.text.trim())) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Idade inválida ou data de nascimento no futuro'),
        );
      }
    }
  }

  Future AddInfoUser(String primeinome, String ultinome, DateTime datanasci, String nif, String email) async {
    await FirebaseFirestore.instance.collection("Paciente").doc(email).set({
      "Primeiro Nome": primeinome,
      "Ultimo Nome": ultinome,
      "Data Nascimento": datanasci,
      "Nif": nif,
      "Email": email,
      "Username": email.split("@")[0],
      "Bio": "Uma bio vazia",
      "Pfp": "",
      "CoverImg": "",
    });
  }

  bool PasswordConfirmed() {
    return widget.passwordController.text.trim() == widget.confirmpasscontrol.text.trim();
  }

  bool isValidNIF(String nif) {
    // Implementação da validação do NIF (se necessário)
    return true;
  }

  bool isValidAge(String birthDateStr) {
    try {
      DateTime birthDate = DateTime.parse(birthDateStr);
      DateTime currentDate = DateTime.now();
      int age = currentDate.year - birthDate.year;
      if (currentDate.month < birthDate.month || (currentDate.month == birthDate.month && currentDate.day < birthDate.day)) {
        age--;
      }
      return age >= 18 && birthDate.isBefore(currentDate);
    } catch (e) {
      return false;
    }
  }

  SnackBar customSnackBar(String message) {
    return SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600,
        child: GestureDetector(
          onTap: SignUp,
          child: Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 0, 153, 255),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                widget.textoBotao,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MeuBotao extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;
  final Color corBotao;
  final IconData iconeBotao;
  final String tituloBotao;

  const MeuBotao({
    Key? key,
    required this.textoBotao,
    required this.corBotao,
    required this.iconeBotao,
    required this.tituloBotao,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: MediaQuery.of(context)
            .size
            .width, // torna o botão flexível com base no tamanho da tela
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: corBotao,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  iconeBotao,
                  color: Colors.white,
                ),
                SizedBox(width: 10),
                Text(
                  tituloBotao,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24, // torna o título maior
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// class RoundedButton extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       elevation: 5,
//       color: Color(0xff00acee),
//       borderRadius: ,
//     );
//   }
// }
//Todo: Acionar o verificador de NIF
