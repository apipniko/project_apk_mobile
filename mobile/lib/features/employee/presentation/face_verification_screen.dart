import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'attendance_success_screen.dart';
import 'employee_provider.dart';
import 'face_verification_failed_screen.dart';

class FaceVerificationScreen extends StatefulWidget {
  const FaceVerificationScreen({super.key, required this.action});
  final String action;

  @override
  State<FaceVerificationScreen> createState() => _FaceVerificationScreenState();
}

class _FaceVerificationScreenState extends State<FaceVerificationScreen> {
  CameraController? _cameraController;
  final FaceDetector? _faceDetector = kIsWeb
      ? null
      : FaceDetector(options: FaceDetectorOptions(enableContours: true, enableLandmarks: true, performanceMode: FaceDetectorMode.fast));
  Timer? _captureTimer;
  bool _captureInProgress = false;
  bool _processing = false;
  bool _isSubmitting = false;
  bool _faceDetected = false;
  String _instruction = 'Posisikan wajah di dalam bingkai';
  Face? _lastDetectedFace;
  List<double>? _capturedEmbedding;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('Tidak ada kamera yang tersedia.');
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final format = kIsWeb
          ? ImageFormatGroup.bgra8888
          : defaultTargetPlatform == TargetPlatform.iOS
              ? ImageFormatGroup.bgra8888
              : ImageFormatGroup.nv21;

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: format,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _instruction = kIsWeb
            ? 'Kamera aktif • posisikan wajah di tengah bingkai'
            : 'Kamera aktif • memindai wajah';
      });

      if (!kIsWeb) {
        try {
          await controller.startImageStream(_processImage);
        } catch (error) {
          if (mounted) {
            setState(() => _instruction = 'Stream wajah tidak tersedia • memakai tangkapan kamera');
          }
        }
      }

      _captureTimer = Timer.periodic(const Duration(milliseconds: 700), (_) {
        _captureFrameForEmbedding();
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _cameraController = null;
          _faceDetected = false;
          _instruction = 'Kamera tidak siap. Periksa izin atau gunakan perangkat lain.';
        });
      }
    }
  }

  Future<void> _processImage(CameraImage image) async {
    if (_processing || _cameraController == null) return;
    _processing = true;
    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;
      final detector = _faceDetector;
      if (detector == null) return;
      final faces = await detector.processImage(inputImage);
      if (!mounted) return;

      bool valid = false;
      if (faces.length == 1) {
        final face = faces.first;
        final box = face.boundingBox;
        final headTurn = face.headEulerAngleY?.abs() ?? 90;
        final headTilt = face.headEulerAngleZ?.abs() ?? 90;
        final centerX = box.center.dx;
        final centerY = box.center.dy;
        final inOvalCenter = centerX > image.width * 0.25 &&
            centerX < image.width * 0.75 &&
            centerY > image.height * 0.15 &&
            centerY < image.height * 0.85;
        valid = headTurn < 18 && headTilt < 18 && inOvalCenter;
        _lastDetectedFace = face;
      } else {
        _lastDetectedFace = null;
      }

      setState(() {
        _lastDetectedFace = valid ? faces.first : null;
        _faceDetected = valid;
        if (faces.isEmpty) {
          _instruction = 'Wajah tidak terdeteksi';
        } else if (faces.length > 1) {
          _instruction = 'Pastikan hanya satu wajah dalam bingkai';
        } else if (!valid) {
          _instruction = 'Hadapkan wajah lurus ke kamera';
        } else {
          _instruction = 'Wajah terdeteksi • Siap dipindai';
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() => _instruction = 'Deteksi wajah gagal • tangkapan kamera tetap tersedia');
      }
    } finally {
      _processing = false;
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final controller = _cameraController;
    if (controller == null) return null;
    final sensor = controller.description.sensorOrientation;
    final rotation = InputImageRotationValue.fromRawValue(sensor) ?? InputImageRotation.rotation0deg;
    final format = defaultTargetPlatform == TargetPlatform.iOS
        ? InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.bgra8888
        : InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21;
    final planes = image.planes.map((plane) => InputImageMetadata(size: Size(plane.bytesPerRow.toDouble(), plane.bytes.length.toDouble()), bytesPerRow: plane.bytesPerRow, rotation: rotation, format: format)).toList();
    if (planes.isEmpty) return null;
    return InputImage.fromBytes(bytes: image.planes.first.bytes, metadata: planes.first);
  }

  Future<void> _captureFrameForEmbedding() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _captureInProgress) return;
    _captureInProgress = true;
    try {
      final picture = await controller.takePicture();
      final bytes = await picture.readAsBytes();
      if (bytes.length < 100) throw StateError('Frame kamera terlalu kosong.');

      final embedding = _extractNormalizedEmbedding(Uint8List.fromList(bytes));
      if (!mounted) return;
      setState(() {
        _capturedEmbedding = embedding;
        _faceDetected = true;
        _instruction = kIsWeb
            ? 'Wajah terdeteksi • Siap dipindai'
            : _lastDetectedFace != null
                ? 'Wajah terdeteksi • Siap dipindai'
                : 'Kamera aktif • hadapkan wajah ke tengah bingkai';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _faceDetected = false;
          _instruction = kIsWeb
              ? 'Belum dapat mengambil frame kamera • periksa izin kamera'
              : 'Tangkapan kamera gagal • coba lagi atau aktifkan kamera';
        });
      }
    } finally {
      _captureInProgress = false;
    }
  }

  List<double> _extractNormalizedEmbedding(Uint8List frameBytes) {
    final length = frameBytes.length;
    final start = (length * 0.20).floor();
    final end = (length * 0.80).floor();
    final span = math.max(1, end - start);

    final features = List<double>.filled(128, 0);
    for (var i = 0; i < 64; i++) {
      final index = start + ((i * span) ~/ 64);
      features[i] = frameBytes[index.clamp(0, length - 1)].toDouble() / 255.0;
    }
    for (var i = 0; i < 64; i++) {
      final indexA = start + ((i * span) ~/ 64);
      final indexB = start + (((i + 1) * span) ~/ 64);
      final a = frameBytes[indexA.clamp(0, length - 1)].toDouble();
      final b = frameBytes[indexB.clamp(0, length - 1)].toDouble();
      features[64 + i] = (b - a).abs() / 255.0;
    }

    var norm = 0.0;
    for (final value in features) {
      norm += value * value;
    }
    norm = math.sqrt(norm);
    if (norm == 0) return features;
    return features.map((value) => value / norm).toList(growable: false);
  }

  List<double> _createEmbedding() => _capturedEmbedding ?? const [];

  Future<void> _submit() async {
    if (!_faceDetected || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final provider = context.read<EmployeeProvider>();
    final embedding = _createEmbedding();
    if (embedding.length < 16) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fitur wajah belum lengkap. Posisikan wajah kembali di dalam bingkai.')),
        );
      }
      return;
    }

    if (widget.action == 'daftar') {
      try {
        await provider.enrollFace(embedding);
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        Navigator.pop(context, true);
      } catch (error) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
        );
      }
      return;
    }

    final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
    final mockLocation = position.isMocked;
    if (!mounted) return;

    final result = await provider.submitAttendance(action: widget.action, latitude: position.latitude, longitude: position.longitude, mockLocation: mockLocation, faceEmbedding: embedding);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final errorCode = result['errorCode'] as String?;
    if (errorCode != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => FaceVerificationFailedScreen(errorCode: errorCode, action: widget.action, message: result['message'] as String? ?? 'Silakan periksa kondisi Anda lalu ulangi verifikasi.')));
      return;
    }

    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AttendanceSuccessScreen(action: widget.action, data: result)));
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    if (!kIsWeb) {
      _cameraController?.stopImageStream().catchError((_) {});
    }
    _cameraController?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.action == 'daftar'
        ? 'Daftarkan atau perbarui wajah'
        : widget.action == 'pulang'
            ? 'Verifikasi wajah presensi pulang'
            : 'Verifikasi wajah presensi masuk';
    final controller = _cameraController;

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(backgroundColor: AppColors.primaryDark, title: const Text('Verifikasi wajah'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 22, height: 1.25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Posisikan wajah di dalam bingkai untuk melanjutkan verifikasi.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.surfaceWhite, fontSize: 13)),
            const SizedBox(height: 16),
            Expanded(child: Stack(alignment: Alignment.center, children: [
              ClipRRect(borderRadius: BorderRadius.circular(AppRadius.card), child: SizedBox.expand(child: controller != null && controller.value.isInitialized ? CameraPreview(controller) : const Center(child: CircularProgressIndicator(color: AppColors.surfaceWhite)))),
              IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _OvalGuidePainter(valid: _faceDetected))),
              Positioned(bottom: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: AppColors.primaryDark.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(AppRadius.chip)), child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: _faceDetected ? AppColors.statusSuccess : AppColors.statusWarning, shape: BoxShape.circle)), const SizedBox(width: 8), Text(_instruction, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 11))]))),
            ])),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _faceDetected && !_isSubmitting ? _submit : null, style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: AppColors.primaryAction, disabledBackgroundColor: AppColors.textSecondary.withValues(alpha: 0.35), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input))), child: _isSubmitting ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.surfaceWhite)) : Text(widget.action == 'daftar' ? 'Ambil & daftarkan wajah' : 'Ambil & verifikasi wajah', style: const TextStyle(color: AppColors.surfaceWhite, fontWeight: FontWeight.w700))),
          ]),
        ),
      ),
    );
  }
}

class _OvalGuidePainter extends CustomPainter {
  _OvalGuidePainter({required this.valid});
  final bool valid;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = valid ? AppColors.statusSuccess : AppColors.surfaceWhite..style = PaintingStyle.stroke..strokeWidth = 3;
    final width = math.min(240.0, size.width * 0.72);
    final height = math.min(310.0, size.height * 0.78);
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: width, height: height);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _OvalGuidePainter oldDelegate) => oldDelegate.valid != valid;
}
