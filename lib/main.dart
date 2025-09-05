import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://ifxkwijtqmkgcsxvgxqv.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlmeGt3aWp0cW1rZ2NzeHZneHF2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY5NjIwNjUsImV4cCI6MjA3MjUzODA2NX0.cI9S24ipNDErcYPuUSjcYtD9lK69hvIVh-ocHfJCqQs',
  );
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (context) => UserProvider())],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    Widget widget(Widget child) {
      return MaterialApp(
        title: 'Library App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        ),
        home: child,
      );
    }

    final provider = Provider.of<UserProvider>(context);

    final user = Supabase.instance.client;
    provider.setClient(user);

    if (user.auth.currentUser != null) {
      return widget(const HomeScreen());
    } else {
      return widget(const LoginScreen());
    }
  }
}
