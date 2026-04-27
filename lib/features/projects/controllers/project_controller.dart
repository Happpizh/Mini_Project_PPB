import '../../../core/services/firebase_service.dart';

class ProjectController {
  Future<void> saveProject(String? id, String name) async {
    if (name.trim().isEmpty) return;
    if (id == null) {
      await firebaseService.addProject(name.trim());
    } else {
      await firebaseService.updateProject(id, name.trim());
    }
  }

  void deleteProject(String id) => firebaseService.deleteProject(id);
  void exportProject(String id, String name) => firebaseService.exportProjectToZip(id, name);
  void signOut() => firebaseService.signOut();
}