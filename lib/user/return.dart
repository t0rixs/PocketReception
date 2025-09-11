import 'package:flutter/material.dart';
import 'package:pocket_reception/utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'dart:async';
import 'dart:typed_data';

class ReturnScreen extends StatelessWidget {
  const ReturnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bar = appBar(context, const Text('返却する本を選択')) as PreferredSizeWidget;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
              appBar: bar,
              body: const Center(child: CircularProgressIndicator()),
              bottomNavigationBar: bottomBar(context, 2));
        }
        if (snapshot.hasError) {
          return Scaffold(
              appBar: bar,
              body: Center(child: Text('読み込みエラー: ${snapshot.error}')));
        }
        final rows = snapshot.data ?? [];
        return Scaffold(
            appBar: bar,
            body: ListView.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) => _returnBookTile(rows[i], context),
            ),
            bottomNavigationBar: bottomBar(context, 2));
      },
    );
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final c = Supabase.instance.client;
    final uid = c.auth.currentUser?.id;
    if (uid == null) return [];
    final res = await c
        .from('rent')
        .select('*, book:book_id(id, title, thumbnail, authors)')
        .eq('user_id', uid)
        .isFilter('returned_at', null);
    return List<Map<String, dynamic>>.from(res as List);
  }

  Widget _returnBookTile(Map<String, dynamic> row, BuildContext context) {
    final title = (row['book']?['title'] ?? '').toString();
    final thumbnail = (row['book']?['thumbnail'] ?? '').toString();
    debugPrint('row: $row');

    final dueStr = row['due_at']?.toString();
    final dueAt = (dueStr != null && dueStr.isNotEmpty)
        ? DateTime.tryParse(dueStr)
        : null;
    final daysLeft =
        (dueAt != null) ? dueAt.difference(DateTime.now()).inDays : null;

    return returnBookTile(row, context, title, thumbnail, dueAt, daysLeft);
  }

  Widget confirmationScreen(BuildContext context, Map<String, dynamic> row) {
    final provider = Provider.of<ReturnProvider>(context, listen: false);
    return AlertDialog(
      title: const Text('返却の前に確認してください'),
      content: const SizedBox(
          width: 360,
          height: 160,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text('・本の外装やページに傷や汚れはないか'),
              Text('・本のページに滲みや破れ、マーカーはないか'),
              Text('・栞などの異物を挟んでいないか'),
              Text('もし問題があれば、破損申請を押してください'),
            ],
          )),
      actions: [
        ElevatedButton(
            onPressed: () async {
              final dueStr = row['due_at']?.toString();
              final DateTime? dueAt = (dueStr != null && dueStr.isNotEmpty)
                  ? DateTime.tryParse(dueStr)
                  : null;
              final daysLeft = dueAt?.difference(DateTime.now()).inDays;
              await provider.setWillReturnBook(row, row['book']?['title'] ?? '',
                  row['book']?['thumbnail'] ?? '', dueAt, daysLeft);
              context.pop();
              context.go('/user/return/damage');
            },
            child: const Text('破損申請')),
        ElevatedButton(
            onPressed: () {
              context.pop();
              context.push('/user/return/process');
            },
            child: const Text('OK')),
      ],
    );
  }

  Widget returnBookTile(Map<String, dynamic> row, BuildContext context,
      String title, String thumbnail, DateTime? dueAt, int? daysLeft) {
    return GestureDetector(
      onTap: () async {
        await Provider.of<ReturnProvider>(context, listen: false).setProcess(1);
        await Provider.of<ReturnProvider>(context, listen: false)
            .setWillReturnBook(row, title, thumbnail, dueAt, daysLeft);
        showDialog(
            context: context,
            builder: (context) => confirmationScreen(context, row));
      },
      child: Card(
        margin: const EdgeInsets.all(8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Container(
                width: 80,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.grey[300],
                ),
                child: Image.network(proxiedUrl(thumbnail), fit: BoxFit.cover),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    row['book']?['authors']?.join(', ') ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dueAt != null ? '返却期限まであと${daysLeft}日' : '返却期限未設定',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    '返却予定日: ' +
                        (dueAt != null
                            ? dueAt.toLocal().toIso8601String().split('T').first
                            : '-'),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class ReturnPictureScreen extends StatelessWidget {
  const ReturnPictureScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return CameraPreviewWidget();
  }
}

class CameraPreviewWidget extends StatefulWidget {
  @override
  State<CameraPreviewWidget> createState() => _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends State<CameraPreviewWidget> {
  CameraController? _controller;
  late final Future<void> _initFuture;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initFuture = _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw StateError('カメラが見つかりませんでした');
    }
    _controller = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await _controller!.initialize();
    if (!mounted) return;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('カメラ未初期化です')),
        );
      }
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final row = context.read<ReturnProvider>().willReturnBook;
      final image = await _controller!.takePicture();
      final Uint8List bytes = await image.readAsBytes();
      final resized = await resizeAndCrop(bytes);
      final c = Supabase.instance.client;
      final proc = context.read<ReturnProvider>().process;
      final key =
          'user/${c.auth.currentUser?.id}/${row['id']}/process$proc.jpg'; // 先頭スラッシュを外す
      await c.storage.from('public_bucket').uploadBinary(
            key,
            resized,
            fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
                cacheControl: 'no-cache, max-age=0'),
          );
      switch (proc) {
        case 1:
          await c.from('rent').update({'front_cover': key}).eq('id', row['id']);
          break;
        case 2:
          await c.from('rent').update({'back_cover': key}).eq('id', row['id']);
          break;
        case 3:
          await c
              .from('rent')
              .update({'shelf_location': key}).eq('id', row['id']);
          break;
      }
      context.read<ReturnProvider>().incrementProcess();
      // 今は何もしない（ユーザーが後で決める）
      debugPrint('写真を撮影しました: ${image.path}');

      // 撮影完了のメッセージを表示
      if (mounted) {
        if (proc == 3) {
          showCompletedDialog(context); //余裕があれば編集可能にしよう
          final provider =
              NetworkImage(c.storage.from('public_bucket').getPublicUrl(key));
          await provider.evict();
          PaintingBinding.instance.imageCache.clear();
          PaintingBinding.instance.imageCache.clearLiveImages();
        }
        setState(() {});
      }
    } catch (e) {
      debugPrint('撮影エラー: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('撮影に失敗しました: $e'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void showCompletedDialog(BuildContext context) {
    final c = Supabase.instance.client;
    final row = context.read<ReturnProvider>().willReturnBook;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('撮影確認'),
        content: SizedBox(
          height: 600, // ここで高さを指定
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 1; i <= 3; i++) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Container(
                      width: 120,
                      child: Image.network(c.storage
                          .from('public_bucket')
                          .getPublicUrl(
                              'user/${c.auth.currentUser?.id}/${row['id']}/process$i.jpg?v=${DateTime.now().millisecondsSinceEpoch}')),
                    ),
                    Text(i == 1
                        ? '表紙'
                        : i == 2
                            ? '裏表紙'
                            : '収納場所'),
                  ],
                ),
              ],
              GestureDetector(
                onTap: () async {
                  debugPrint('row: ${row['id']}');
                  await Supabase.instance.client.from('rent').update({
                    'returned_at': DateTime.now().toIso8601String()
                  }).eq('id', row['id']);
                  Provider.of<ReturnProvider>(context, listen: false)
                      .setProcess(0);
                  Provider.of<ReturnProvider>(context, listen: false)
                      .clearWillReturnBook();
                  context.go(
                      '/user/return?ts=${DateTime.now().millisecondsSinceEpoch}');
                },
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final returnP = context.read<ReturnProvider>();
    final row = returnP.willReturnBook;
    final title = row['book']?['title'] ?? '';
    final authors = row['book']?['authors']?.join(', ') ?? '';
    final thumbnail = row['book']?['thumbnail'] ?? '';
    final label = returnP.process == 1
        ? '表紙'
        : returnP.process == 2
            ? '裏表紙'
            : '収納場所';

    return Scaffold(
      appBar: AppBar(
        title: Text('$labelを撮影'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('初期化エラー: ${snapshot.error}'));
          }
          return Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: SizedBox(
                      width: 300,
                      height: 300 * 1.414,
                      child: CameraPreview(_controller!),
                    ),
                  ),
                  Center(
                    child: Column(
                      children: [
                        ElevatedButton(
                          onPressed: _isProcessing ? null : _takePicture,
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('撮影する'),
                        ),
                        const SizedBox(height: 16),
                        Text('返却する本'),
                        Card(
                          child: Row(
                            children: [
                              Image.network(proxiedUrl(thumbnail)),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                    Text(
                                      authors,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isProcessing)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: Colors.white,
                        ),
                        SizedBox(height: 16),
                        Text(
                          '処理中...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<Uint8List> resizeAndCrop(Uint8List bytes) async {
    final original = img.decodeImage(bytes)!;

    // 例: アスペクト比 3:4 に整える
    final targetRatio = 1 / 1.414;
    final currentRatio = original.width / original.height;

    int cropWidth = original.width;
    int cropHeight = original.height;

    if (currentRatio > targetRatio) {
      // 横長 → 横を切り落とす
      cropWidth = (original.height * targetRatio).toInt();
    } else {
      // 縦長 → 縦を切り落とす
      cropHeight = (original.width / targetRatio).toInt();
    }

    final cropped = img.copyCrop(original,
        x: (original.width - cropWidth) ~/ 2,
        y: (original.height - cropHeight) ~/ 2,
        width: cropWidth,
        height: cropHeight);

    final resized = img.copyResize(cropped,
        width: 600, height: (600 * 1.414).toInt()); // 最終サイズ
    return Uint8List.fromList(img.encodeJpg(resized, quality: 90));
  }
}

class ReturnDamageScreen extends StatefulWidget {
  ReturnDamageScreen({super.key});

  @override
  State<ReturnDamageScreen> createState() => _ReturnDamageScreenState();
}

class _ReturnDamageScreenState extends State<ReturnDamageScreen> {
  String reason = '';
  String where = '';
  String damage = '';
  final List<String> damege_type = ['破れ', '滲み', '書き込み', 'その他'];

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ReturnProvider>(context, listen: false);
    final book = provider.willReturnBook['book'];
    debugPrint('book[thumbnail]: ${book?['thumbnail']}');
    final url = proxiedUrl(book?['thumbnail'] ?? '');

    return Scaffold(
      appBar: appBar(context, const Text('破損申請')) as PreferredSizeWidget,
      backgroundColor: const Color(0xFF4CAF50).withValues(alpha: 0.05),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ヘッダー情報
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.orange.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_outlined,
                    color: Colors.orange,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '返却する本に破損がある場合は、こちらから申請してください',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 本の情報カード
            Card(
              margin: const EdgeInsets.only(bottom: 24),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
              ),
              child: SizedBox(
                height: 120,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    // 本の画像
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Container(
                        width: 76,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Colors.grey[300],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(0xFF4CAF50),
                                ),
                                child: Icon(Icons.book,
                                    color: Colors.white, size: 32),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    // 本の情報
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              book?['title'] ?? '',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              (book?['authors'] as List?)?.join(', ') ?? '',
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 破損種類セクション
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '破損種類',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[400]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: damage.isEmpty ? null : damage,
                        hint: const Text('破損種類を選択してください'),
                        items: damege_type
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            damage = value ?? '破れ';
                          });
                        },
                        isExpanded: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // その他の場合の追加入力
            if (damage == 'その他')
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '破損内容詳細',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (value) {
                        damage = value;
                      },
                      decoration: InputDecoration(
                        labelText: '破損内容を詳しく教えてください',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // 破損箇所セクション
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '破損箇所',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (value) {
                      where = value;
                    },
                    decoration: InputDecoration(
                      labelText: '破損箇所（例：表紙、○ページ目など）',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 破損理由セクション
            Container(
              margin: const EdgeInsets.only(bottom: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '破損理由',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (value) {
                      reason = value;
                    },
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: '破損した経緯や理由を教えてください',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 申請ボタン
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (damage.isEmpty || where.isEmpty || reason.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('すべての項目を入力してください'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final c = Supabase.instance.client;
                  final Map<String, dynamic> damageInfo = {
                    "reason": reason,
                    "where": where,
                    "damage": damage,
                  };

                  try {
                    await c.from('rent').update({
                      'returned_at': DateTime.now().toIso8601String()
                    }).eq('id', book?['id']);
                    await c.from('rent').update(
                        {'break_request': damageInfo}).eq('id', book?['id']);
                    await c
                        .from('rent')
                        .update({'rent_state': '自己申告'}).eq('id', book?['id']);

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('破損申請が完了しました'),
                          backgroundColor: Color(0xFF4CAF50),
                        ),
                      );
                      // 前の画面に戻る
                      context.pop();
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('申請中にエラーが発生しました: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
                icon: const Icon(Icons.report_problem, size: 20),
                label: const Text(
                  '破損申請を提出',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
