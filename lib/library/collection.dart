import 'package:flutter/material.dart';
import 'package:pocket_reception/utils.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';

class CollectionPage extends StatelessWidget {
  CollectionPage({super.key});

  final List<Map<String, dynamic>> tableProperty = [
    {"key": "thumbnail", "label": "表紙", "width": 60},
    {"key": "title", "label": "タイトル", "width": 60},
    {"key": "authors", "label": "著者", "width": 200},
    {"key": "publisher", "label": "出版社", "width": 150},
    {"key": "published_at", "label": "出版日", "width": 120},
    {"key": "is_broke", "label": "状態", "width": 80},
    {"key": "created_at", "label": "登録日", "width": 100},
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
        title: const Text('蔵書一覧'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => p.loadBooks(),
          ),
        ],
      ),
      body: Column(
        children: [
          buildFilterPanel(p),
          buildStatsPanel(p, tableProperty),
          Expanded(
            child: buildContent(context, p, tableProperty, 'book'),
          ),
        ],
      ),
    );
  }
}
