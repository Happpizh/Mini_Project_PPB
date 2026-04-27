import '../../../core/services/firebase_service.dart';

class LabelController {
  Future<void> saveLabel(String projectId, String? labelId, String name) async {
    if (name.trim().isEmpty) return;
    
    if (labelId == null) {
      await firebaseService.addLabel(projectId, name.trim());
    } else {
      await firebaseService.updateLabel(projectId, labelId, name.trim());
    }
  }

  void deleteLabel(String projectId, String labelId) {
    firebaseService.deleteLabel(projectId, labelId);
  }

  Future<void> saveSample(String projectId, String labelId, String imagePath) async {
    await firebaseService.addSample(projectId, labelId, imagePath);
  }
}