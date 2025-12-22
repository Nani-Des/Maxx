import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/utils/api_config.dart';

class AnnouncementService {
  static Future<Map<String, dynamic>> getAnnouncements({String? audience}) async {
    try {
      final uri = audience != null
          ? Uri.parse('${ApiConfig.url}/api/announcement?audience=$audience')
          : Uri.parse('${ApiConfig.url}/api/announcement');

      final response = await http.get(
        uri,
        headers: await ApiConfig.getHeaders(),
      );

      if (response.statusCode == 200) {
        final decodedResponse = jsonDecode(response.body);
        return decodedResponse;
      } else {
        throw Exception('Failed to load announcements');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> createAnnouncement(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.url}/api/announcement'),
        headers: await ApiConfig.getHeaders(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create announcement');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> updateAnnouncement(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.url}/api/announcement/$id'),
        headers: await ApiConfig.getHeaders(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update announcement');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<void> deleteAnnouncement(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.url}/api/announcement/$id'),
        headers: await ApiConfig.getHeaders(),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete announcement');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}
