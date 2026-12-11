import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:paqueteria_front/core/api_client.dart';

void main() {
  test('uses the URL_BACKEND value loaded from the environment', () {
    dotenv.loadFromString(
      envString: 'URL_BACKEND=http://api.example.test:8080',
    );

    expect(ApiClient.dio.options.baseUrl, 'http://api.example.test:8080');
  });
}
