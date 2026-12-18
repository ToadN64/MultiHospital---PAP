import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/nif_validator.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dr_amigo/components/meu_textfield.dart';
import 'package:dr_amigo/components/meu_dateTime.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:intl/intl.dart';

class MedicoEditarADM extends StatefulWidget {
  final String email;

  const MedicoEditarADM({required this.email});

  @override
  _MedicoEditarADMState createState() => _MedicoEditarADMState();
}

class _MedicoEditarADMState extends State<MedicoEditarADM> {
  final emailController = TextEditingController();
  final emailPessoalController = TextEditingController();
  final nomeProfController = TextEditingController();
  final numeroTelemovelController = TextEditingController();
  final nifController = TextEditingController();
  final dataNascController = TextEditingController();
  final localidadeController = TextEditingController();
  final List<String> selectedCargos = [];
  List<Map<String, dynamic>> documentosProf = [];
  Map<String, dynamic>? cartaoOrdem;
  File? _profileImage;
  Uint8List? _webImageBytes;
  String? _profileImageUrl;
  String selectedCountryCode = '+351';

  Map<String, String> cargos = {}; 

  @override
  void initState() {
    super.initState();
    _loadCargos();
    _loadMedicoData();
  }

  Future<void> _loadCargos() async {
    final snapshot = await FirebaseFirestore.instance.collection('Cargo').get();
    final cargosData = {for (var doc in snapshot.docs) doc.id: doc['Nome'] as String}; 
    setState(() {
      cargos = cargosData;
    });
  }

   Future<void> _loadMedicoData() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('Medico').doc(widget.email).get();
      if (doc.exists) {
        setState(() {
          emailController.text = doc['Email'] ?? '';
          emailPessoalController.text = doc['EmailPessoal'] ?? '';
          nomeProfController.text = doc['NomeProfissional'] ?? '';
          String numeroCompleto = doc['NumeroTelemovel'] ?? '';
          selectedCountryCode = extractCountryCode(numeroCompleto);
          numeroTelemovelController.text = numeroCompleto.replaceFirst(selectedCountryCode, '');
          nifController.text = doc['Nif'] ?? '';
          dataNascController.text = (doc['DataNascimento'] as Timestamp).toDate().toIso8601String().split('T').first;
          localidadeController.text = doc['Localidade'] ?? '';
          selectedCargos.addAll(List<String>.from(doc['Cargos'] ?? []));
          _profileImageUrl = doc['Pfp'];
          if (doc['DocumentosProf'] != null) {
            for (String url in List<String>.from(doc['DocumentosProf'])) {
            String fileName = url.split('%2F').last.split('?').first;
            documentosProf.add({'name': formatDocumentName(fileName), 'url': url});
            }
          }
        if (doc['CartaoOrdem'] != null) {
          String cartaoName = doc['CartaoOrdem'].split('%2F').last.split('?').first;
          cartaoOrdem = {'name': formatDocumentName(cartaoName), 'url': doc['CartaoOrdem']};
        }
      });
      }
    } catch (e) {
      print('Erro ao carregar dados do médico: $e');
    }
  }
  String formatDocumentName(String originalName) {
    return SecurityUtils.sanitizeFileName(originalName);
  }
  String extractCountryCode(String numeroCompleto) {
    final code = numeroCompleto.substring(0, 4);
    if (code.startsWith('+')) {
      return code;
    }
    return '+351';
  }
  Future<void> _selectFile({required bool isDocumentoProf}) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: isDocumentoProf,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );

    if (result != null && result.files.isNotEmpty) {
      for (final file in result.files) {
        if (file.bytes == null ||
            !SecurityUtils.isWithinSizeLimit(file.bytes!.length, maxMegabytes: 10)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              customSnackBar('Cada documento deve ter no máximo 10 MB.'),
            );
          }
          return;
        }
      }
      if (isDocumentoProf) {
        setState(() {
          documentosProf = result.files.map((file) => {
                'name': formatDocumentName(file.name),
                'bytes': file.bytes!,
              }).toList();
        });
      } else {
        setState(() {
          cartaoOrdem = {
            'name': formatDocumentName(result.files.single.name),
            'bytes': result.files.single.bytes!,
          };
        });
      }
    }
  }

  Future<void> _processImage(XFile pickedFile) async {
    try {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        final image = img.decodeImage(Uint8List.fromList(bytes));
        if (image != null) {
          final cropped = img.copyCrop(image, 0, 0, 400, 400);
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
    Future<bool> checkNifExists(String nif) async {
    final collections = ['Paciente', 'Medico', 'Hospital'];
    for (final collection in collections) {
      final querySnapshot = await FirebaseFirestore.instance
          .collection(collection)
          .where('Nif', isEqualTo: nif)
          .get();
      if (querySnapshot.docs.isNotEmpty) {
        return true;
      }
    }
    return false;
  }
  Future<void> _saveMedico() async {
  bool nifExists = await checkNifExists(nifController.text.trim());
  DocumentSnapshot doc = await FirebaseFirestore.instance.collection('Medico').doc(widget.email).get();

    try {
      if (!isValidNIF(nifController.text.trim())) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF inválido'),
        );
        return;
      }
     if (!isValidAge(dataNascController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Idade deve ser maior que 18 anos'),
      );
      return;
      }

      if (_profileImage == null && (_webImageBytes == null && (_profileImageUrl == null || _profileImageUrl!.isEmpty))) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, selecione uma imagem de perfil'),
        );
        return;
      }
      if(doc.exists){
        if (nifController.text.trim() != doc['Nif']) {
          if (nifExists) {
            ScaffoldMessenger.of(context).showSnackBar(
            customSnackBar('NIF já existe na base de dados'),
          );
        return;
         }
        }
      }
      if (selectedCargos.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, selecione pelo menos uma categoria profissional'),
        );
        return;
      }
      if (documentosProf.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, selecione pelo menos um documento profissional'),
        );
        return;
      }
      if (cartaoOrdem == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, selecione o cartão da ordem dos médicos'),
        );
        return;
      }
      if (emailPessoalController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira o email pessoal'),
        );
        return;
      }
      if (nomeProfController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira o nome profissional'),
        );
        return;
      }
      if (numeroTelemovelController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira o número de telemóvel'),
        );
        return;
      }
      if (localidadeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira a localidade'),
        );
        return;
      }
      if (dataNascController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira a data de nascimento'),
        );
        return;
      }
      if (nifController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('Por favor, insira o NIF'),
        );
        return;
      }
      if (nifController.text.trim().length != 9) {
        ScaffoldMessenger.of(context).showSnackBar(
          customSnackBar('NIF inválido'),
        );
        return;
      }
    if (emailController.text.trim().isEmpty ||
        emailPessoalController.text.trim().isEmpty ||
        nomeProfController.text.trim().isEmpty ||
        numeroTelemovelController.text.trim().isEmpty ||
        nifController.text.trim().isEmpty ||
        dataNascController.text.trim().isEmpty ||
        localidadeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Por favor, preencha todos os campos'),
      );
      return;
    }
      final String targetEmail = emailController.text.trim().toLowerCase();
      List<String> documentosUrls = [];
      if (documentosProf.isNotEmpty) {
        for (var doc in documentosProf) {
          if (doc.containsKey('bytes')) {
            final String safeName = SecurityUtils.sanitizeFileName(doc['name']);
            final docRef = FirebaseStorage.instance
                .ref()
                .child('documentos_prof/$targetEmail/$safeName');
            await docRef.putData(
              doc['bytes'],
              SettableMetadata(
                contentType: SecurityUtils.inferContentType(
                  safeName,
                  defaultType: 'application/pdf',
                ),
              ),
            );
            documentosUrls.add(await docRef.getDownloadURL());
          } else {
            documentosUrls.add(doc['url']);
          }
        }
      }

      String cartaoUrl = '';
      if (cartaoOrdem != null) {
        if (cartaoOrdem!.containsKey('bytes')) {
          final String safeCartao =
              SecurityUtils.sanitizeFileName(cartaoOrdem!['name']);
          final cartaoRef = FirebaseStorage.instance
              .ref()
              .child('cartao_ordem/$targetEmail/$safeCartao');
          await cartaoRef.putData(
            cartaoOrdem!['bytes'],
            SettableMetadata(
              contentType: SecurityUtils.inferContentType(
                safeCartao,
                defaultType: 'application/pdf',
              ),
            ),
          );
          cartaoUrl = await cartaoRef.getDownloadURL();
        } else {
          cartaoUrl = cartaoOrdem!['url'];
        }
      }

      String? profileImageUrl;
      if (_profileImage != null || _webImageBytes != null) {
        final storageRef = FirebaseStorage.instance.ref().child(
            'profile_images/$targetEmail/${DateTime.now().millisecondsSinceEpoch}.png');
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
        profileImageUrl = await snapshot.ref.getDownloadURL();
      }

      await FirebaseFirestore.instance.collection('Medico').doc(targetEmail).update({
        'Email': targetEmail,
        'EmailPessoal': emailPessoalController.text.trim().toLowerCase(),
        'NomeProfissional': nomeProfController.text.trim(),
        'NumeroTelemovel': '$selectedCountryCode${numeroTelemovelController.text.trim()}',
        'Nif': nifController.text.trim(),
        'DataNascimento': DateTime.parse(dataNascController.text.trim()),
        'Localidade': localidadeController.text.trim(),
        'Cargos': selectedCargos,
        'DocumentosProf': documentosUrls,
        'CartaoOrdem': cartaoUrl.isNotEmpty ? cartaoUrl : FieldValue.delete(),
        'Pfp': profileImageUrl ?? _profileImageUrl,
        'IsActive': "1",
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Profissional de Saúde atualizado com sucesso!', color: Colors.green),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('Erro ao atualizar Profissional de Saúde: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        customSnackBar('Não foi possível atualizar o Profissional de Saúde.'),
      );
    }
  }

    bool isValidAge(String birthdate) {
    try {
      final date = DateFormat('yyyy-MM-dd').parseStrict(birthdate);
      final now = DateTime.now();
      final age = now.year - date.year;
      if (now.month < date.month || (now.month == date.month && now.day < date.day)) {
        return age - 1 >= 18;
      }
      return age >= 18;
    } catch (e) {
      return false;
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar Profissinal de Saúde'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (pickedFile != null) {
                  _processImage(pickedFile);
                }
              },
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[300],
                backgroundImage: _getImageProvider(),
                child: _profileImage == null && _webImageBytes == null && _profileImageUrl == null
                    ? Icon(Icons.camera_alt, size: 50, color: Colors.grey[800])
                    : null,
              ),
            ),
            SizedBox(height: 10),
            MeuTextEmail(
              controller: emailPessoalController,
              pedido: 'Email Pessoal',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: nomeProfController,
              pedido: 'Nome Profissional',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            MeuTextFieldTelemovel(
              controller: numeroTelemovelController,
              focusNode: FocusNode(),
              onCountryCodeChanged: (code) {
                setState(() {
                  selectedCountryCode = code.dialCode!;
                  String numeroCompleto = numeroTelemovelController.text;
                  if (numeroCompleto.startsWith(selectedCountryCode)) {
                    numeroCompleto = numeroCompleto.substring(selectedCountryCode.length);
                  }
                });
              },
              selectedCountryCode: selectedCountryCode,
            ),
            SizedBox(height: 10),
            MeuTextFieldNumerico(
              controller: nifController,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            Meu_DateTimePick(
              pedido: 'Data de Nascimento',
              controler: dataNascController,
            ),
            SizedBox(height: 10),
            MeuTextField(
              controller: localidadeController,
              pedido: 'Localidade',
              Textesconde: false,
              focusNode: FocusNode(),
            ),
            SizedBox(height: 10),
            Align(
              alignment: Alignment.center,
              child: SizedBox(
                width: 300,
                child: DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Especialidade',
                    border: OutlineInputBorder(),
                  ),
                  items: cargos.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null && !selectedCargos.contains(value)) {
                      setState(() {
                        selectedCargos.add(value);
                      });
                    }
                  },
                ),
              ),
            ),
            SizedBox(height: 10),
            Wrap(
              spacing: 8.0,
              children: selectedCargos.map((cargoId) {
                return Chip(
                  label: Text(cargos[cargoId] ?? cargoId),
                  onDeleted: () {
                    setState(() {
                      selectedCargos.remove(cargoId);
                    });
                  },
                );
              }).toList(),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _selectFile(isDocumentoProf: true),
              child: Text('Selecionar Documentos de Profissão (PDF)'),
            ),
            ...documentosProf.map((doc) => Text('Documento selecionado: ${doc['name']}')).toList(),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _selectFile(isDocumentoProf: false),
              child: Text('Selecionar Cartão da Ordem dos Médicos (PDF/Imagem)'),
            ),
            cartaoOrdem != null
                ? Text('Cartão selecionado: ${cartaoOrdem!['name']}')
                : SizedBox.shrink(),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveMedico,
              child: Text('Salvar Alterações'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider<Object>? _getImageProvider() {
    if (_profileImage != null) {
      return FileImage(_profileImage!);
    } else if (_webImageBytes != null) {
      return MemoryImage(_webImageBytes!);
    } else if (_profileImageUrl != null) {
      return NetworkImage(_profileImageUrl!);
    } else {
      return null;
    }
  }
}

SnackBar customSnackBar(String message, {Color color = Colors.red}) {
  return SnackBar(
    content: Container(
      padding: EdgeInsets.all(16),
      height: 90,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Text(message),
    ),
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0.0,
  );
}
