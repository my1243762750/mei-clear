import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'screens/video_extractor_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('🚨 FlutterError: ${details.exception}');
    debugPrint('   stack: ${details.stack}');
  };

  PlatformDispatcher.instance.onError = (exception, stack) {
    debugPrint('🚨 Uncaught: $exception');
    debugPrint('   stack: $stack');
    return true;
  };

  runApp(const ClearVideoApp());
}

class ClearVideoApp extends StatelessWidget {
  const ClearVideoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '清影',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF512DA8),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: null,
      ),
      home: const VideoExtractorScreen(),
    );
  }
}
