import 'dart:ui';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_litert/native.dart';
import 'package:image/image.dart' as img;

class FaceEmbeddingService {
  FaceEmbeddingService._();

  static final FaceEmbeddingService instance = FaceEmbeddingService._();

  Interpreter? _interpreter;

  Future<void> initialize() async {
    if (_interpreter != null) return;
    if (kIsWeb) {
      throw UnsupportedError('Inferensi wajah native tidak tersedia pada Flutter Web.');
    }
    _interpreter = await Interpreter.fromAsset(
      'assets/models/rawan_facenet.tflite',
      options: InterpreterOptions()..threads = 4,
    );
  }

  Future<List<double>> createEmbedding({
    required Uint8List jpegBytes,
    Rect? faceBox,
    Size? frameSize,
  }) async {
    await initialize();

    final decoded = img.decodeImage(jpegBytes);
    if (decoded == null) {
      throw StateError('Gambar wajah tidak dapat dibaca.');
    }

    var oriented = img.bakeOrientation(decoded);
    if (faceBox != null && frameSize != null) {
      final scaleX = oriented.width / frameSize.width;
      final scaleY = oriented.height / frameSize.height;
      final padding = 0.18;
      var left = (faceBox.left - faceBox.width * padding) * scaleX;
      var top = (faceBox.top - faceBox.height * padding) * scaleY;
      var width = faceBox.width * (1 + padding * 2) * scaleX;
      var height = faceBox.height * (1 + padding * 2) * scaleY;

      left = left.clamp(0, oriented.width - 1).toDouble();
      top = top.clamp(0, oriented.height - 1).toDouble();
      width = width.clamp(1, oriented.width - left).toDouble();
      height = height.clamp(1, oriented.height - top).toDouble();
      oriented = img.copyCrop(
        oriented,
        x: left.round(),
        y: top.round(),
        width: width.round(),
        height: height.round(),
      );
    } else {
      final side = oriented.width < oriented.height ? oriented.width : oriented.height;
      oriented = img.copyCrop(
        oriented,
        x: ((oriented.width - side) / 2).round(),
        y: ((oriented.height - side) / 2).round(),
        width: side,
        height: side,
      );
    }

    oriented = img.copyResize(
      oriented,
      width: 160,
      height: 160,
      interpolation: img.Interpolation.linear,
    );

    final input = List.generate(
      1,
      (_) => List.generate(
        160,
        (y) => List.generate(
          160,
          (x) {
            final pixel = oriented.getPixel(x, y);
            return <double>[
              (pixel.r.toDouble() - 127.5) / 127.5,
              (pixel.g.toDouble() - 127.5) / 127.5,
              (pixel.b.toDouble() - 127.5) / 127.5,
            ];
          },
        ),
      ),
    );

    final output = List.generate(1, (_) => List<double>.filled(512, 0));
    _interpreter!.run(input, output);

    final embedding = output.first;
    var norm = 0.0;
    for (final value in embedding) {
      norm += value * value;
    }
    norm = norm == 0 ? 1 : math.sqrt(norm);

    return embedding.map((value) => value / norm).toList(growable: false);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
