import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:archive/archive_io.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';

final firebaseService = FirebaseService();

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  //INISIALISASI AWESOME NOTIFICATIONS
  Future<void> initAwesomeNotifications() async {
    await AwesomeNotifications().initialize(null, [
      NotificationChannel(
        channelKey: 'basic_channel',
        channelName: 'Basic notifications',
        channelDescription: 'Notification channel for dataset actions',
        defaultColor: const Color(0xFF4CAF50),
        ledColor: Colors.white,
        importance: NotificationImportance.High,
        channelShowBadge: true,
        onlyAlertOnce: true,
        criticalAlerts: true,
      ),
    ], debug: true);

    bool isAllowed = await AwesomeNotifications().isNotificationAllowed();
    if (!isAllowed) {
      await AwesomeNotifications().requestPermissionToSendNotifications();
    }
  }

  Future<void> showAwesomeNotif({
    required String title,
    required String body,
    String? imagePath,
  }) async {
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        channelKey: 'basic_channel',
        title: title,
        body: body,
        notificationLayout: imagePath != null
            ? NotificationLayout.BigPicture
            : NotificationLayout.Default,
        bigPicture: imagePath != null ? 'file://$imagePath' : null,
      ),
    );
  }

  //AUTH LOGIC
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    showAwesomeNotif(
      title: "Selamat Datang!",
      body: "Login berhasil sebagai $email",
    );
  }

  Future<void> signUp(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    showAwesomeNotif(
      title: "Akun Terdaftar",
      body: "Selamat datang di Dataset Collector",
    );
  }

  Future<void> signOut() async => await _auth.signOut();

  DocumentReference? get _userDoc {
    final uid = _auth.currentUser?.uid;
    return uid != null ? _firestore.collection('users').doc(uid) : null;
  }

  //CRUD PROJECTS
  Stream<QuerySnapshot>? listenToProjects() => _userDoc
      ?.collection('projects')
      .orderBy('createdAt', descending: true)
      .snapshots();

  Future<void> addProject(String name) async {
    await _userDoc?.collection('projects').add({
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProject(String projectId, String newName) async {
    await _userDoc?.collection('projects').doc(projectId).update({
      'name': newName,
    });
  }

  Future<void> deleteProject(String projectId) async {
    await _userDoc?.collection('projects').doc(projectId).delete();
  }

  //CRUD LABELS
  Stream<QuerySnapshot>? listenToLabels(String projectId) => _userDoc
      ?.collection('projects')
      .doc(projectId)
      .collection('labels')
      .orderBy('createdAt')
      .snapshots();

  Future<void> addLabel(String projectId, String name) async {
    await _userDoc
        ?.collection('projects')
        .doc(projectId)
        .collection('labels')
        .add({'name': name, 'createdAt': FieldValue.serverTimestamp()});
  }

  Future<void> updateLabel(String projectId, String labelId, String newName) async {
    await _userDoc
    ?.collection('projects')
    .doc(projectId).collection('labels')
    .doc(labelId)
    .update({'name': newName});
  }

  Future<void> deleteLabel(String projectId, String labelId) async {
    await _userDoc
    ?.collection('projects')
    .doc(projectId)
    .collection('labels')
    .doc(labelId).delete();
  }

  //CRUD SAMPLES
  Stream<QuerySnapshot>? listenToSamples(String projectId, String labelId) =>
      _userDoc
          ?.collection('projects')
          .doc(projectId)
          .collection('labels')
          .doc(labelId)
          .collection('samples')
          .orderBy('createdAt')
          .snapshots();

  Future<void> addSample(
    String projectId,
    String labelId,
    String localImagePath,
  ) async {
    await _userDoc
        ?.collection('projects')
        .doc(projectId)
        .collection('labels')
        .doc(labelId)
        .collection('samples')
        .add({
          'imagePath': localImagePath,
          'createdAt': FieldValue.serverTimestamp(),
        });

    showAwesomeNotif(
      title: "Foto Tersimpan",
      body: "Berhasil menambahkan foto",
      imagePath: localImagePath,
    );
  }

  Future<void> deleteSample(
    String projectId,
    String labelId,
    String sampleId,
    String imagePath,
  ) async {
    await _userDoc
        ?.collection('projects')
        .doc(projectId)
        .collection('labels')
        .doc(labelId)
        .collection('samples')
        .doc(sampleId)
        .delete();
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint("Gagal menghapus file: $e");
    }
  }

  //EKSPORT ZIP
  Future<void> exportProjectToZip(String projectId, String projectName) async {
    if (_userDoc == null) return;
    final archive = Archive();
    final labelsSnapshot = await _userDoc!
        .collection('projects')
        .doc(projectId)
        .collection('labels')
        .get();

    for (var labelDoc in labelsSnapshot.docs) {
      final labelName = labelDoc['name'] as String;
      final samplesSnapshot = await labelDoc.reference
          .collection('samples')
          .get();
      int counter = 1;
      for (var sampleDoc in samplesSnapshot.docs) {
        final imagePath = sampleDoc['imagePath'] as String;
        final file = File(imagePath);
        if (await file.exists()) {
          final ext = p.extension(file.path);
          archive.addFile(
            ArchiveFile(
              '$projectName/$labelName/${labelName}_$counter$ext',
              file.lengthSync(),
              await file.readAsBytes(),
            ),
          );
          counter++;
        }
      }
    }

    final tempDir = await getTemporaryDirectory();
    final zipFile = File('${tempDir.path}/$projectName.zip');
    final zipData = ZipEncoder().encode(archive);
    if (zipData != null) {
      await zipFile.writeAsBytes(zipData);
      showAwesomeNotif(
        title: "Eksport Selesai",
        body: "Dataset $projectName.zip siap dikirim!",
      );
      final result = await Share.shareXFiles(
        [XFile(zipFile.path)],
        subject: 'Dataset: $projectName',
        text: 'file ZIP datasetmu $projectName.',
      );

      if (result.status == ShareResultStatus.success) {
        debugPrint('Berhasil');
      }
    }
  }
}
