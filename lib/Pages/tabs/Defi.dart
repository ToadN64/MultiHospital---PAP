import 'dart:io';
import 'dart:typed_data';
import 'package:dr_amigo/Constants/Constants.dart';
import 'package:dr_amigo/Models/UserModel.dart';
import 'package:dr_amigo/Pages/auth/DatabaseService.dart';
import 'package:dr_amigo/Pages/soumedi.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meubutao.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:image/image.dart' as img; 
import 'package:image_cropper/image_cropper.dart'; 

class Defi extends StatefulWidget {
  final String currentUserEmail;
  final String visitedUserEmail;

  const Defi({
    Key? key,
    required this.currentUserEmail,
    required this.visitedUserEmail,
  }) : super(key: key);

  @override
  _DefiState createState() => _DefiState();
}

class _DefiState extends State<Defi> {
  final _formKey = GlobalKey<FormState>();
  int _followersCount = 0;
  int _FollowingCount = 0;

  final emailController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final usernameController = TextEditingController();
  File? _profileImage;
  Uint8List? _webImageBytes;
  String? _profileImageUrl;

  final emailFocusNode = FocusNode();
  final firstNameFocusNode = FocusNode();
  final lastNameFocusNode = FocusNode();
  final usernameFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    getFollowersCount();
    getFollowingCount();
    _loadUserData();
  }

  getFollowersCount() async {
    int followersCount =
        await DatabaseServices.followersNum(widget.visitedUserEmail);
    if (mounted) {
      setState(() {
        _followersCount = followersCount;
      });
    }
  }

  getFollowingCount() async {
    int followingCount =
        await DatabaseServices.followingNum(widget.visitedUserEmail);
    if (mounted) {
      setState(() {
        _FollowingCount = followingCount;
      });
    }
  }

  _loadUserData() async {
    DocumentSnapshot doc = await usersRef.doc(widget.visitedUserEmail).get();
    if (doc.exists) {
      UserModel userModel = UserModel.fromDoc(doc);
      setState(() {
        firstNameController.text = userModel.fn;
        lastNameController.text = userModel.ln;
        usernameController.text = userModel.Username;
        _profileImageUrl = userModel.Pfp;
      });
    } else {
      print('Documento não encontrado.');
    }
  }

  Future<void> _selectProfileImage() async {
    try {
      final ImageSource? source = await showDialog<ImageSource>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Selecione a fonte da imagem'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.camera),
              child: const Text('Câmera'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ImageSource.gallery),
              child: const Text('Galeria'),
            ),
          ],
        ),
      );

      if (source != null) {
        final XFile? pickedFile = await ImagePicker().pickImage(source: source);
        if (pickedFile != null) {
          _processImage(pickedFile);
        }
      }
    } catch (e) {
      print('Error selecting profile image: $e');
    }
  }

  Future<void> _processImage(XFile pickedFile) async {
  try {
    if (kIsWeb) {
      final bytes = await pickedFile.readAsBytes();
      final image = img.decodeImage(Uint8List.fromList(bytes));
      if (image != null) {
        final cropped = img.copyCrop(image, 0, 0, 400, 400); // Exemplo de recorte
        setState(() {
          _webImageBytes = Uint8List.fromList(img.encodePng(cropped));
          _profileImage = null;
        });
      }
    } else {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatioPresets: [
          CropAspectRatioPreset.square,
        ],
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.blue,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Image',
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          _profileImage = File(croppedFile.path);
          _webImageBytes = null;
        });
      }
    }
  } catch (e) {
    print('Error processing image: $e');
  }
}


  Future<void> _uploadProfileImage() async {
    if (_profileImage == null && _webImageBytes == null) return;
    final String? authEmail = FirebaseAuth.instance.currentUser?.email;
    if (authEmail == null || authEmail != widget.visitedUserEmail) return;

    try {
      final storageRef = FirebaseStorage.instance.ref().child(
          'profile_images/$authEmail/${DateTime.now().millisecondsSinceEpoch}.png');
      UploadTask uploadTask;
      if (kIsWeb && _webImageBytes != null) {
        if (!SecurityUtils.isWithinSizeLimit(_webImageBytes!.length, maxMegabytes: 5)) {
          throw Exception('Imagem excede 5 MB.');
        }
        uploadTask = storageRef.putData(
          _webImageBytes!,
          SettableMetadata(contentType: 'image/png'),
        );
      } else if (_profileImage != null) {
        final int len = await _profileImage!.length();
        if (!SecurityUtils.isWithinSizeLimit(len, maxMegabytes: 5)) {
          throw Exception('Imagem excede 5 MB.');
        }
        uploadTask = storageRef.putFile(
          _profileImage!,
          SettableMetadata(
            contentType: SecurityUtils.inferContentType(
              _profileImage!.path,
              defaultType: 'image/jpeg',
            ),
          ),
        );
      } else {
        return;
      }

      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();

      await usersRef.doc(authEmail).update({'Pfp': downloadUrl});
      setState(() {
        _profileImageUrl = downloadUrl;
      });
    } catch (e) {
      debugPrint('Erro ao fazer upload da imagem: $e');
    }
  }

  Future<void> _saveChanges() async {
    try {
    if (_profileImage != null || _webImageBytes != null) {
      await _uploadProfileImage();
    }
    await usersRef.doc(widget.visitedUserEmail).update({
      'Primeiro Nome': firstNameController.text,
      'Ultimo Nome': lastNameController.text,
      'Username': usernameController.text,
    });
    ScaffoldMessenger.of(context).showSnackBar(customSnackBar('Alterações salvas com sucesso!', color: Colors.green));
    }catch (e) {
      print('Erro ao salvar as alterações: $e');
      ScaffoldMessenger.of(context).showSnackBar(customSnackBar('Erro ao salvar as alterações. Por favor, tente novamente.'));
    }
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
    Navigator.of(context).pushReplacementNamed('/login');
  }

  void _deleteAccount() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.delete();
      Navigator.of(context).pushReplacementNamed('/signup');
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    usernameController.dispose();
    emailFocusNode.dispose();
    firstNameFocusNode.dispose();
    lastNameFocusNode.dispose();
    usernameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder(
        future: usersRef.doc(widget.visitedUserEmail).get(),
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          if (!snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(KtweeterColor),
              ),
            );
          }
          UserModel userModel = UserModel.fromDoc(snapshot.data);
          return ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.all(16.0),
            children: [
              GestureDetector(
                onTap: _selectProfileImage,
                child: Center(
                  child: CircleAvatar(
                    radius: 70,
                    backgroundColor: Colors.white,
                    backgroundImage: _getImageProvider(),
                    child: _profileImage == null &&
                            _webImageBytes == null &&
                            (_profileImageUrl == null ||
                                _profileImageUrl!.isEmpty)
                        ? Icon(Icons.add_a_photo,
                            size: 150, color: Colors.blue)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    MeuTextField(
                      controller: firstNameController,
                      pedido: "Primeiro Nome",
                      Textesconde: false,
                      focusNode: firstNameFocusNode,
                    ),
                    const SizedBox(height: 10),
                    MeuTextField(
                      controller: lastNameController,
                      pedido: "Último Nome",
                      Textesconde: false,
                      focusNode: lastNameFocusNode,
                    ),
                    const SizedBox(height: 10),
                    MeuTextField(
                      controller: usernameController,
                      pedido: "Username",
                      Textesconde: false,
                      focusNode: usernameFocusNode,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _saveChanges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text('Salvar Alterações'),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _signOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                        ),
                        child: const Text('Sair da Sessão'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: MediaQuery.of(context).size.width > 600
                          ? 600
                          : MediaQuery.of(context).size.width - 50,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _deleteAccount,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Terminar Conta'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  ImageProvider<Object>? _getImageProvider() {
    try {
      if (_profileImage != null) {
        return FileImage(_profileImage!);
      } else if (_webImageBytes != null) {
        return MemoryImage(_webImageBytes!);
      } else if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
        return NetworkImage(_profileImageUrl!);
      } else {
        return null;
      }
    } catch (e) {
      print('Erro ao carregar a imagem: $e');
      return null;
    }
  }
    SnackBar customSnackBar(String content, {Color color = Colors.red}) {
    return SnackBar(
      content: Text(content),
      backgroundColor: color,
    );
  }
}
