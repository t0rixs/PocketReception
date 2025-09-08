import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/library/collection.dart';
import 'package:pocket_reception/library/rent.dart';
import 'package:pocket_reception/library/return.dart';
import 'package:pocket_reception/library/lost.dart';
import 'package:pocket_reception/library/entry.dart';
import 'package:go_router/go_router.dart';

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
              onDestinationSelected: (i) {
                setState(() => selectedIndex = i);
                final routes = [
                  '/library/collection',
                  '/library/rent',
                  '/library/return',
                  '/library/lost',
                  '/library/entry'
                ];
                context.go(routes[i]);
              },
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.book),
                  label: Text('蔵書確認'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.book),
                  label: Text('貸出の確認'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.assignment_return),
                  label: Text('返却処理の確認'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.book),
                  label: Text('紛失/破損の確認'),
                ),
                NavigationRailDestination(
                    icon: Icon(Icons.book), label: Text('蔵書登録')),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: _buildSelectedPage(),
            ),
          ],
        ));
  }

  Widget _buildSelectedPage() {
    switch (selectedIndex) {
      case 0:
        return const CollectionPage();
      case 1:
        return const RentPage();
      case 2:
        return const ReturnPage();
      case 3:
        return const LostPage();
      case 4:
        return EntryPage();
      default:
        return const CollectionPage();
    }
  }
}
