import 'package:dr_amigo/Pages/auth/main_page.dart';
import 'package:flutter/material.dart';
// import 'package:dr_amigo/Pages/criarcon.dart'; // Importe o arquivo login.dart

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  _LoadingScreenState createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> with SingleTickerProviderStateMixin {
  late AnimationController controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );
    controller.forward();
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MainPage()), // Alterado para PagiLogin
        ).then((_) {
          setState(() {
            _isLoading = false;
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Center(
        child: _isLoading
            ? RotationTransition(
                turns: controller,
                child: Image.asset('assets/images/ami.png'),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
