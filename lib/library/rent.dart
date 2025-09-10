import 'package:flutter/material.dart';
import 'package:pocket_reception/utils.dart';

class LibraryRentPage extends StatelessWidget {
  const LibraryRentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('貸出履歴'),
      ),
      body: const RentTable(),
    );
  }
}
