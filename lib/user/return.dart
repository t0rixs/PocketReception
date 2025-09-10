import 'package:flutter/material.dart';
import 'package:pocket_reception/utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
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
              body: const Center(child: CircularProgressIndicator()));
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
        );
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
        .eq('user_id', uid);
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
      onTap: () {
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
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.grey[300],
                ),
                child: Image.network(proxiedUrl(thumbnail)),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text(title),
                Text(row['book']?['authors']?.join(', ') ?? ''),
                const SizedBox(height: 8),
                Text(
                  dueAt != null ? '返却期限まであと${daysLeft}日' : '返却期限未設定',
                ),
                Text(
                  '返却予定日: ' +
                      (dueAt != null
                          ? dueAt.toLocal().toIso8601String().split('T').first
                          : '-'),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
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
    try {
      final row = context.read<ReturnProvider>().willReturnBook;
      final image = await _controller!.takePicture();
      final Uint8List bytes = await image.readAsBytes();
      final c = Supabase.instance.client;
      final proc = context.read<ReturnProvider>().process;
      final key = 'user/${row['id']}/process$proc.jpg'; // 先頭スラッシュを外す
      await c.storage.from('public').uploadBinary(
            key,
            bytes,
            fileOptions:
                const FileOptions(contentType: 'image/jpeg', upsert: true),
          );
      final publicUrl = c.storage.from('public').getPublicUrl(key);
      switch (proc) {
        case 1:
          await c
              .from('rent')
              .update({'front_cover': publicUrl}).eq('id', row['id']);
          break;
        case 2:
          await c
              .from('rent')
              .update({'back_cover': publicUrl}).eq('id', row['id']);
          break;
        case 3:
          await c
              .from('rent')
              .update({'shelf_location': publicUrl}).eq('id', row['id']);
          break;
      }
      context.read<ReturnProvider>().incrementProcess();
      // 今は何もしない（ユーザーが後で決める）
      debugPrint('写真を撮影しました: ${image.path}');

      // 撮影完了のメッセージを表示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('写真を撮影しました'),
            duration: Duration(seconds: 2),
          ),
        );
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final returnP = context.read<ReturnProvider>();
    final title = returnP.process == 1
        ? '表紙'
        : returnP.process == 2
            ? '裏表紙'
            : '収納場所';

    return Scaffold(
      appBar: AppBar(
        title: Text('$titleを撮影'),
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
          return Column(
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
                      onPressed: _takePicture,
                      child: const Text('撮影する'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
