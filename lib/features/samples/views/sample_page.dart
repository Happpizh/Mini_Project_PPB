import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/firebase_service.dart';
import '../controllers/sample_controller.dart';

class SamplePage extends StatefulWidget {
  final String projectId;
  final String labelId;
  final String labelName;
  const SamplePage({
    super.key,
    required this.projectId,
    required this.labelId,
    required this.labelName,
  });

  @override
  State<SamplePage> createState() => _SamplePageState();
}

class _SamplePageState extends State<SamplePage> {
  final _controller = SampleController();

  void _confirmDelete(String sampleId, String imagePath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Foto"),
        content: const Text("Apakah Anda yakin ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _controller.deleteSample(
                widget.projectId,
                widget.labelId,
                sampleId,
                imagePath,
              );
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Dataset: ${widget.labelName}')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            firebaseService.listenToSamples(widget.projectId, widget.labelId) ??
            const Stream.empty(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final samples = snapshot.data!.docs;
          if (samples.isEmpty)
            return const Center(child: Text("Belum ada foto."));

          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: samples.length,
            itemBuilder: (context, index) {
              final doc = samples[index];
              final data = doc.data() as Map<String, dynamic>;
              final imagePath = data['imagePath'] as String;

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Gambar Utama
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                    ),
                  ),
                  // Tombol Delete di Pojok Kanan Atas
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () => _confirmDelete(doc.id, imagePath),
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(4.0),
                          child: Icon(
                            Icons.delete,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
