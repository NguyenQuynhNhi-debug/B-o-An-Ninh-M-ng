import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'views/splash_screen.dart';
import 'views/main_navigation.dart';
import 'theme_provider.dart';

void main() async {
  // 1. Đảm bảo Flutter framework đã sẵn sàng
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Khởi tạo Firebase với cấu hình từ firebase_options.dart
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Báo An Ninh Mạng',
          debugShowCheckedModeBanner: false,
          
          // Cấu hình Theme sáng (Màu xanh Navy chủ đạo)
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF0D47A1),
            brightness: Brightness.light,
            appBarTheme: const AppBarTheme(
              centerTitle: true,
              backgroundColor: Color(0xFF0D47A1),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            // Tối ưu cho Bottom Navigation Bar hiện lên rõ ràng
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              selectedItemColor: Color(0xFF0D47A1),
              unselectedItemColor: Colors.grey,
            ),
          ),

          // Cấu hình Theme tối
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF0D47A1),
            brightness: Brightness.dark,
          ),

          themeMode: themeProvider.themeMode,

          // ĐIỂM BẮT ĐẦU: SplashScreen sẽ dẫn vào MainNavigation
          home: const SplashScreen(), 
        );
      },
    );
  }
}