import 'dart:convert';
import 'dart:io';

import 'package:nashonuma_ai/core/ml/forest_model.dart';
import 'package:nashonuma_ai/core/ml/screening_service.dart';

ForestModel _load(ScreeningVariant v) => ForestModel.fromJson(
    jsonDecode(File('${ScreeningService.assetDir}/${v.fileName}').readAsStringSync()) as Map<String, dynamic>);

/// The real exported models, read synchronously from disk (works in fake-async tests).
final ScreeningService testScreening = ScreeningService(
  full: _load(ScreeningVariant.full),
  muac: _load(ScreeningVariant.muac),
);
