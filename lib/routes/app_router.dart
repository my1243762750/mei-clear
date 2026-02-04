import 'package:go_router/go_router.dart';
import 'package:flutter_ai/screens/home_screen.dart';
import 'package:flutter_ai/screens/constraints_screen.dart';
import 'package:flutter_ai/screens/interview_screen.dart';
import 'package:flutter_ai/screens/video_extractor_screen.dart';
import 'package:flutter_ai/pages/swipe_to_delete_example.dart';
import 'package:flutter_ai/pages/address_book_page.dart';

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/constraints',
      builder: (context, state) => const ConstraintsScreen(),
    ),
    GoRoute(
      path: '/interview',
      builder: (context, state) => const InterviewScreen(),
    ),
    GoRoute(
      path: '/video-extractor',
      builder: (context, state) => const VideoExtractorScreen(),
    ),
    GoRoute(
      path: '/swipe-to-delete',
      builder: (context, state) => const SwipeToDeleteExample(),
    ),
    GoRoute(
      path: '/address-book',
      builder: (context, state) => const AddressBookPage(),
    ),
  ],
);