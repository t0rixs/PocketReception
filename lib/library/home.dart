import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';
import 'package:pocket_reception/library/collection.dart';

class LibraryHomeScreen extends StatefulWidget {
  const LibraryHomeScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<LibraryHomeScreen> createState() => _LibraryHomeScreenState();
}

class _LibraryHomeScreenState extends State<LibraryHomeScreen> {
  late int selectedIndex;
  @override
  void initState() {
    super.initState();
    selectedIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('職員ホーム画面'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Supabase.instance.client.auth.signOut();
                context.go('/login');
              },
              child: const Icon(Icons.logout),
            ),
          ],
        ),
        body: LibraryShell(
            selectedIndex: selectedIndex, child: CollectionPage()));
  }
}
