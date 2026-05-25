import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_secrets.dart';

class AiBannerService {
  static Future<String> generateAndPublish(String productName) async {
    // Step 1: Call Gemini Imagen 3 REST API directly
    // (google_generative_ai package v0.4.7 does not support image generation)
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-002:predict?key=$geminiApiKey',
    );

    final body = jsonEncode({
      "instances": [
        {
          "prompt":
              'A beautiful, cinematic, premium promotional marketing banner for a high-end dairy shop called Sawant Dairy, specifically showcasing their product: $productName. '
              'The image should be vibrant, appetizing, and modern with rich colors. '
              'Horizontal landscape format. Photorealistic, high-quality, no text in image.'
        }
      ],
      "parameters": {
        "sampleCount": 1,
        "aspectRatio": "16:9",
      }
    });

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API error ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    final b64 = decoded['predictions']?[0]?['bytesBase64Encoded'] as String?;
    if (b64 == null) {
      throw Exception('No image returned from Gemini. Response: ${response.body}');
    }

    final Uint8List imageBytes = base64Decode(b64);

    // Step 2: Upload to Firebase Storage
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('banners/${DateTime.now().millisecondsSinceEpoch}.png');

    final uploadTask = await storageRef.putData(
      imageBytes,
      SettableMetadata(contentType: 'image/png'),
    );

    final downloadUrl = await uploadTask.ref.getDownloadURL();

    // Step 3: Publish to Firestore
    await FirebaseFirestore.instance.collection('app_settings').doc('banner').set({
      'title': productName,
      'subtitle': 'Now available at Sawant Dairy — Reserve yours today!',
      'imageUrl': downloadUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return downloadUrl;
  }
}
