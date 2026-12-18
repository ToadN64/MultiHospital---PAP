import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class HospitalApagar extends StatefulWidget {
  @override
  _HospitalApagarState createState() => _HospitalApagarState();
}

class _HospitalApagarState extends State<HospitalApagar> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Future<void> _deleteHospital(String email) async {
    try {
      await FirebaseFirestore.instance.collection('Hospital').doc(email).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hospital apagado com sucesso!')),
      );
      setState(() {});
    } catch (e) {
      debugPrint('Erro ao apagar hospital: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível apagar o hospital.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Apagar Hospital'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'Pesquisar Hospital',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('Hospital').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final hospitals = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nome = data['Nome']?.toString().toLowerCase() ?? '';
                  return nome.contains(searchQuery);
                }).toList();

                return ListView.builder(
                  itemCount: hospitals.length,
                  itemBuilder: (context, index) {
                    final data = hospitals[index].data() as Map<String, dynamic>;
                    final email = data['Email'] ?? '';
                    final nome = data['Nome'] ?? '';

                    return ListTile(
                      title: Text(nome),
                      subtitle: Text(email),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteHospital(email),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
