import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MeuButao extends StatelessWidget {
  final Function()? onTap;
  final String textoBotao;
  final TextEditingController emailController;
  final TextEditingController passwordController;

  Future SignIn() async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
    );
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
