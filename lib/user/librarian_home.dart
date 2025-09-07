import 'package:flutter/material.dart';
import 'package:pocket_reception/login.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'librarian_home',
      home: Scaffold(
        appBar: AppBar(
          title: Text('職員ホーム画面'),
        ),
        body: Row(
          children: [
            NavigationRail(
              labelType: NavigationRailLabelType.all,
              selectedIndex: 0,
              onDestinationSelected: (i) {},
              destinations: const[
                NavigationRailDestination(icon: Icon(Icons.book),label: Text('蔵書確認'),),
                NavigationRailDestination(icon: Icon(Icons.book),label: Text('貸出の確認'),),
                NavigationRailDestination(icon: Icon(Icons.assignment_return),label: Text('返却処理の確認'),),
                NavigationRailDestination(icon: Icon(Icons.book), label: Text('紛失/破損の確認'),),
                NavigationRailDestination(icon: Icon(Icons.book), label: Text('予約本の確認')),
              ],
              )
          ],)
      ),
    );
  }
}
