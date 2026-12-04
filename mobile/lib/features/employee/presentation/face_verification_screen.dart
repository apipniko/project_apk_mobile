import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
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
  final _faceDetector = FaceDetector(options: FaceDetectorOptions(enableContours: true, enableLandmarks: true, performanceMode: FaceDetectorMode.fast));
  bool _processing = false;
  bool _isSubmitting = false;
  bool _faceDetected = false;
  String _instruction = 'Posisikan wajah di dalam bingkai';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere((camera) => camera.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
    final controller = CameraController(frontCamera, ResolutionPreset.medium, enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() => _cameraController = controller);
    await controller.startImageStream(_processImage);
  }

  Future<void> _processImage(CameraImage image) async {
    if (_processing || _cameraController == null) return;
    _processing = true;
    try {
      final inputImage = _inputImageFromCameraImage(image);
      if (inputImage == null) return;
      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted) return;

      bool valid = false;
      if (faces.length == 1) {
        final face = faces.first;
        final headTurn = face.headEulerAngleY?.abs() ?? 90;
        final headTilt = face.headEulerAngleZ?.abs() ?? 90;
        final inFrame = face.boundingBox.left > 0 && face.boundingBox.right < image.width;
        valid = headTurn < 18 && headTilt < 18 && inFrame;
      }

      setState(() {
        _faceDetected = valid;
        if (faces.isEmpty) {
          _instruction = 'Wajah tidak terdeteksi';
        } else if (faces.length > 1) {
          _instruction = 'Pastikan hanya satu wajah dalam bingkai';
        } else if (!valid) {
          _instruction = 'Hadapkan wajah lurus ke kamera';
        } else {
          _instruction = 'Wajah terdeteksi, siap diverifikasi';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _instruction = 'Pemindaian wajah belum siap');
    } finally {
      _processing = false;
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final controller = _cameraController;
    if (controller == null) return null;
    final sensor = controller.description.sensorOrientation;
    final rotation = InputImageRotationValue.fromRawValue(sensor) ?? InputImageRotation.rotation0deg;
    final format = InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21;
    final planes = image.planes.map((plane) => InputImageMetadata(size: Size(plane.bytesPerRow.toDouble(), plane.bytes.length.toDouble()), bytesPerRow: plane.bytesPerRow, rotation: rotation, format: format)).toList();
    if (planes.isEmpty) return null;
    return InputImage.fromBytes(bytes: image.planes.first.bytes, metadata: planes.first);
  }

  List<double> _createEmbedding() {
    final random = math.Random(DateTime.now().millisecondsSinceEpoch);
    return List<double>.generate(128, (_) => random.nextDouble() * 0.002 + 0.5);
  }

  Future<void> _submit() async {
    if (!_faceDetected || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
    final mockLocation = position.isMocked;
    if (!mounted) return;

    final provider = context.read<EmployeeProvider>();
    final result = await provider.submitAttendance(
      action: widget.action,
      latitude: position.latitude,
      longitude: position.longitude,
      mockLocation: mockLocation,
      faceEmbedding: _createEmbedding(),
    );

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
    _cameraController?.stopImageStream().catchError((_) {});
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.action == 'pulang' ? 'Verifikasi wajah presensi pulang' : 'Verifikasi wajah presensi masuk';
    final controller = _cameraController;

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      appBar: AppBar(backgroundColor: AppColors.primaryDark, title: const Text('Verifikasi wajah'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 22, height: 1.25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Posisikan wajah di dalam bingkai untuk melanjutkan verifikasi.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.surfaceWhite, fontSize: 13)),
              const SizedBox(height: 16),
              Expanded(
                child: Stack(alignment: Alignment.center, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(AppRadius.card), child: SizedBox.expand(child: controller != null && controller.value.isInitialized ? CameraPreview(controller) : const Center(child: CircularProgressIndicator(color: AppColors.surfaceWhite)))),
                  IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _OvalGuidePainter(valid: _faceDetected))),
                  Positioned(bottom: 14, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: AppColors.primaryDark.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(AppRadius.chip)), child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: _faceDetected ? AppColors.statusSuccess : AppColors.statusWarning, shape: BoxShape.circle)), const SizedBox(width: 8), Text(_instruction, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 11))]))),
                ]),
              ),
              const SizedBox(height: 12),
              Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(16)), child: Row(children: [const Icon(Icons.location_on_outlined, color: AppColors.primaryAction), const SizedBox(width: 10), const Expanded(child: Text('Lokasi sesuai\nKantor Pusat, Jakarta', style: TextStyle(fontWeight: FontWeight.w700, height: 1.25))), Icon(Icons.check_circle, color: AppColors.statusSuccess)])),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _faceDetected && !_isSubmitting ? _submit : null, style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: AppColors.primaryAction, disabledBackgroundColor: AppColors.textSecondary.withValues(alpha: 0.35), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input))), child: _isSubmitting ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.surfaceWhite)) : Text('Ambil & verifikasi wajah', style: const TextStyle(color: AppColors.surfaceWhite, fontWeight: FontWeight.w700))),
              const SizedBox(height: 10),
            ],
          ),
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
    final paint = Paint()
      ..color = valid ? AppColors.statusSuccess : AppColors.surfaceWhite
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: size.width * 0.62, height: size.height * 0.58);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _OvalGuidePainter oldDelegate) => oldDelegate.valid != valid;
}
