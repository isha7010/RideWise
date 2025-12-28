import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceConfirmPage extends StatefulWidget {
  const FaceConfirmPage({super.key});

  @override
  State<FaceConfirmPage> createState() => _FaceConfirmPageState();
}

class _FaceConfirmPageState extends State<FaceConfirmPage> {
  CameraController? _cameraController;
  FaceDetector? _faceDetector;
  bool _initializing = true;
  bool _processing = false;
  bool _isWebPlatform = false;

  @override
  void initState() {
    super.initState();
    _isWebPlatform = kIsWeb;
    if (!_isWebPlatform) {
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
        ),
      );
    }
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      final controller = CameraController(front, ResolutionPreset.low, enableAudio: false);
      await controller.initialize();
      setState(() {
        _cameraController = controller;
        _initializing = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera error: $e')),
      );
      Navigator.pop(context, false);
    }
  }

  Future<void> _captureAndDetect() async {
    if (_processing) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    
    try {
      setState(() => _processing = true);
      
      if (_isWebPlatform) {
        // For web platform, simulate face detection after a short delay
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        Navigator.pop(context, true);
        return;
      }
      
      // For mobile platforms, use actual face detection
      final file = await controller.takePicture();
      final inputImage = InputImage.fromFilePath(file.path);
      final faces = await _faceDetector!.processImage(inputImage);
      
      if (!mounted) return;
      if (faces.isNotEmpty) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No face detected. Please try again.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to capture: $e')),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  void dispose() {
    _faceDetector?.close();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Face Confirmation')),
      body: _initializing
          ? const Center(child: CircularProgressIndicator())
          : _isWebPlatform
              ? _buildWebFallback()
              : _buildCameraView(),
    );
  }

  Widget _buildWebFallback() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.face,
              size: 80,
              color: Colors.white70,
            ),
            const SizedBox(height: 24),
            const Text(
              'Face Confirmation',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Face detection is not available on web platform.\nClick confirm to proceed.',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _processing ? null : _captureAndDetect,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 50),
              ),
              child: Text(_processing ? 'Processing...' : 'Confirm Identity'),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    final controller = _cameraController!;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxWidth / controller.value.aspectRatio,
                  child: CameraPreview(controller),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton(
                  onPressed: _processing ? null : _captureAndDetect,
                  child: Text(_processing ? 'Processing…' : 'Confirm with Face'),
                ),
              ),
            )
          ],
        );
      },
    );
  }
}


