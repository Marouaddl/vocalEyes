import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'text_recognition_screen.dart'; // الملف لي فيه شاشة الكاميرا
import 'object_recognition_screen.dart'; // شاشة التعرف على الأغراض
import 'currency_recognition_screen.dart'; // شاشة التعرف على العملة
import 'voice_assistant_screen.dart'; // شاشة المساعد الصوتي

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  bool _isListening = false;
  String _recognizedText = 'اضغط على الميكروفون أو اختر خدمة';
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initializeTts();
    Future.delayed(const Duration(seconds: 1), () {
      _speak("مرحباً بك في فوكال آيز، تطبيق المساعد الصوتي للمكفوفين. اضغط على أي زر لبدء الخدمة أو اضغط على الميكروفون للتحدث");
    });
  }

  Future<void> _initializeTts() async {
    await flutterTts.setLanguage("ar-SA"); // أو ar-DZ إذا لقيتها
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5); // تقليل السرعة إلى النصف
    await flutterTts.setVolume(1.0);
  }

  Future<void> _speak(String message) async {
    await flutterTts.speak(message);
  }

  void _toggleListening() {
    setState(() {
      _isListening = !_isListening;
      if (_isListening) {
        _recognizedText = 'أنا أستمع... تحدث الآن';
        _speak('أنا أستمع، يمكنك التحدث الآن واختيار الخدمة التي تريدها');
      } else {
        _recognizedText = 'اضغط على الميكروفون أو اختر خدمة';
        _speak('تم إيقاف الاستماع');
      }
    });
  }

  void _handleServiceSelection(String serviceName) {
    _speak('$serviceName');

    switch (serviceName) {
      case "قراءة النصوص":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const TextRecognitionScreen()),
        );
        break;
      case "التعرف على الأغراض":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ObjectRecognitionScreen()),
        );
        break;
      case "التعرف على العملة":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CurrencyRecognitionScreen()),
        );
        break;
      case "المساعد الصوتي":
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const VoiceAssistantScreen()),
        );
        break;
      default:
        _speak("الخدمة غير متوفرة حالياً");
    }
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset("assets/logo.png", width: 50, height: 50),
                  const SizedBox(width: 15),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("VocalEyes",
                          style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.black)),
                      Text("للمكفوفين وضعاف البصر",
                          style: TextStyle(
                              fontSize: 16, color: Colors.black54)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 40),

              // الميكروفون
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 10),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFF0066CC).withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      _recognizedText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 25),
                    GestureDetector(
                      onTap: _toggleListening,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: _isListening ? Colors.red : const Color(0xFF0066CC),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening ? Colors.red : const Color(0xFF0066CC)).withOpacity(0.4),
                              blurRadius: 15,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: Colors.white,
                          size: 35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _isListening ? 'جارٍ الاستماع...' : 'اضغط للتحدث',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // أزرار الخدمات
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                childAspectRatio: 0.85,
                children: [
                  _buildServiceCard(
                    title: "قراءة النصوص",
                    icon: Icons.article,
                    color: const Color(0xFF4CAF50),
                    onTap: () => _handleServiceSelection("قراءة النصوص"),
                  ),
                  _buildServiceCard(
                    title: "التعرف على الأغراض",
                    icon: Icons.camera_alt,
                    color: const Color(0xFF9C27B0),
                    onTap: () => _handleServiceSelection("التعرف على الأغراض"),
                  ),
                  _buildServiceCard(
                    title: "التعرف على العملة",
                    icon: Icons.attach_money,
                    color: const Color(0xFFFF9800),
                    onTap: () => _handleServiceSelection("التعرف على العملة"),
                  ),
                  _buildServiceCard(
                    title: "المساعد الصوتي",
                    icon: Icons.assistant,
                    color: const Color(0xFFF44336),
                    onTap: () => _handleServiceSelection("المساعد الصوتي"),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // تعليمات استخدام
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Column(
                  children: [
                    Text(
                      "اضغط على أي زر لفتح الكاميرا والبدء في الخدمة",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 30,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}