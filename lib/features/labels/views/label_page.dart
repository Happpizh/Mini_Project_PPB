import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/firebase_service.dart';
import '../controllers/label_controller.dart';
import '../../samples/views/sample_page.dart';

class LabelPage extends StatefulWidget {
  final String projectId;
  final String projectName;
  const LabelPage({super.key, required this.projectId, required this.projectName});
  @override
  State<LabelPage> createState() => _LabelPageState();
}

class _LabelPageState extends State<LabelPage> {
  final _controller = LabelController();
  final ImagePicker _picker = ImagePicker();

  void _showLabelDialog({String? labelId, String? currentName}) {
    final textController = TextEditingController(text: currentName ?? "");
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(labelId == null ? "Tambah Label" : "Edit Label"),
        content: TextField(
          controller: textController, 
          decoration: const InputDecoration(hintText: "Misal: Daun Sakit"),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              await _controller.saveLabel(widget.projectId, labelId, textController.text);
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image == null) return;

    final labelsSnapshot = await FirebaseFirestore.instance
        .collection('users').doc(FirebaseAuth.instance.currentUser!.uid)
        .collection('projects').doc(widget.projectId).collection('labels').get();

    if (labelsSnapshot.docs.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Buat label dulu!')));
      return;
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Pilih Label Foto:"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: labelsSnapshot.docs.length,
              itemBuilder: (context, index) {
                final doc = labelsSnapshot.docs[index];
                return ListTile(
                  title: Text(doc['name']),
                  onTap: () async {
                    await _controller.saveSample(widget.projectId, doc.id, image.path);
                    if (mounted) Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.projectName)),
      body: StreamBuilder<QuerySnapshot>(
        stream: firebaseService.listenToLabels(widget.projectId) ?? const Stream.empty(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final labels = snapshot.data!.docs;
          if (labels.isEmpty) return const Center(child: Text("Belum ada label."));
          
          return ListView.builder(
            itemCount: labels.length,
            itemBuilder: (context, index) {
              final doc = labels[index];
              final data = doc.data() as Map<String, dynamic>;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.label, color: Colors.green),
                  title: Text(data['name'] ?? ''),
                  // Menambahkan tombol Edit dan Delete di sini
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue, size: 20), 
                        onPressed: () => _showLabelDialog(labelId: doc.id, currentName: data['name'])
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red, size: 20), 
                        onPressed: () => _controller.deleteLabel(widget.projectId, doc.id)
                      ),
                    ],
                  ),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => SamplePage(projectId: widget.projectId, labelId: doc.id, labelName: data['name'])
                  )),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "add_label", 
            onPressed: () => _showLabelDialog(), 
            child: const Icon(Icons.new_label)
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: "add_photo", 
            onPressed: () => _pickImage(ImageSource.camera), 
            child: const Icon(Icons.camera_alt)
          ),
        ],
      ),
    );
  }
}