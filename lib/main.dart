import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme/mei_theme.dart';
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
    final textTheme = GoogleFonts.interTextTheme();
    return MaterialApp(
      title: '清影',
      debugShowCheckedModeBanner: false,
      theme: MeiTheme.light.copyWith(textTheme: textTheme),
      darkTheme: MeiTheme.dark.copyWith(textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme)),
      themeMode: ThemeMode.system,
      home: const VideoExtractorScreen(),
    );
  }
}
