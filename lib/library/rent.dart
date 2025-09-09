import 'package:flutter/material.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:pocket_reception/utils.dart';

class LibraryRentPage extends StatelessWidget {
  LibraryRentPage({super.key});

  final List<Map<String, dynamic>> tableProperty = [
    {"key": "thumbnail", "label": "表紙", "width": 60},
    {"key": "rent_at", "label": "借りた日", "width": 120},
    {"key": "book_id", "label": "書籍名", "width": 200},
    {"key": "user_id", "label": "借りた人", "width": 200},
    {"key": "due_at", "label": "返却予定日", "width": 120},
    {"key": "returned_at", "label": "返却日", "width": 120},
    {"key": "is_checked", "label": "返却完了", "width": 60},
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BookTableProvider>(); // ← Provider の状態を監視
    // 初回だけロード
    if (!p.isLoading && !p.hasLoadedOnce) {
      // Provider側に hasLoadedOnce を用意（なければ空チェックでもOK）
      Future.microtask(() => p.loadBooks());
      p.setHasLoadedOnce(true);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('貸出履歴'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => p.loadBooks(),
          ),
        ],
      ),
      body: Column(
        children: [
          buildFilterPanel(p, table: 'rent'),
          buildStatsPanel(p, tableProperty, table: 'rent'),
          Expanded(
            child: buildContent(context, p, tableProperty, 'rent'),
          ),
        ],
      ),
    );
  }
}
