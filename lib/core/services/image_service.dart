import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ImageService {
  // Get a free key at https://api.imgbb.com/
  static const String _apiKey = 'b692441893b49771d12809909d264238';

  static Future<String?> uploadImage(XFile xFile) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.imgbb.com/1/upload?key=$_apiKey'),
      );

      request.files.add(await http.MultipartFile.fromPath('image', xFile.path));

      final response = await request.send();
      if (response.statusCode == 200) {
        final data = await response.stream.bytesToString();
        return jsonDecode(data)['data']['url'];
      }
    } catch (e) {
      print("Upload Error: $e");
    }
    return null;
  }
}