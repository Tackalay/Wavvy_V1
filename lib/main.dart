// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'home.dart';
import 'providers/playlist_provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => PlaylistProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wavvy Player',
      theme: ThemeData.dark(),
      home: const HomePage(),
    );
  }
}
