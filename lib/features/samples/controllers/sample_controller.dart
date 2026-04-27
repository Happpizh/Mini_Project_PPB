import '../../../core/services/firebase_service.dart';

class SampleController {
  Future<void> deleteSample(String projectId, String labelId, String sampleId, String imagePath) async {
    await firebaseService.deleteSample(projectId, labelId, sampleId, imagePath);
  }
}