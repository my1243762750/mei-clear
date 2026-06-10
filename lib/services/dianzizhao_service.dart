import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class IdPhotoResult {
  final String photoid;
  final String? imageBase64;

  IdPhotoResult({required this.photoid, this.imageBase64});
}

class DianZiZhaoService {
  static const _base = 'https://www.dianzizhao.com/api/open';

  static Future<IdPhotoResult> createIdPhoto({
    required String apiKey,
    required File imageFile,
    int width = 295,
    int height = 413,
    String color = 'white',
    String filetype = 'jpg',
  }) async {
    final uri = Uri.parse('$_base/idphoto?type=preview');
    final request = http.MultipartRequest('POST', uri);
    request.headers['X-API-KEY'] = apiKey;
    request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));
    request.fields['width'] = '$width';
    request.fields['height'] = '$height';
    request.fields['color'] = color;
    request.fields['filetype'] = filetype;

    final response = await request.send();
    final body = await response.stream.bytesToString();
    final json = jsonDecode(body) as Map<String, dynamic>;

    if (json['code'] != 0) {
      throw Exception(json['msg'] ?? '制作证件照失败');
    }
    if (json['photoid'] == null) {
      throw Exception('接口未返回 photoid');
    }

    return IdPhotoResult(
      photoid: json['photoid'] as String,
      imageBase64: json['image'] as String?,
    );
  }

  static Future<IdPhotoResult> changeClothes({
    required String apiKey,
    required String photoid,
    int clothesId = 1,
    int width = 295,
    int height = 413,
    String color = 'white',
    String filetype = 'jpg',
  }) async {
    final uri = Uri.parse('$_base/changeclothes');
    final response = await http.post(
      uri,
      headers: {
        'X-API-KEY': apiKey,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'photoid': photoid,
        'clothes_id': '$clothesId',
        'width': '$width',
        'height': '$height',
        'color': color,
        'filetype': filetype,
      },
    );

    final json = jsonDecode(response.body) as Map<String, dynamic>;

    if (json['code'] != 0) {
      throw Exception(json['msg'] ?? '换装失败');
    }

    return IdPhotoResult(
      photoid: json['photoid'] as String,
      imageBase64: json['image'] as String?,
    );
  }

  static Future<Uint8List> download({
    required String apiKey,
    required String photoid,
    String type = 'clothes',
  }) async {
    final uri = Uri.parse('$_base/$type/download?photoid=$photoid');
    final response = await http.get(
      uri,
      headers: {'X-API-KEY': apiKey},
    );

    if (response.statusCode != 200 && response.statusCode != 206) {
      try {
        final msg = jsonDecode(response.body)['msg'] ?? response.reasonPhrase;
        throw Exception('下载失败: $msg');
      } catch (_) {
        throw Exception('下载失败 (${response.statusCode})');
      }
    }

    return response.bodyBytes;
  }
}
