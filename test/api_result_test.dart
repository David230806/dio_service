import 'package:dio_service/dio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiResult', () {
    test('success should set data and isSuccess true', () {
      const result = ApiResult.success(42, statusCode: 200);
      expect(result.isSuccess, isTrue);
      expect(result.data, 42);
      expect(result.error, isNull);
      expect(result.statusCode, 200);
    });

    test('failure should set error and isSuccess false', () {
      const result = ApiResult.failure('boom', statusCode: 500);
      expect(result.isSuccess, isFalse);
      expect(result.data, isNull);
      expect(result.error, 'boom');
      expect(result.statusCode, 500);
    });
  });
}
