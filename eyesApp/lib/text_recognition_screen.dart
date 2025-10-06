import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraService {
  static late List<CameraDescription> cameras;
  static late CameraController controller;
  static bool isInitialized = false;

  static Future<void> initializeCamera() async {
    try {
      print("📷 Demande des permissions...");
      var cameraStatus = await Permission.camera.status;
      if (!cameraStatus.isGranted) {
        await Permission.camera.request();
      }

      print("📷 Recherche des caméras...");
      cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('Aucune caméra disponible');
      }

      print("📷 Initialisation du contrôleur...");
      controller = CameraController(
        cameras[0], 
        ResolutionPreset.medium,
        enableAudio: false,
      );
      
      await controller.initialize();
      isInitialized = true;
      print("✅ Caméra initialisée avec succès");
      
    } catch (e) {
      isInitialized = false;
      print("❌ Erreur initialisation caméra: $e");
      throw Exception('Erreur caméra: $e');
    }
  }

  static Future<void> disposeCamera() async {
    if (isInitialized) {
      await controller.dispose();
      isInitialized = false;
      print("📷 Caméra libérée");
    }
  }
}

class TextRecognitionScreen extends StatefulWidget {
  const TextRecognitionScreen({super.key});

  @override
  _TextRecognitionScreenState createState() => _TextRecognitionScreenState();
}

class _TextRecognitionScreenState extends State<TextRecognitionScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  Timer? _frameTimer;
  bool _isProcessing = false;
  String _statusText = 'Initialisation...';
  File? _currentAudioFile;
  bool _cameraInitialized = false;

  @override
  void initState() {
    super.initState();
    print("🚀 Initialisation de l'application");
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      print("🔄 Initialisation de l'app...");
      await _initializeCameraAndProcessing();
    } catch (e) {
      print("❌ Erreur initialisation: $e");
      if (mounted) {
        setState(() {
          _statusText = 'Erreur: $e';
        });
      }
    }
  }

  Future<void> _initializeCameraAndProcessing() async {
    try {
      print("📷 Initialisation caméra...");
      await CameraService.initializeCamera();
      
      if (mounted) {
        setState(() {
          _cameraInitialized = true;
          _statusText = 'Caméra prête - Recherche texte...';
        });
        
        print("⏰ Démarrage du timer...");
        _frameTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
          if (!_isProcessing && mounted && CameraService.isInitialized) {
            print("🔄 Timer déclenché");
            await _processFrame();
          }
        });
      }
    } catch (e) {
      print("❌ Erreur initialisation caméra: $e");
      if (mounted) {
        setState(() {
          _statusText = 'Erreur caméra: $e';
          _cameraInitialized = false;
        });
      }
    }
  }

  Future<void> _cleanupAudio() async {
    try {
      await _audioPlayer.stop();
      if (_currentAudioFile != null && await _currentAudioFile!.exists()) {
        await _currentAudioFile!.delete();
        _currentAudioFile = null;
      }
    } catch (e) {
      print("❌ Erreur nettoyage audio: $e");
    }
  }

  Future<void> _processFrame() async {
    if (_isProcessing || !CameraService.isInitialized || !mounted) {
      print("⏸️ Traitement déjà en cours ou caméra non initialisée");
      return;
    }

    print("🔄 Début du traitement...");
    setState(() {
      _isProcessing = true;
      _statusText = 'Traitement image...';
    });

    try {
      await _cleanupAudio();

      print("📸 Capture photo...");
      final XFile image = await CameraService.controller.takePicture();
      final List<int> bytes = await image.readAsBytes();
      
      print("📤 Envoi au serveur...");
      final uri = Uri.parse('http://10.85.131.175:8000/api/ocr/process-frame/');
      final request = http.MultipartRequest('POST', uri);
      
      request.files.add(http.MultipartFile.fromBytes(
        'frame',
        bytes,
        filename: 'frame_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ));

      final response = await request.send();
      final statusCode = response.statusCode;
      
      print("📥 Réponse serveur: $statusCode");

      if (statusCode == 200) {
        print("✅ Succès serveur");
        final audioBytes = await response.stream.toBytes();
        
        if (audioBytes.isEmpty) {
          throw Exception('Aucune donnée audio reçue');
        }

        print("💾 Sauvegarde audio...");
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.mp3');
        await tempFile.writeAsBytes(audioBytes);
        
        _currentAudioFile = tempFile;

        print("🔊 Lecture audio...");
        await _audioPlayer.setFilePath(tempFile.path);
        await _audioPlayer.play();

        if (mounted) {
          setState(() {
            _statusText = 'Lecture audio...';
          });
        }

        _audioPlayer.playbackEventStream.listen((event) {
          if (event.processingState == ProcessingState.completed) {
            print("✅ Lecture terminée");
            if (mounted) {
              setState(() {
                _statusText = 'Terminé - Recherche texte...';
              });
            }
          }
        });

      } else {
        print("❌ Erreur serveur: $statusCode");
        final errorResponse = await http.Response.fromStream(response);
String errorMessage = "Erreur inconnue";

try {
  final error = jsonDecode(errorResponse.body);
  if (error is Map && error.containsKey("error")) {
    errorMessage = error["error"];
  } else {
    errorMessage = errorResponse.body; // texte brut
  }
} catch (_) {
  errorMessage = errorResponse.body; // si pas JSON
}

if (mounted) {
  setState(() {
    _statusText = 'Erreur: $errorMessage';
  });
}

      }
    } catch (e) {
      print("❌ Erreur traitement: $e");
      if (mounted) {
        setState(() {
          _statusText = 'Erreur: ${e.toString()}';
        });
      }
    } finally {
      print("🏁 Fin du traitement");
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    print("♻️ Nettoyage...");
    _frameTimer?.cancel();
    _cleanupAudio();
    _audioPlayer.dispose();
    CameraService.disposeCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lecteur Texte'),
        backgroundColor: Colors.blue[700],
      ),
      body: _cameraInitialized ? _buildCameraPreview() : _buildLoading(),
    );
  }

  Widget _buildCameraPreview() {
    return Stack(
      children: [
        CameraPreview(CameraService.controller),
        Positioned(
          bottom: 20,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  _statusText,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                if (_isProcessing) const SizedBox(height: 10),
                if (_isProcessing)
                  const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(_statusText, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _initializeApp,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
