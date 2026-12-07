import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/services/pcos_api_service.dart';

void main() {
  group('PcosResult.fromJson', () {
    test('parses the model accuracy reported by the backend', () {
      final result = PcosResult.fromJson({
        'prediction': 'No PCOS Detected',
        'pcos_probability': 0.42,
        'model_used': 'LogisticRegression',
        'model_accuracy': 0.9134,
      });

      expect(result.prediction, 'No PCOS Detected');
      expect(result.pcosProbability, closeTo(0.42, 1e-9));
      expect(result.modelUsed, 'LogisticRegression');
      expect(result.modelAccuracy, closeTo(0.9134, 1e-9));
    });

    test('leaves model accuracy null on an older backend', () {
      final result = PcosResult.fromJson({
        'prediction': 'No PCOS Detected',
        'pcos_probability': 0.42,
        'model_used': 'XGBoost',
      });

      expect(result.modelAccuracy, isNull);
    });
  });
}
