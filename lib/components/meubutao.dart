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
        width: 600, // A mesma largura que o TextField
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

class MeuButao2 extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmpasscontrol;

  Future SignUp() async {
      if (PasswordConfirmed() == true) {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
    } else {
      print("Palavra-passe não é igual");
    }
  }

  bool PasswordConfirmed() {
    if (passwordController.text.trim() == confirmpasscontrol.text.trim()) {
      return true;
    } else {
      return false;
    }
  }

  const MeuButao2({
    Key? key,
    required this.textoBotao,
    required this.emailController,
    required this.passwordController,
    required this.confirmpasscontrol,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25.0),
      child: SizedBox(
        width: 600, // A mesma largura que o TextField
        child: GestureDetector(
          onTap: SignUp, // Altere esta linha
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
