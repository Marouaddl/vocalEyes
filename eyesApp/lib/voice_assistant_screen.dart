import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initializeTts();
    Future.delayed(const Duration(seconds: 1), () {
      _speak("شاشة المساعد الصوتي. يمكنك طرح أي سؤال وسأساعدك في الإجابة عليه");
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

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المساعد الصوتي'),
      ),
      body: const Center(
        child: Text('شاشة المساعد الصوتي - قيد التطوير'),
      ),
    );
  }
}