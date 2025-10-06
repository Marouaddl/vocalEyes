import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart'; // ✅ لإضافة تشغيل الصوت

class CurrencyRecognitionScreen extends StatefulWidget {
  const CurrencyRecognitionScreen({super.key});

  @override
  State<CurrencyRecognitionScreen> createState() => _CurrencyRecognitionScreenState();
}

class _CurrencyRecognitionScreenState extends State<CurrencyRecognitionScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  final FlutterTts flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer(); // ✅ audioplayers
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  String _statusMessage = 'جاهز للتعرف';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    await flutterTts.setLanguage("ar-SA");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.4);
  }

  Future<void> _speak(String message) async {
    await flutterTts.speak(message);
  }

  Future<void> _initializeCamera() async {
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() => _statusMessage = 'يجب منح إذن الكاميرا');
        return;
      }

      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() => _statusMessage = 'لا توجد كاميرا');
        return;
      }

      _cameraController = CameraController(
        _cameras![0],
        ResolutionPreset.high,
      );

      await _cameraController!.initialize();
      
      setState(() {
        _isCameraInitialized = true;
        _statusMessage = 'جاهز للتعرف على العملات';
      });

    } catch (e) {
      setState(() => _statusMessage = 'خطأ في الكاميرا: $e');
    }
  }

  Future<void> _recognizeCurrency() async {
    if (_isProcessing || !_isCameraInitialized) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = 'جاري التعرف على العملة...';
    });

    try {
      final XFile image = await _cameraController!.takePicture();
      final bytes = await image.readAsBytes();

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://10.85.131.175:8000/api/currency/recognize-algerian-currency/'),
      );
      
      request.files.add(http.MultipartFile.fromBytes(
        'frame', bytes, filename: 'currency.jpg'
      ));

      final response = await request.send().timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final audioBytes = await response.stream.toBytes();
        final tempDir = await getTemporaryDirectory();
        final audioFile = File('${tempDir.path}/currency_audio.mp3');
        await audioFile.writeAsBytes(audioBytes);

        // ✅ تشغيل الصوت مباشرة
        await _audioPlayer.play(DeviceFileSource(audioFile.path));

        setState(() => _statusMessage = 'تم التعرف على العملة وتشغيل الصوت');

      } else {
        throw Exception('خطأ في الخادم: ${response.statusCode}');
      }

    } catch (e) {
      setState(() => _statusMessage = 'خطأ: ${e.toString()}');
      _speak("حدث خطأ في التعرف");
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _audioPlayer.dispose(); // ✅ تنظيف
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('متعرف العملات'),
        backgroundColor: Colors.blue[700],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (!_isCameraInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(_statusMessage),
          ],
        ),
      );
    }

    return Stack(
      children: [
        // Camera preview
        CameraPreview(_cameraController!),

        // Status overlay
        Positioned(
          top: 30,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _statusMessage,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),

        // Recognition button
        Positioned(
          bottom: 30,
          left: 20,
          right: 20,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _recognizeCurrency,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isProcessing ? Colors.grey : Colors.blue[700],
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : const Text(
                    'التعرف على العملة',
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
          ),
        ),
      ],
    );
  }
}
