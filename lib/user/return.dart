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

  Widget returnBookTile(Map<String, dynamic> row, BuildContext context,
      String title, String thumbnail, DateTime? dueAt, int? daysLeft) {
    return GestureDetector(
      onTap: () async {
        await Provider.of<ReturnProvider>(context, listen: false).setProcess(1);
        await Provider.of<ReturnProvider>(context, listen: false)
            .setWillReturnBook(row, title, thumbnail, dueAt, daysLeft);
        context.push('/user/return/process', extra: row);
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
