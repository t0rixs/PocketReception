import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pocket_reception/utils.dart';
import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ifxkwijtqmkgcsxvgxqv.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlmeGt3aWp0cW1rZ2NzeHZneHF2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY5NjIwNjUsImV4cCI6MjA3MjUzODA2NX0.cI9S24ipNDErcYPuUSjcYtD9lK69hvIVh-ocHfJCqQs',
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => UserProvider()),
        ChangeNotifierProvider(create: (context) => BookProvider()),
        ChangeNotifierProvider(create: (context) => ExistedBookProvider()),
        ChangeNotifierProvider(create: (context) => ReturnProvider()),

      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final availableLibrary = Provider.of<UserProvider>(context, listen: false);
    availableLibrary
        .setAvailableLibrary('d1966d9a-f26d-4abc-b0f3-a2dffaf097f7');

    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      title: 'ポケットレセプション',
      theme: ThemeData(
        textTheme: GoogleFonts.notoSansJpTextTheme(),
      ),
    );
  }
}

Future<File> urlToFile(String url) async {
  final response = await http.get(Uri.parse(url));
  final bytes = response.bodyBytes;
  final temp = await getTemporaryDirectory();
  final file = File('${temp.path}/$url');
  await file.writeAsBytes(bytes);
  return file;
}
