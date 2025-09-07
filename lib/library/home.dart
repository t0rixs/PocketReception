import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';

class LibraryHomeScreen extends StatefulWidget {
  const LibraryHomeScreen({super.key,this.initialTab = 0});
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
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
        child: const Icon(Icons.logout),
      ),
    ],
        ),
      body: Row(
          children: [
            NavigationRail(
              labelType: NavigationRailLabelType.all,
              selectedIndex: selectedIndex,
              onDestinationSelected: (i) => setState(() => selectedIndex = i), 
              destinations: const[
                NavigationRailDestination(icon: Icon(Icons.book),label: Text('蔵書確認'),),
                NavigationRailDestination(icon: Icon(Icons.book),label: Text('貸出の確認'),),
                NavigationRailDestination(icon: Icon(Icons.assignment_return),label: Text('返却処理の確認'),),
                NavigationRailDestination(icon: Icon(Icons.book), label: Text('紛失/破損の確認'),),
                NavigationRailDestination(icon: Icon(Icons.book), label: Text('予約本の確認')),
              ],
              )
          ],)
    );
  }
}

