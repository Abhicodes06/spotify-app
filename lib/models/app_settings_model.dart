import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/safety.dart';

class AppSettingsModel {
  AppSettingsModel({
    required this.appName,
    required this.bannerImageUrl,
    required this.premiumMessage,
    this.maintenanceMode = false,
    Map<String, dynamic>? extra,
  }) : extra = Map<String, dynamic>.from(extra ?? const {});

  final String appName;
  final String bannerImageUrl;
  final String premiumMessage;
  final bool maintenanceMode;
  /// Unknown fields preserved for forward compatibility.
  final Map<String, dynamic> extra;

  factory AppSettingsModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});
    final knownKeys = {'appName', 'bannerImageUrl', 'premiumMessage', 'maintenanceMode'};
    final extra = Map<String, dynamic>.fromEntries(
      data.entries.where((e) => !knownKeys.contains(e.key)),
    );
    return AppSettingsModel(
      appName: parseString(data['appName'], 'SoundWave'),
      bannerImageUrl: parseString(data['bannerImageUrl']),
      premiumMessage: parseString(data['premiumMessage']),
      maintenanceMode: parseBool(data['maintenanceMode']),
      extra: extra,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'appName': appName,
        'bannerImageUrl': bannerImageUrl,
        'premiumMessage': premiumMessage,
        'maintenanceMode': maintenanceMode,
        ...extra,
      };
}
