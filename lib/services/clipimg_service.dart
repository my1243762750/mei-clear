import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class IdPhotoResult {
  final String? imgName;
  final String? imageBase64;
  final String? downloadUrl;

  IdPhotoResult({this.imgName, this.imageBase64, this.downloadUrl});
}

class ClipImgService {
  static const _colorMap = {
    'white': '#FFFFFF',
    'red': '#FF0000',
    'dark_red': '#CC0000',
    'blue': '#438EDB',
    'tint': '#4DB8FF',
    'dark_blue': '#003399',
    'gray': '#999999',
  };

  static String _resolveColor(String color) {
    final hex = _colorMap[color];
    if (hex != null) return hex;
    if (color.contains(',')) return color.split(',')[0].trim();
    return color.startsWith('#') ? color : '#$color';
  }

  static Future<IdPhotoResult> createIdPhoto({
    required String apiKey,
    required File imageFile,
    int width = 295,
    int height = 413,
    String color = 'white',
    String filetype = 'jpg',
  }) async {
    final bytes = await imageFile.readAsBytes();
    final base64File = base64Encode(bytes);

    final hexColor = _resolveColor(color);
    final colorName = _colorMap[color] != null ? color : 'custom';

    final payload = {
      'file': base64File,
      'width': width,
      'height': height,
      'color': [
        {'name': colorName, 'start_color': hexColor},
      ],
      'file_format': filetype == 'png' ? 0 : 1,
      'dpi': 300,
    };

    final response = await http.post(
      Uri.parse('https://www.clipimg.com/api/idphoto/make'),
      headers: {
        'X-API-KEY': apiKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    final json = jsonDecode(response.body) as Map<String, dynamic>;

    if (json['code'] != 0) {
      throw Exception(json['msg'] ?? '制作证件照失败');
    }

    final item = (json['data']?['filenames'] as List?)?.firstOrNull;
    if (item == null) {
      throw Exception('制作结果为空');
    }

    // 获取预览图
    String? previewBase64;
    final previewUrl = item['preview_url'] as String?;
    if (previewUrl != null) {
      final previewRes = await http.get(Uri.parse(previewUrl));
      if (previewRes.statusCode == 200) {
        previewBase64 = base64Encode(previewRes.bodyBytes);
      }
    }

    return IdPhotoResult(
      imgName: item['img_name'] as String?,
      imageBase64: previewBase64,
      downloadUrl: item['download_url'] as String?,
    );
  }

  static Future<IdPhotoResult> changeClothes({
    required String apiKey,
    required String imgName,
    int clothesId = 1,
    String bgColor = 'white',
    String filetype = 'jpg',
  }) async {
    // 解析背景色
    String bgHex = '#FFFFFF';
    String? encColor;

    if (bgColor.contains(',')) {
      final parts = bgColor.split(',');
      bgHex = parts[0].trim();
      encColor = parts[1].trim();
    } else {
      bgHex = _colorMap[bgColor] ?? (bgColor.startsWith('#') ? bgColor : '#$bgColor');
    }

    final payload = <String, dynamic>{
      'img_name': imgName,
      'clothes_id': clothesId,
      'bg_color': bgHex,
      'file_format': filetype == 'png' ? 0 : 1,
    };

    if (encColor != null) {
      payload['enc_color'] = encColor;
    }

    final response = await http.post(
      Uri.parse('https://www.clipimg.com/api/idphoto/change_clothes'),
      headers: {
        'X-API-KEY': apiKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    final json = jsonDecode(response.body) as Map<String, dynamic>;

    if (json['code'] != 0) {
      throw Exception(json['msg'] ?? '换装失败');
    }

    // 获取预览图
    String? previewBase64;
    final previewUrl = json['data']?['preview_url'] as String?;
    if (previewUrl != null) {
      final previewRes = await http.get(Uri.parse(previewUrl));
      if (previewRes.statusCode == 200) {
        previewBase64 = base64Encode(previewRes.bodyBytes);
      }
    }

    return IdPhotoResult(
      imgName: json['data']?['img_name'] as String?,
      imageBase64: previewBase64,
      downloadUrl: json['data']?['download_url'] as String?,
    );
  }

  static Future<Uint8List> download({
    required String apiKey,
    required String downloadUrl,
  }) async {
    final response = await http.post(
      Uri.parse(downloadUrl),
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
