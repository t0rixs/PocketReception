import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';

class LibraryHomeScreen extends StatelessWidget {
  const LibraryHomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ポケレス'),
        centerTitle: true,
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Supabase.instance.client.auth.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 100,
            color: Colors.red,
            child: Expanded(child: Text('図書館ホーム画面')),
          ),

          Text('図書館ホーム画面'),
        ],
      ),
    );
  }
}
