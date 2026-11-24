import 'dart:math';

/// Random v4 UUID. Records made offline get their id on the phone so the
/// backend can store them under the same id when they sync (idempotent).
String newUuid() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int from, int to) => b.sublist(from, to).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
}

String dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseDate(Object? v) => v == null || '$v'.isEmpty ? null : DateTime.tryParse('$v');

DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);

/// One crop the farmer is growing (SDS Crop schema, Table 3.9).
class Crop {
  final String id;
  final String? farmPlotId;
  final String? plotName;

  /// App crop name, e.g. 'Wheat' (the API's crop_type).
  final String cropType;
  final String? variety;

  /// Day 0 of the calendar (sowing, or transplanting for vegetables / rice nursery).
  final DateTime sowingDate;
  final DateTime? expectedHarvestDate;
  final DateTime? actualHarvestDate;

  /// SDS enum: sowing | germination | tillering | heading | maturity | harvest.
  final String? growthStage;

  /// healthy | attention | critical
  final String healthStatus;

  /// active | harvested | failed
  final String status;
  final double? areaAcres;
  final String? notes;
  final DateTime createdAt, updatedAt;

  /// True while the change is only on the phone.
  final bool pendingSync;

  const Crop({
    required this.id,
    required this.cropType,
    required this.sowingDate,
    required this.createdAt,
    required this.updatedAt,
    this.farmPlotId,
    this.plotName,
    this.variety,
    this.expectedHarvestDate,
    this.actualHarvestDate,
    this.growthStage,
    this.healthStatus = 'healthy',
    this.status = 'active',
    this.areaAcres,
    this.notes,
    this.pendingSync = false,
  });

  bool get isActive => status == 'active';

  factory Crop.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now();
    return Crop(
      id: '${j['id']}',
      farmPlotId: j['farm_plot_id'] as String?,
      plotName: j['plot_name'] as String?,
      cropType: '${j['crop_type'] ?? ''}',
      variety: j['variety'] as String?,
      sowingDate: parseDate(j['sowing_date']) ?? now,
      expectedHarvestDate: parseDate(j['expected_harvest_date']),
      actualHarvestDate: parseDate(j['actual_harvest_date']),
      growthStage: j['growth_stage'] as String?,
      healthStatus: '${j['health_status'] ?? 'healthy'}',
      status: '${j['status'] ?? 'active'}',
      areaAcres: (j['area_acres'] as num?)?.toDouble(),
      notes: j['notes'] as String?,
      createdAt: parseDate(j['created_at']) ?? now,
      updatedAt: parseDate(j['updated_at']) ?? now,
      pendingSync: j['pending_sync'] == true,
    );
  }

  /// Body for POST/PATCH /api/v1/crops (see module3_crop_advisory_backend.md).
  Map<String, dynamic> toApi() => {
    'id': id,
    'farm_plot_id': farmPlotId,
    'crop_type': cropType,
    'variety': variety,
    'sowing_date': dateOnly(sowingDate),
    'expected_harvest_date': expectedHarvestDate == null ? null : dateOnly(expectedHarvestDate!),
    'actual_harvest_date': actualHarvestDate == null ? null : dateOnly(actualHarvestDate!),
    'growth_stage': growthStage,
    'health_status': healthStatus,
    'status': status,
    'area_acres': areaAcres,
    'notes': notes,
  };

  Map<String, dynamic> toJson() => {
    ...toApi(),
    'plot_name': plotName,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'pending_sync': pendingSync,
  };

  Crop copyWith({
    String? farmPlotId,
    String? plotName,
    String? variety,
    DateTime? sowingDate,
    DateTime? expectedHarvestDate,
    DateTime? actualHarvestDate,
    String? growthStage,
    String? healthStatus,
    String? status,
    double? areaAcres,
    String? notes,
    bool? pendingSync,
  }) => Crop(
    id: id,
    cropType: cropType,
    farmPlotId: farmPlotId ?? this.farmPlotId,
    plotName: plotName ?? this.plotName,
    variety: variety ?? this.variety,
    sowingDate: sowingDate ?? this.sowingDate,
    expectedHarvestDate: expectedHarvestDate ?? this.expectedHarvestDate,
    actualHarvestDate: actualHarvestDate ?? this.actualHarvestDate,
    growthStage: growthStage ?? this.growthStage,
    healthStatus: healthStatus ?? this.healthStatus,
    status: status ?? this.status,
    areaAcres: areaAcres ?? this.areaAcres,
    notes: notes ?? this.notes,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
    pendingSync: pendingSync ?? this.pendingSync,
  );
}

/// Something done in the field (SDS CropAction): an irrigation, a fertiliser
/// dose, a spray, a disease check or a treatment outcome.
class CropAction {
  final String id;
  final String cropId;

  /// irrigation | fertilizer | pesticide | disease_check | treatment | note
  final String type;

  /// The calendar step it completes ('irr_2', 'nut_1'), if any.
  final String? stepId;
  final DateTime? scheduledFor;
  final DateTime completedAt;
  final String? notes;

  /// For disease_check / treatment: the disease and how it went
  /// ('cured' | 'better' | 'same' | 'worse').
  final String? disease;
  final String? outcome;
  final bool pendingSync;

  const CropAction({
    required this.id,
    required this.cropId,
    required this.type,
    required this.completedAt,
    this.stepId,
    this.scheduledFor,
    this.notes,
    this.disease,
    this.outcome,
    this.pendingSync = false,
  });

  factory CropAction.fromJson(Map<String, dynamic> j) => CropAction(
    id: '${j['id']}',
    cropId: '${j['crop_id']}',
    type: '${j['action_type'] ?? j['type'] ?? 'note'}',
    stepId: j['step_id'] as String?,
    scheduledFor: parseDate(j['scheduled_for']),
    completedAt: parseDate(j['completed_at']) ?? DateTime.now(),
    notes: j['notes'] as String?,
    disease: j['disease'] as String?,
    outcome: j['outcome'] as String?,
    pendingSync: j['pending_sync'] == true,
  );

  Map<String, dynamic> toApi() => {
    'id': id,
    'crop_id': cropId,
    'action_type': type,
    'step_id': stepId,
    'scheduled_for': scheduledFor == null ? null : dateOnly(scheduledFor!),
    'completed_at': completedAt.toIso8601String(),
    'notes': notes,
    'disease': disease,
    'outcome': outcome,
  };

  Map<String, dynamic> toJson() => {...toApi(), 'pending_sync': pendingSync};

  CropAction synced() => CropAction(
    id: id,
    cropId: cropId,
    type: type,
    stepId: stepId,
    scheduledFor: scheduledFor,
    completedAt: completedAt,
    notes: notes,
    disease: disease,
    outcome: outcome,
  );
}

/// SDS FR3.5 colours: Red (critical), Amber (warning), Green (clear / info).
enum AlertSeverity { red, amber, green }

AlertSeverity severityFrom(String? s) => switch (s) {
  'red' || 'critical' => AlertSeverity.red,
  'amber' || 'warning' => AlertSeverity.amber,
  _ => AlertSeverity.green,
};

/// A risk alert on the dashboard. Local ones are computed on the phone from
/// the weather and the calendar; server ones come from GET /api/v1/alerts
/// (the backend's 6-hourly jobs, also pushed by FCM).
class CropAlert {
  /// Stable id: the same event keeps the same id, so a dismissal sticks.
  final String id;
  final String? cropId;

  /// weather | frost | heat | rain | wind | dry | pest | stage | stale
  final String type;
  final AlertSeverity severity;
  final Map<String, String> title, message;
  final Map<String, String>? action;
  final DateTime createdAt;
  final DateTime? validUntil;

  /// local | server
  final String source;

  const CropAlert({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.createdAt,
    this.cropId,
    this.action,
    this.validUntil,
    this.source = 'local',
  });

  String titleOf(String lang) => title[lang] ?? title['en'] ?? '';
  String messageOf(String lang) => message[lang] ?? message['en'] ?? '';
  String? actionOf(String lang) => action == null ? null : (action![lang] ?? action!['en']);

  static Map<String, String> _texts(Object? j) {
    if (j is Map) return {for (final e in j.entries) '${e.key}': '${e.value}'};
    return {'en': '${j ?? ''}', 'ur': '${j ?? ''}'};
  }

  factory CropAlert.fromJson(Map<String, dynamic> j) => CropAlert(
    id: '${j['id']}',
    cropId: j['crop_id'] as String?,
    type: '${j['alert_type'] ?? j['type'] ?? 'weather'}',
    severity: severityFrom(j['severity'] as String?),
    title: _texts(j['title']),
    message: _texts(j['message']),
    action: j['action'] == null ? null : _texts(j['action']),
    createdAt: parseDate(j['created_at']) ?? DateTime.now(),
    validUntil: parseDate(j['valid_until']),
    source: '${j['source'] ?? 'server'}',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'crop_id': cropId,
    'alert_type': type,
    'severity': severity.name,
    'title': title,
    'message': message,
    'action': action,
    'created_at': createdAt.toIso8601String(),
    'valid_until': validUntil?.toIso8601String(),
    'source': source,
  };
}

/// A dismissed alert, kept in the notification log (SDS FR3.5).
class DismissedAlert {
  final String alertId;
  final DateTime dismissedAt;
  final String title;
  final String severity;
  const DismissedAlert(this.alertId, this.dismissedAt, this.title, this.severity);

  factory DismissedAlert.fromJson(Map<String, dynamic> j) => DismissedAlert(
    '${j['alert_id']}',
    parseDate(j['dismissed_at']) ?? DateTime.now(),
    '${j['title'] ?? ''}',
    '${j['severity'] ?? 'green'}',
  );

  Map<String, dynamic> toJson() => {
    'alert_id': alertId,
    'dismissed_at': dismissedAt.toIso8601String(),
    'title': title,
    'severity': severity,
  };
}
