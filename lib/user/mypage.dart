import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/user/home.dart';

class MypageScreen extends StatelessWidget {
  const MypageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, const Text('マイページ')) as PreferredSizeWidget,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              color: Colors.red,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Container(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Container(
                              width: 92,
                              height: 92,
                              color: Colors.white,
                              child: Icon(Icons.person, size: 48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Text('マイページ'),
                ],
              ),
            ),
          ),
          Text('マイページ'),
        ],
      ),
      bottomNavigationBar: bottomBar(context, 3),
    );
  }
}
