import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

// --- BÖLÜM: UYGULAMA GİRİŞ NOKTASI ---

/// Uygulamayı başlatır ve Flutter motor bağlamını hazırlar.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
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