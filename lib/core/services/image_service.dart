import 'dart:convert';
import 'package:flutter/foundation.dart'; // For debugPrint
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ImageService {
  // 1. Made static so the static upload method can access it
  static final String _apiKey = dotenv.env['IMGBB_API_KEY'] ?? "";

  static Future<String?> uploadImage(XFile xFile) async {
    // 2. Safety Check: Ensure the key isn't empty
    if (_apiKey.isEmpty) {
      debugPrint("ERROR: ImgBB API Key is missing. Check your .env file.");
      return null;
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.imgbb.com/1/upload?key=$_apiKey'),
      );

      // 3. Attach the image file
      request.files.add(await http.MultipartFile.fromPath('image', xFile.path));

      // 4. Send the request
      final response = await request.send();

      if (response.statusCode == 200) {
        final responseData = await response.stream.bytesToString();
        final Map<String, dynamic> decodedData = jsonDecode(responseData);

        // Return the direct URL of the uploaded image
        return decodedData['data']['url'];
      } else {
        debugPrint("Upload Failed: Status Code ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("CRITICAL_UPLOAD_ERROR: $e");
    }
    return null;
  }
}