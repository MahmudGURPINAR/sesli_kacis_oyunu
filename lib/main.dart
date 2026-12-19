import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/home_screen.dart';

// --- BÖLÜM: UYGULAMA GİRİŞ NOKTASI VE ORTAM YAPILANDIRMASI ---

/// Uygulamayı başlatır; Flutter bağlamını hazırlar ve API anahtarı için .env dosyasını yükler.
Future<void> main() async {
  // Asenkron başlatma işlemleri öncesinde Flutter motor bağlamını hazırlar.
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Gemini API anahtarını barındıran .env dosyasını belleğe yükler.
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env dosyası eksik veya boş olsa bile uygulamanın açılmaya devam etmesini sağlar.
  }
  runApp(const MyApp());
}

// --- BÖLÜM: KÖK UYGULAMA WİDGET'I VE TEMA AYARLARI ---

/// Uygulamanın genel koyu temasını ve başlangıç ekranı yönlendirmesini tanımlar.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sesli Kaçış Oyunu',
      debugShowCheckedModeBanner: false,
      // Kütüphane atmosferiyle uyumlu koyu tema ve vurgu renkleri.
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Colors.amber,
          secondary: Colors.tealAccent,
        ),
      ),
      // Başlangıç rotası olarak açılış ekranını (HomeScreen) yükler.
      home: const HomeScreen(),
    );
  }
}