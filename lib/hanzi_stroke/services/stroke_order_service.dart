import 'package:http/http.dart' as http;
import 'package:stroke_order_animator/stroke_order_animator.dart';

class StrokeOrderService {
  StrokeOrderService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  Future<StrokeOrder> loadCharacter(String character) async {
    final json = await downloadStrokeOrder(character, _client);
    return StrokeOrder(json);
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
