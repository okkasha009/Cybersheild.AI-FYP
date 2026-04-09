import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/data/models/detection_settings.dart';

class SettingsService {
  SettingsService(this._firestore);

  final FirebaseFirestore _firestore;

  static const String _settingsDoc = 'detection_settings';

  Future<DetectionSettings> loadSettings(String userId) async {
    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc(_settingsDoc)
        .get();

    if (!doc.exists) {
      return DetectionSettings.defaults();
    }

    return DetectionSettings.fromJson(doc.data());
  }

  Future<void> saveSettings(String userId, DetectionSettings settings) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc(_settingsDoc)
        .set({
          ...settings.toJson(),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }
}
