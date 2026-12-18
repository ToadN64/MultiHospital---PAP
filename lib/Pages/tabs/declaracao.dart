import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:dr_amigo/functions/validator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class DeclarationsPage extends StatefulWidget {
  const DeclarationsPage({Key? key}) : super(key: key);

  @override
  _DeclarationsPageState createState() => _DeclarationsPageState();
}

class _DeclarationsPageState extends State<DeclarationsPage> {
  String? userType;
  bool _loadingRole = true;
  final TextEditingController _pacienteEmailController = TextEditingController();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();
  PlatformFile? _pdfFile;

  @override
  void initState() {
    super.initState();
    _getUserType();
  }

  @override
  void dispose() {
    _pacienteEmailController.dispose();
    _tituloController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _getUserType() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      if (mounted) setState(() => _loadingRole = false);
      return;
    }

    try {
      for (final String role in ['Paciente', 'Medico', 'Hospital']) {
        final DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection(role)
            .doc(user.email)
            .get();
        if (doc.exists) {
          if (mounted) {
            setState(() {
              userType = role;
              _loadingRole = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Erro ao obter perfil em Declarações: $e');
    }

    if (mounted) setState(() => _loadingRole = false);
  }

  void _showDeclarationDialog({DocumentSnapshot? document}) {
    if (document != null) {
      final Map<String, dynamic> data = document.data() as Map<String, dynamic>;
      _pacienteEmailController.text = (data['pacienteEmail'] ?? '').toString();
      _tituloController.text = (data['Titulo'] ?? '').toString();
      _dataController.text =
          (data['data'] as Timestamp).toDate().toIso8601String();
    } else {
      _pacienteEmailController.clear();
      _tituloController.clear();
      _dataController.clear();
      _pdfFile = null;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(document == null
              ? 'Adicionar Declaração'
              : 'Editar Declaração'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _pacienteEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Email do Paciente'),
                ),
                TextField(
                  controller: _tituloController,
                  decoration: const InputDecoration(labelText: 'Título'),
                ),
                TextField(
                  controller: _dataController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Data'),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setDialogState(() {
                        _dataController.text = pickedDate.toIso8601String();
                      });
                    }
                  },
                ),
                if (document == null)
                  ElevatedButton(
                    onPressed: () async {
                      await _pickPDF();
                      setDialogState(() {});
                    },
                    child: Text(
                      _pdfFile == null
                          ? 'Selecionar PDF (máx. 10 MB)'
                          : 'PDF Selecionado',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (document == null) {
                  _addDeclaration();
                } else {
                  _updateDeclaration(document);
                }
              },
              child: Text(document == null ? 'Adicionar' : 'Atualizar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addDeclaration() async {
    final String? creatorEmail = FirebaseAuth.instance.currentUser?.email;
    final String pacienteEmail =
        _pacienteEmailController.text.trim().toLowerCase();

    if (!validatorBloc.isValidEmail(pacienteEmail) ||
        _tituloController.text.trim().isEmpty ||
        _dataController.text.trim().isEmpty ||
        _pdfFile == null ||
        creatorEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha o email do paciente, título, data e PDF.'),
        ),
      );
      return;
    }

    try {
      final String pdfUrl = await _uploadPDF(_pdfFile!, pacienteEmail);
      await FirebaseFirestore.instance.collection('Declaracoes').add({
        'pacienteEmail': pacienteEmail,
        'criadoPorEmail': creatorEmail,
        'Titulo': _tituloController.text.trim(),
        'data': Timestamp.fromDate(DateTime.parse(_dataController.text)),
        'pdfUrl': pdfUrl,
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Erro ao adicionar declaração: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Não foi possível guardar a declaração.')),
        );
      }
    }
  }

  Future<void> _updateDeclaration(DocumentSnapshot document) async {
    final String pacienteEmail =
        _pacienteEmailController.text.trim().toLowerCase();
    if (!validatorBloc.isValidEmail(pacienteEmail) ||
        _tituloController.text.trim().isEmpty ||
        _dataController.text.trim().isEmpty) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('Declaracoes')
        .doc(document.id)
        .update({
      'pacienteEmail': pacienteEmail,
      'Titulo': _tituloController.text.trim(),
      'data': Timestamp.fromDate(DateTime.parse(_dataController.text)),
    });
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickPDF() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      withData: kIsWeb,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.isNotEmpty) {
      final PlatformFile picked = result.files.single;
      if (!SecurityUtils.isWithinSizeLimit(picked.size, maxMegabytes: 10)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('O ficheiro PDF não pode exceder 10 MB.')),
          );
        }
        return;
      }
      setState(() => _pdfFile = picked);
    }
  }

  Future<String> _uploadPDF(PlatformFile file, String pacienteEmail) async {
    final Reference storageRef = FirebaseStorage.instance.ref().child(
        'declaracoes/$pacienteEmail/${DateTime.now().millisecondsSinceEpoch}.pdf');
    final SettableMetadata metadata =
        SettableMetadata(contentType: 'application/pdf');
    final UploadTask uploadTask = (kIsWeb || file.bytes != null)
        ? storageRef.putData(file.bytes!, metadata)
        : storageRef.putFile(File(file.path!), metadata);
    final TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  Stream<QuerySnapshot>? _buildScopedStream() {
    final String? email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || userType == null) return null;

    if (userType == 'Paciente') {
      return FirebaseFirestore.instance
          .collection('Declaracoes')
          .where('pacienteEmail', isEqualTo: email)
          .snapshots();
    } else if (userType == 'Medico' || userType == 'Hospital') {
      return FirebaseFirestore.instance
          .collection('Declaracoes')
          .where('criadoPorEmail', isEqualTo: email)
          .snapshots();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot>? stream = _buildScopedStream();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Declarações'),
      ),
      body: _loadingRole
          ? const Center(child: CircularProgressIndicator())
          : stream == null
              ? const Center(
                  child: Text('Sem declarações disponíveis para este perfil.'),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                          child: Text('Erro ao carregar declarações.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final declaracoes = snapshot.data!.docs;
                    if (declaracoes.isEmpty) {
                      return const Center(
                          child: Text('Nenhuma declaração registada.'));
                    }

                    return ListView.builder(
                      itemCount: declaracoes.length,
                      itemBuilder: (context, index) {
                        final declaracao = declaracoes[index];
                        final Map<String, dynamic> data =
                            declaracao.data() as Map<String, dynamic>;
                        return ListTile(
                          title: Text((data['Titulo'] ?? '').toString()),
                          subtitle: Text(
                              'Data: ${(data['data'] as Timestamp).toDate()}'),
                          trailing: const Icon(Icons.download),
                          onTap: () {
                            SecurityUtils.launchSafeHttpsUrl(
                              context,
                              data['pdfUrl']?.toString(),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: userType == 'Medico' || userType == 'Hospital'
          ? FloatingActionButton(
              onPressed: () => _showDeclarationDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
