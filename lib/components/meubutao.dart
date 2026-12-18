import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

class MeuButao extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;
  final TextEditingController emailController;
  final TextEditingController passwordController;

  Future<void> SignIn(BuildContext context) async {
    final String email = emailController.text.trim().toLowerCase();
    final String password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      const List<String> collections = ['Paciente', 'Medico', 'Hospital'];
      for (final String collection in collections) {
        final DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection(collection)
            .doc(email)
            .get();
        if (userDoc.exists) {
          final Map<String, dynamic>? userData =
              userDoc.data() as Map<String, dynamic>?;
          if (SecurityUtils.isAccountInactive(userData)) {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Conta inativa. Entre em contacto com o suporte.'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        }
      }

      try {
        final String? token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          for (final String collection in ['Paciente', 'Medico', 'Hospital', 'Admin']) {
            final DocumentSnapshot doc = await FirebaseFirestore.instance
                .collection(collection)
                .doc(email)
                .get();
            if (doc.exists) {
              await doc.reference.update({'token': token});
              break;
            }
          }
        }
      } catch (tokenError) {
        debugPrint('Aviso ao atualizar token FCM: $tokenError');
      }
    } on FirebaseAuthException catch (e) {
      final String errorMessage = _translateErrorMessage(e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint('Erro inesperado no login: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ocorreu um erro inesperado. Tente novamente.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _translateErrorMessage(FirebaseAuthException e) {
    if (e.code == 'user-not-found' ||
        e.code == 'wrong-password' ||
        e.code == 'invalid-credential') {
      return 'Email ou palavra-passe incorretos.';
    } else if (e.code == 'network-request-failed') {
      return 'Falha na conexão de rede.';
    } else if (e.code == 'invalid-email') {
      return 'O endereço de email é inválido.';
    } else if (e.code == 'user-disabled') {
      return 'Esta conta foi desativada.';
    } else if (e.code == 'too-many-requests') {
      return 'Muitas tentativas de login. Tente novamente mais tarde.';
    } else if (e.code == 'operation-not-allowed') {
      return 'O login com palavra-passe está desativado.';
    } else {
      return 'Ocorreu um erro inesperado. Tente novamente.';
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
          onTap: () => onTap != null ? onTap!() : SignIn(context),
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
String _translateFirebaseAuthError(String errorCode) {
  switch (errorCode) {
    case 'email-already-in-use':
      return 'O email fornecido já está em uso por outra conta.';
    case 'invalid-email':
      return 'O email fornecido é inválido.';
    case 'operation-not-allowed':
      return 'A operação de criação de conta não está permitida.';
    case 'weak-password':
      return 'A senha fornecida é muito fraca.';
    default:
      return 'Ocorreu um erro inesperado. Tente novamente.';
  }
}
  Future<void> SignUp() async {
    final String firstName = widget.primeironomecontrol.text.trim();
    final String lastName = widget.ultimonomecontrol.text.trim();
    final String email = widget.emailController.text.trim().toLowerCase();
    final String password = widget.passwordController.text.trim();
    final String nif = widget.nifcontrol.text.trim();
    final String birthDate = widget.datanascicontrol.text.trim();

    if (firstName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Primeiro Nome não pode estar vazio.'),
      );
      return;
    }
    if (lastName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Último Nome não pode estar vazio.'),
      );
      return;
    }
    if (!validatorBloc.isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, insira um email válido.'),
      );
      return;
    }
    if (!isValidNIF(nif)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('NIF inválido.'),
      );
      return;
    }
    if (!isValidAge(birthDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Idade inválida: tem de ter pelo menos 18 anos.'),
      );
      return;
    }
    final String? passwordError = SecurityUtils.validateStrongPassword(password);
    if (passwordError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar(passwordError),
      );
      return;
    }
    if (!PasswordConfirmed()) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('As palavras-passe não coincidem.'),
      );
      return;
    }

    try {
      final bool nifExists = await SecurityUtils.isNifRegistered(nif);
      if (nifExists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Não foi possível concluir o registo com os dados informados.'),
        );
        return;
      }

      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final DateTime parsedDate = DateTime.parse(birthDate);
      await AddInfoUser(firstName, lastName, parsedDate, nif, email);
      await SecurityUtils.registerNif(nif: nif, ownerEmail: email);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar(_translateFirebaseAuthError(e.code)),
      );
    } catch (e) {
      debugPrint("Erro ao criar conta: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Ocorreu um erro ao criar a conta. Tente novamente.'),
      );
    }
  }

  Future<void> AddInfoUser(String primeinome, String ultinome, DateTime datanasci, String nif, String email) async {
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
      "IsActive": "1",
    });
  }

  bool PasswordConfirmed() {
    return widget.passwordController.text.trim() == widget.confirmpasscontrol.text.trim();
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
