
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/online_user_model.dart';

class ApiService {
  static const String apiUrl =
      'https://jsonplaceholder.typicode.com/users';

  Future<List<OnlineUserModel>> fetchUsers() async {
    final response = await http
        .get(Uri.parse(apiUrl))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      return data.map((user) {
        return OnlineUserModel.fromJson(
          user as Map<String, dynamic>,
        );
      }).toList();
    } else {
      throw Exception(
        'Failed to retrieve users: ${response.statusCode}',
      );
    }
  }
}
