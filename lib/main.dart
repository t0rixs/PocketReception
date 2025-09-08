import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pocket_reception/library/home.dart';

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
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  Future<bool> _isStaff() async {
    final user = Supabase.instance.client;
    final isStaff = await user
        .from('user_data')
        .select('is_staff')
        .eq('user_id', user.auth.currentUser!.id)
        .maybeSingle()
        .then((value) => value?['is_staff'] == true);
    return isStaff;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FutureBuilder(
          future: _isStaff(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasData) {
              return snapshot.data!
                  ? const LibraryHomeScreen()
                  : const HomeScreen();
            } else {
              return const LoginScreen();
            }
          },
        ));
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
