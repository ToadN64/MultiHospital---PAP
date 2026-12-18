import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dr_amigo/functions/security_utils.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ReceitasPage extends StatefulWidget {
  const ReceitasPage({Key? key}) : super(key: key);

  @override
  _ReceitasPageState createState() => _ReceitasPageState();
}

class _ReceitasPageState extends State<ReceitasPage> {
  String? userType;
  bool _loadingRole = true;
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _dataPrescricaoController = TextEditingController();
  final TextEditingController _dataValidadeController = TextEditingController();
  String? selectedPatient;
  Map<String, String> patientEmails = {};
  PlatformFile? _pdfFile;

  @override
  void initState() {
    super.initState();
    _getUserType();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _dataPrescricaoController.dispose();
    _dataValidadeController.dispose();
    super.dispose();
  }

  Future<void> _getUserType() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) {
      if (mounted) setState(() => _loadingRole = false);
      return;
    }

    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('Paciente')
          .doc(user.email)
          .get();
      if (userDoc.exists) {
        if (mounted) {
          setState(() {
            userType = 'Paciente';
            _loadingRole = false;
          });
        }
        return;
      }

      userDoc = await FirebaseFirestore.instance
          .collection('Medico')
          .doc(user.email)
          .get();
      if (userDoc.exists) {
        final Map<String, dynamic> data =
            userDoc.data() as Map<String, dynamic>;
        final List<String> assoc = List<String>.from(
            data['pacientesassociados'] ?? data['pacientesAssociados'] ?? []);
        if (mounted) {
          setState(() {
            userType = 'Medico';
            _loadingRole = false;
          });
        }
        await _loadAssociatedPatients(assoc);
        return;
      }

      userDoc = await FirebaseFirestore.instance
          .collection('Hospital')
          .doc(user.email)
          .get();
      if (userDoc.exists && mounted) {
        setState(() {
          userType = 'Hospital';
          _loadingRole = false;
        });
        return;
      }
    } catch (e) {
      debugPrint('Erro ao obter perfil em Receitas: $e');
    }

    if (mounted) setState(() => _loadingRole = false);
  }

  Future<void> _loadAssociatedPatients(List<String> emails) async {
    for (final String email in emails) {
      try {
        final DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('Paciente')
            .doc(email)
            .get();
        if (doc.exists && mounted) {
          final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          final String fullName =
              '${data['Primeiro Nome'] ?? ''} ${data['Ultimo Nome'] ?? ''}'.trim();
          setState(() {
            patientEmails[email] = fullName.isEmpty ? email : fullName;
          });
        }
      } catch (e) {
        debugPrint('Erro ao carregar paciente em Receitas: $e');
      }
    }
  }

  void _showReceitaDialog({DocumentSnapshot? document}) {
    if (document != null) {
      final Map<String, dynamic> data = document.data() as Map<String, dynamic>;
      _nomeController.text = (data['Nome'] ?? '').toString();
      _dataPrescricaoController.text =
          (data['dataPrescricao'] as Timestamp).toDate().toIso8601String();
      _dataValidadeController.text =
          (data['validade'] as Timestamp).toDate().toIso8601String();
      selectedPatient = data['pacienteEmail']?.toString();
    } else {
      _nomeController.clear();
      _dataPrescricaoController.clear();
      _dataValidadeController.clear();
      selectedPatient = null;
      _pdfFile = null;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(document == null ? 'Adicionar Receita' : 'Editar Receita'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nomeController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: patientEmails.containsKey(selectedPatient)
                      ? selectedPatient
                      : null,
                  hint: const Text('Selecione o Paciente'),
                  items: patientEmails.entries
                      .map((e) => DropdownMenuItem<String>(
                            value: e.key,
                            child: Text(e.value),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedPatient = value);
                  },
                ),
                TextField(
                  controller: _dataPrescricaoController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Data de Prescrição'),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setDialogState(() {
                        _dataPrescricaoController.text =
                            pickedDate.toIso8601String();
                      });
                    }
                  },
                ),
                TextField(
                  controller: _dataValidadeController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Data de Validade'),
                  onTap: () async {
                    final DateTime? pickedDate = await showDatePicker(
                      context: dialogContext,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                    );
                    if (pickedDate != null) {
                      setDialogState(() {
                        _dataValidadeController.text =
                            pickedDate.toIso8601String();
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
                  _addReceita();
                } else {
                  _updateReceita(document);
                }
              },
              child: Text(document == null ? 'Adicionar' : 'Atualizar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addReceita() async {
    final String? creatorEmail = FirebaseAuth.instance.currentUser?.email;
    if (_nomeController.text.trim().isEmpty ||
        _dataPrescricaoController.text.trim().isEmpty ||
        _dataValidadeController.text.trim().isEmpty ||
        selectedPatient == null ||
        _pdfFile == null ||
        creatorEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha todos os campos, paciente e PDF.')),
      );
      return;
    }

    try {
      final String pdfUrl = await _uploadPDF(_pdfFile!, selectedPatient!);
      await FirebaseFirestore.instance.collection('Receitas').add({
        'Nome': _nomeController.text.trim(),
        'pacienteEmail': selectedPatient,
        'criadoPorEmail': creatorEmail,
        'dataPrescricao':
            Timestamp.fromDate(DateTime.parse(_dataPrescricaoController.text)),
        'validade':
            Timestamp.fromDate(DateTime.parse(_dataValidadeController.text)),
        'pdfUrl': pdfUrl,
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Erro ao adicionar receita: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível guardar a receita.')),
        );
      }
    }
  }

  Future<void> _updateReceita(DocumentSnapshot document) async {
    if (_nomeController.text.trim().isEmpty ||
        _dataPrescricaoController.text.trim().isEmpty ||
        _dataValidadeController.text.trim().isEmpty ||
        selectedPatient == null) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('Receitas')
        .doc(document.id)
        .update({
      'Nome': _nomeController.text.trim(),
      'pacienteEmail': selectedPatient,
      'dataPrescricao':
          Timestamp.fromDate(DateTime.parse(_dataPrescricaoController.text)),
      'validade':
          Timestamp.fromDate(DateTime.parse(_dataValidadeController.text)),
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
      setState(() {
        _pdfFile = picked;
      });
    }
  }

  Future<String> _uploadPDF(PlatformFile file, String pacienteEmail) async {
    final Reference storageRef = FirebaseStorage.instance
        .ref()
        .child('receitas/$pacienteEmail/${DateTime.now().millisecondsSinceEpoch}.pdf');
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
          .collection('Receitas')
          .where('pacienteEmail', isEqualTo: email)
          .snapshots();
    } else if (userType == 'Medico') {
      return FirebaseFirestore.instance
          .collection('Receitas')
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
        title: const Text('Receitas'),
      ),
      body: _loadingRole
          ? const Center(child: CircularProgressIndicator())
          : stream == null
              ? const Center(
                  child: Text('Sem receitas disponíveis para este perfil.'),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                          child: Text('Erro ao carregar receitas.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final receitas = snapshot.data!.docs;
                    if (receitas.isEmpty) {
                      return const Center(
                          child: Text('Nenhuma receita registada.'));
                    }

                    return ListView.builder(
                      itemCount: receitas.length,
                      itemBuilder: (context, index) {
                        final receita = receitas[index];
                        final Map<String, dynamic> data =
                            receita.data() as Map<String, dynamic>;
                        final bool isExpired =
                            (data['validade'] as Timestamp)
                                .toDate()
                                .isBefore(DateTime.now());
                        return ListTile(
                          title: Text((data['Nome'] ?? '').toString()),
                          subtitle: Text(
                            'Data de Prescrição: ${(data['dataPrescricao'] as Timestamp).toDate()}\n'
                            'Data de Validade: ${(data['validade'] as Timestamp).toDate()}',
                          ),
                          trailing: Icon(
                            Icons.download,
                            color: isExpired ? Colors.red : Colors.green,
                          ),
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
      floatingActionButton: userType == 'Medico'
          ? FloatingActionButton(
              onPressed: () => _showReceitaDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
