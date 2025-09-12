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
            backgroundColor: const Color(0xFFF5F5F5),
            body: Column(
              children: [
                // ヘッダーセクション
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.library_books,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '返却する本を選択',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${rows.length}冊の本が貸し出し中です',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                // 本リスト
                Expanded(
                  child: rows.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: rows.length,
                          itemBuilder: (context, i) =>
                              _returnBookTile(rows[i], context),
                        ),
                ),
              ],
            ),
            bottomNavigationBar: bottomBar(context, 2));
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.library_books_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            '貸し出し中の本はありません',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '本を借りるとここに表示されます',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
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
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ヘッダー
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.checklist,
                    color: Color(0xFF2196F3),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '返却の前に確認してください',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2E2E2E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 注意事項
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFF9800).withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFFFF9800),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '以下の項目を確認してください',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF9800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildCheckItem('本の外装やページに傷や汚れはないか'),
                  _buildCheckItem('本のページに滲みや破れ、マーカーはないか'),
                  _buildCheckItem('栞などの異物を挟んでいないか'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'もし問題があれば、破損申請を押してください',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ボタン
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final dueStr = row['due_at']?.toString();
                      final DateTime? dueAt =
                          (dueStr != null && dueStr.isNotEmpty)
                              ? DateTime.tryParse(dueStr)
                              : null;
                      final daysLeft = dueAt?.difference(DateTime.now()).inDays;
                      await provider.setWillReturnBook(
                          row,
                          row['book']?['title'] ?? '',
                          row['book']?['thumbnail'] ?? '',
                          dueAt,
                          daysLeft);
                      context.pop();
                      context.push('/user/return/damage');
                    },
                    icon: const Icon(Icons.report_problem, size: 18),
                    label: const Text('破損申請'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF44336),
                      side: const BorderSide(color: Color(0xFFF44336)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.pop();
                      context.push('/user/return/process');
                    },
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('問題なし'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_box_outline_blank,
            color: Color(0xFFFF9800),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF2E2E2E),
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget returnBookTile(Map<String, dynamic> row, BuildContext context,
      String title, String thumbnail, DateTime? dueAt, int? daysLeft) {
    // 期限切れ判定
    final isOverdue = daysLeft != null && daysLeft < 0;
    final isDueSoon = daysLeft != null && daysLeft <= 3 && daysLeft >= 0;

    return GestureDetector(
      onTap: () async {
        await Provider.of<ReturnProvider>(context, listen: false).setProcess(1);
        await Provider.of<ReturnProvider>(context, listen: false)
            .setWillReturnBook(row, title, thumbnail, dueAt, daysLeft);
        showDialog(
            context: context,
            builder: (context) => confirmationScreen(context, row));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // サムネイル
                Container(
                  width: 80,
                  height: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[200],
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: thumbnail.isNotEmpty
                        ? Image.network(
                            proxiedUrl(thumbnail),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.book,
                              color: Color(0xFF757575),
                              size: 32,
                            ),
                          )
                        : const Icon(
                            Icons.book,
                            color: Color(0xFF757575),
                            size: 32,
                          ),
                  ),
                ),
                const SizedBox(width: 16),

                // 本情報
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // タイトル
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2E2E2E),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      // 著者
                      Text(
                        row['book']?['authors']?.join(', ') ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF757575),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // 期限ステータス
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOverdue
                              ? const Color(0xFFF44336).withValues(alpha: 0.1)
                              : isDueSoon
                                  ? const Color(0xFFFF9800)
                                      .withValues(alpha: 0.1)
                                  : const Color(0xFF4CAF50)
                                      .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isOverdue
                                ? const Color(0xFFF44336).withValues(alpha: 0.3)
                                : isDueSoon
                                    ? const Color(0xFFFF9800)
                                        .withValues(alpha: 0.3)
                                    : const Color(0xFF4CAF50)
                                        .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOverdue
                                  ? Icons.warning
                                  : isDueSoon
                                      ? Icons.schedule
                                      : Icons.check_circle,
                              size: 14,
                              color: isOverdue
                                  ? const Color(0xFFF44336)
                                  : isDueSoon
                                      ? const Color(0xFFFF9800)
                                      : const Color(0xFF4CAF50),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isOverdue
                                  ? '期限切れ ${-daysLeft!}日'
                                  : isDueSoon
                                      ? '期限まで${daysLeft}日'
                                      : dueAt != null
                                          ? '期限まで${daysLeft}日'
                                          : '期限未設定',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isOverdue
                                    ? const Color(0xFFF44336)
                                    : isDueSoon
                                        ? const Color(0xFFFF9800)
                                        : const Color(0xFF4CAF50),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // 返却予定日
                      Text(
                        '返却予定日: ${dueAt != null ? dueAt.toLocal().toIso8601String().split('T').first : '-'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF757575),
                        ),
                      ),
                    ],
                  ),
                ),

                // 返却アイコン
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios,
                    color: Color(0xFF2196F3),
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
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

  String _getCurrentStepTitle(int process) {
    switch (process) {
      case 1:
        return '表紙を撮影';
      case 2:
        return '裏表紙を撮影';
      case 3:
        return '棚位置を撮影';
      default:
        return '撮影中';
    }
  }

  String _getCurrentStepDescription(int process) {
    switch (process) {
      case 1:
        return '本の表紙をカメラに収めて撮影してください';
      case 2:
        return '本の裏表紙をカメラに収めて撮影してください';
      case 3:
        return '本をしまう棚の位置を撮影してください';
      default:
        return '撮影してください';
    }
  }

  Widget _buildProgressIndicator(int currentProcess) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // プログレスバー
          Row(
            children: List.generate(3, (index) {
              final step = index + 1;
              final isCompleted = step < currentProcess;
              final isCurrent = step == currentProcess;

              return Expanded(
                child: Row(
                  children: [
                    // ステップサークル
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCompleted
                            ? const Color(0xFF4CAF50)
                            : isCurrent
                                ? const Color(0xFF2196F3)
                                : Colors.grey[300],
                      ),
                      child: Center(
                        child: isCompleted
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              )
                            : Text(
                                '$step',
                                style: TextStyle(
                                  color: isCurrent
                                      ? Colors.white
                                      : Colors.grey[600],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    // 接続線
                    if (index < 2)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: step < currentProcess
                              ? const Color(0xFF4CAF50)
                              : Colors.grey[300],
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 16),

          // 現在のステップ情報
          Text(
            _getCurrentStepTitle(currentProcess),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2E2E2E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _getCurrentStepDescription(currentProcess),
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF757575),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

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
    final backCamera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      backCamera,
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
      if (context.read<ReturnProvider>().process == 2) {
        final url = await Supabase.instance.client.storage
            .from('public_bucket')
            .getPublicUrl('material/book_label.png');
        showDialog(
            context: context,
            builder: (context) {
              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ヘッダー
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF9800)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.inventory_2,
                              color: Color(0xFFFF9800),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              '本の収納について',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2E2E2E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 注意メッセージ
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFFFF9800).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: Color(0xFFFF9800),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                '本の背表紙にある分類ラベルを確認して、正しい棚に収納してください',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFFE65100),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 分類指標画像
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE0E0E0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              height: 200,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey[100],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  url,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    color: Colors.grey[200],
                                    child: const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.inventory_2,
                                            color: Color(0xFF757575),
                                            size: 48,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            '分類指標画像',
                                            style: TextStyle(
                                              color: Color(0xFF757575),
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '↑ この分類ラベルを参考に正しい棚に収納',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF757575),
                                fontStyle: FontStyle.italic,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ステップ説明
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFF4CAF50).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.arrow_forward,
                                  color: Color(0xFF4CAF50),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  '撮影の手順',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF4CAF50),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '1. 本の背表紙の分類ラベルを確認\n'
                              '2. その分類に合う棚の位置を探す\n'
                              '3. 本を正しい位置に収納する\n'
                              '4. 棚の位置を撮影する',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF2E7D32),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // OKボタン
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('理解しました'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            });
      }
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
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ヘッダー
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF4CAF50),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '撮影確認',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E2E2E),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 注意メッセージ
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF2196F3).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Color(0xFF2196F3),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        '撮影した画像を確認して、問題なければ送信してください',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 画像プレビュー
              Container(
                height: 400,
                child: ListView(
                  children: [
                    for (int i = 1; i <= 3; i++) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFF4CAF50).withValues(alpha: 0.2),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 80,
                              height: 100,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey[200],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  c.storage.from('public_bucket').getPublicUrl(
                                      'user/${c.auth.currentUser?.id}/${row['id']}/process$i.jpg?v=${DateTime.now().millisecondsSinceEpoch}'),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                    Icons.image,
                                    color: Color(0xFF757575),
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4CAF50)
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      i == 1
                                          ? '表紙'
                                          : i == 2
                                              ? '裏表紙'
                                              : '棚位置',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4CAF50),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    i == 1
                                        ? '本の表紙の画像'
                                        : i == 2
                                            ? '本の裏表紙の画像'
                                            : '本をしまう棚の位置',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF2E2E2E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.check_circle,
                              color: Color(0xFF4CAF50),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ボタン
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('キャンセル'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.of(context).pop();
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
                      icon: const Icon(Icons.send, size: 18),
                      label: const Text('送信'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                ],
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
    final currentProcess = returnP.process;

    return Scaffold(
      appBar: AppBar(
        title: Text(_getCurrentStepTitle(currentProcess)),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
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
              // プログレスバー
              _buildProgressIndicator(currentProcess),

              // カメラプレビュー
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),

              // 撮影ボタンと本情報
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // 撮影ボタン
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _takePicture,
                        icon: _isProcessing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Icon(Icons.camera_alt),
                        label: Text(
                          _isProcessing ? '撮影中...' : '撮影する',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 返却する本の情報
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF2196F3).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.grey[200],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: thumbnail.isNotEmpty
                                  ? Image.network(
                                      proxiedUrl(thumbnail),
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const Icon(
                                        Icons.book,
                                        color: Color(0xFF757575),
                                        size: 24,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.book,
                                      color: Color(0xFF757575),
                                      size: 24,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '返却する本',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF757575),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF2E2E2E),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (authors.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    authors,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF757575),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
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
      appBar: appBar(context, const Text('破損申請'), leading: true)
          as PreferredSizeWidget,
      backgroundColor: const Color(0xFF4CAF50).withValues(alpha: 0.05),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        .update({'rent_state': '自己申告'}).eq('id', book['id']);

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
