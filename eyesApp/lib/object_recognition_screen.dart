import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';

class ObjectRecognitionScreen extends StatefulWidget {
  const ObjectRecognitionScreen({super.key});

  @override
  State<ObjectRecognitionScreen> createState() => _ObjectRecognitionScreenState();
}

class _ObjectRecognitionScreenState extends State<ObjectRecognitionScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  final FlutterTts flutterTts = FlutterTts();
  bool _isCameraInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeCamera();
    Future.delayed(const Duration(seconds: 1), () {
      _speak("شاشة التعرف على الأغراض. وجه الكاميرا نحو الغرض الذي تريد التعرف عليه");
    });
  }

  Future<void> _initializeTts() async {
    await flutterTts.setLanguage("ar-SA");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5);
  }

  Future<void> _speak(String message) async {
    await flutterTts.speak(message);
  }

  Future<void> _initializeCamera() async {
    _cameras = await availableCameras();
    if (_cameras != null && _cameras!.isNotEmpty) {
      _cameraController = CameraController(
        _cameras![0], // اختيار الكاميرا الخلفية
        ResolutionPreset.high,
      );
      await _cameraController!.initialize();
      setState(() {
        _isCameraInitialized = true;
      });
    } else {
      _speak("لم يتم العثور على كاميرا متاحة");
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التعرف على الأغراض'),
      ),
      body: _isCameraInitialized
          ? Stack(
              children: [
                CameraPreview(_cameraController!),
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: ElevatedButton(
                    onPressed: () {
                      _speak("جاري التعرف على الغرض..."); // هنا يمكن إضافة منطق التعرف على الأغراض لاحقًا
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: const Color(0xFF9C27B0),
                    ),
                    child: const Text(
                      'التعرف على الغرض',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
              ],
            )
          : const Center(
              child: CircularProgressIndicator(),
            ),
    );
  }
}