class TraceabilityMediaItemModel {
  final int? id;
  final String mediaType; // IMAGE or VIDEO
  final String fileUrl;
  final String fileName;
  final int? fileSizeBytes;
  final int? durationSeconds;
  final int displayOrder;

  const TraceabilityMediaItemModel({
    this.id,
    required this.mediaType,
    required this.fileUrl,
    required this.fileName,
    this.fileSizeBytes,
    this.durationSeconds,
    this.displayOrder = 0,
  });

  bool get isVideo => mediaType.toUpperCase() == 'VIDEO';
  bool get isImage => !isVideo;

  factory TraceabilityMediaItemModel.fromJson(Map<String, dynamic> json) {
    return TraceabilityMediaItemModel(
      id: (json['id'] as num?)?.toInt(),
      mediaType: json['mediaType'] as String? ?? 'IMAGE',
      fileUrl: json['fileUrl'] as String? ?? '',
      fileName: json['fileName'] as String? ?? 'attachment',
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mediaType': mediaType,
      'fileUrl': fileUrl,
      'fileName': fileName,
      if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
      if (durationSeconds != null) 'durationSeconds': durationSeconds,
      'displayOrder': displayOrder,
    };
  }
}

class TraceabilityStageLogModel {
  final int id;
  final String stage;
  final int stageOrder;
  final String stageLabel;
  final String? facilityName;
  final String? location;
  final String? operatorName;
  final double? outputWeightKg;
  final DateTime? completionDate;
  final double? inputQuantity;
  final double? outputYield;
  final String? inspectionResult;
  final int? unitsProduced;
  final String? notes;
  final String? recordedBy;
  final DateTime? recordedAt;
  final List<TraceabilityMediaItemModel> media;

  const TraceabilityStageLogModel({
    required this.id,
    required this.stage,
    required this.stageOrder,
    required this.stageLabel,
    this.facilityName,
    this.location,
    this.operatorName,
    this.outputWeightKg,
    this.completionDate,
    this.inputQuantity,
    this.outputYield,
    this.inspectionResult,
    this.unitsProduced,
    this.notes,
    this.recordedBy,
    this.recordedAt,
    this.media = const [],
  });

  factory TraceabilityStageLogModel.fromJson(Map<String, dynamic> json) {
    return TraceabilityStageLogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      stage: json['stage'] as String? ?? 'RAW_HARVEST',
      stageOrder: (json['stageOrder'] as num?)?.toInt() ?? 1,
      stageLabel: json['stageLabel'] as String? ?? '1. Raw Cotton Harvest',
      facilityName: json['facilityName'] as String?,
      location: json['location'] as String?,
      operatorName: json['operatorName'] as String?,
      outputWeightKg: (json['outputWeightKg'] as num?)?.toDouble(),
      completionDate: json['completionDate'] != null
          ? DateTime.tryParse(json['completionDate'].toString())
          : null,
      inputQuantity: (json['inputQuantity'] as num?)?.toDouble(),
      outputYield: (json['outputYield'] as num?)?.toDouble(),
      inspectionResult: json['inspectionResult'] as String?,
      unitsProduced: (json['unitsProduced'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      recordedBy: json['recordedBy'] as String?,
      recordedAt: json['recordedAt'] != null
          ? DateTime.tryParse(json['recordedAt'].toString())
          : null,
      media: (json['media'] as List<dynamic>?)
              ?.map(
                (e) => TraceabilityMediaItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
    );
  }
}

class CottonLotModel {
  final int id;
  final String lotCode;
  final String farmOrigin;
  final String? farmLocation;
  final String cottonVariety;
  final double rawWeightKg;
  final double? stapleLengthMm;
  final double? moisturePercent;
  final int? unitsProduced;
  final String currentStage;
  final int currentStageOrder;
  final String currentStageLabel;
  final int? linkedProductId;
  final String? linkedProductSku;
  final String? linkedProductName;
  final String? linkedProductImageUrl;
  final String certificationType;
  final String certificationLabel;
  final String? certificationCode;
  final String? qrBatchCode;
  final DateTime? harvestDate;
  final String? notes;
  final bool active;
  final List<TraceabilityStageLogModel> stageLogs;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CottonLotModel({
    required this.id,
    required this.lotCode,
    required this.farmOrigin,
    this.farmLocation,
    required this.cottonVariety,
    required this.rawWeightKg,
    this.stapleLengthMm,
    this.moisturePercent,
    this.unitsProduced,
    required this.currentStage,
    required this.currentStageOrder,
    required this.currentStageLabel,
    this.linkedProductId,
    this.linkedProductSku,
    this.linkedProductName,
    this.linkedProductImageUrl,
    required this.certificationType,
    required this.certificationLabel,
    this.certificationCode,
    this.qrBatchCode,
    this.harvestDate,
    this.notes,
    required this.active,
    this.stageLogs = const [],
    this.createdAt,
    this.updatedAt,
  });

  bool get isFinished => currentStage == 'FINISHED_PRODUCT';

  factory CottonLotModel.fromJson(Map<String, dynamic> json) {
    return CottonLotModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      lotCode: json['lotCode'] as String? ?? '',
      farmOrigin: json['farmOrigin'] as String? ?? '',
      farmLocation: json['farmLocation'] as String?,
      cottonVariety: json['cottonVariety'] as String? ?? '',
      rawWeightKg: (json['rawWeightKg'] as num?)?.toDouble() ?? 0.0,
      stapleLengthMm: (json['stapleLengthMm'] as num?)?.toDouble(),
      moisturePercent: (json['moisturePercent'] as num?)?.toDouble(),
      unitsProduced: (json['unitsProduced'] as num?)?.toInt(),
      currentStage: json['currentStage'] as String? ?? 'RAW_HARVEST',
      currentStageOrder: (json['currentStageOrder'] as num?)?.toInt() ?? 1,
      currentStageLabel:
          json['currentStageLabel'] as String? ?? '1. Raw Cotton Harvest',
      linkedProductId: (json['linkedProductId'] as num?)?.toInt(),
      linkedProductSku: json['linkedProductSku'] as String?,
      linkedProductName: json['linkedProductName'] as String?,
      linkedProductImageUrl: json['linkedProductImageUrl'] as String?,
      certificationType: json['certificationType'] as String? ?? 'AUDIT_PENDING',
      certificationLabel:
          json['certificationLabel'] as String? ?? 'Audit Pending',
      certificationCode: json['certificationCode'] as String?,
      qrBatchCode: json['qrBatchCode'] as String?,
      harvestDate: json['harvestDate'] != null
          ? DateTime.tryParse(json['harvestDate'].toString())
          : null,
      notes: json['notes'] as String?,
      active: json['active'] as bool? ?? true,
      stageLogs: (json['stageLogs'] as List<dynamic>?)
              ?.map(
                (e) =>
                    TraceabilityStageLogModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class TraceabilityOverviewModel {
  final int activeCottonLots;
  final int distinctFarms;
  final String farmLocationsSummary;
  final double gotsCertifiedPercent;
  final int gotsCertifiedCount;
  final int inProcessingCount;
  final int finishedQrBatchesCount;

  const TraceabilityOverviewModel({
    required this.activeCottonLots,
    required this.distinctFarms,
    required this.farmLocationsSummary,
    required this.gotsCertifiedPercent,
    required this.gotsCertifiedCount,
    required this.inProcessingCount,
    required this.finishedQrBatchesCount,
  });

  factory TraceabilityOverviewModel.fromJson(Map<String, dynamic> json) {
    return TraceabilityOverviewModel(
      activeCottonLots: (json['activeCottonLots'] as num?)?.toInt() ?? 0,
      distinctFarms: (json['distinctFarms'] as num?)?.toInt() ?? 0,
      farmLocationsSummary: json['farmLocationsSummary'] as String? ?? '',
      gotsCertifiedPercent:
          (json['gotsCertifiedPercent'] as num?)?.toDouble() ?? 0.0,
      gotsCertifiedCount: (json['gotsCertifiedCount'] as num?)?.toInt() ?? 0,
      inProcessingCount: (json['inProcessingCount'] as num?)?.toInt() ?? 0,
      finishedQrBatchesCount:
          (json['finishedQrBatchesCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class TraceabilityStageOption {
  final String value;
  final int order;
  final String label;

  const TraceabilityStageOption({
    required this.value,
    required this.order,
    required this.label,
  });

  static const List<TraceabilityStageOption> all = [
    TraceabilityStageOption(
      value: 'RAW_HARVEST',
      order: 1,
      label: '1. Raw Cotton Harvest',
    ),
    TraceabilityStageOption(
      value: 'GINNING_CLEANING',
      order: 2,
      label: '2. Ginning & Cleaning',
    ),
    TraceabilityStageOption(
      value: 'SPINNING_DYEING',
      order: 3,
      label: '3. Combed Spinning',
    ),
    TraceabilityStageOption(
      value: 'HANDLOOM_WEAVING',
      order: 4,
      label: '4. Handloom Weaving',
    ),
    TraceabilityStageOption(
      value: 'QUALITY_INSPECTION',
      order: 5,
      label: '5. Natural Dyeing & Finishing',
    ),
    TraceabilityStageOption(
      value: 'FINISHED_PRODUCT',
      order: 6,
      label: '6. Finished Product & QA Release',
    ),
  ];
}

class CertificationOption {
  final String value;
  final String label;

  const CertificationOption({required this.value, required this.label});

  static const List<CertificationOption> all = [
    CertificationOption(value: 'GOTS', label: 'GOTS Certified'),
    CertificationOption(value: 'OEKO_TEX', label: 'OEKO-TEX'),
    CertificationOption(value: 'FAIR_TRADE', label: 'Fair Trade'),
    CertificationOption(value: 'AUDIT_PENDING', label: 'Audit Pending'),
  ];
}
