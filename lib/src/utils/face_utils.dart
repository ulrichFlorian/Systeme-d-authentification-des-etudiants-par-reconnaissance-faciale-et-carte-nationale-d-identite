import 'dart:io';
import 'package:image/image.dart' as img;

class FaceUtils {
  static Future<File> correctImageOrientation(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return imageFile;
    final orientedImage = img.bakeOrientation(image);
    return await imageFile.writeAsBytes(img.encodeJpg(orientedImage, quality: 85));
  }

  static bool isImageQualityAcceptable(img.Image image, double threshold) {
    final luminance = _calculateLuminance(image);
    final contrast = _calculateContrast(image);
    final sharpness = _calculateSharpness(image);
    final quality = (luminance * 0.4 + contrast * 0.3 + sharpness * 0.3).clamp(0.0, 1.0);
    return quality >= threshold;
  }

  static double _calculateLuminance(img.Image image) {
    double sum = 0;
    for (final pixel in image.data!) {
      sum += (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b) / 255;
    }
    return sum / image.data!.length;
  }

  static double _calculateContrast(img.Image image) {
    final histogram = List<int>.filled(256, 0);
    for (final pixel in image.data!) {
      final luminance = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b).toInt();
      histogram[luminance]++;
    }
    int min = 255, max = 0;
    for (var i = 0; i < 256; i++) {
      if (histogram[i] > 0) {
        if (i < min) min = i;
        if (i > max) max = i;
      }
    }
    return (max - min) / 255;
  }

  static double _calculateSharpness(img.Image image) {
    if (image.width < 3 || image.height < 3) return 0.5;
    double sum = 0;
    for (var y = 1; y < image.height - 1; y++) {
      for (var x = 1; x < image.width - 1; x++) {
        final top = image.getPixel(x, y - 1);
        final bottom = image.getPixel(x, y + 1);
        final left = image.getPixel(x - 1, y);
        final right = image.getPixel(x + 1, y);
        final dx = (right.r - left.r).abs();
        final dy = (bottom.r - top.r).abs();
        sum += (dx + dy) / 510;
      }
    }
    return sum / ((image.width - 2) * (image.height - 2));
  }
}