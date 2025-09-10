import 'package:flutter/material.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:pocket_reception/utils.dart';

class MypageScreen extends StatefulWidget {
  const MypageScreen({super.key});

  @override
  State<MypageScreen> createState() => _MypageScreenState();
}

class _MypageScreenState extends State<MypageScreen> {
  List<Map<String, dynamic>> availableLibraries = [];
  String? selectedLibrary;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLibraries();
  }

  Future<void> _loadLibraries() async {
    try {
      setState(() {
        isLoading = true;
      });

      // lib_dataテーブルから図書館一覧を取得
      final response = await Supabase.instance.client
          .from('lib_data')
          .select('user_id, user_name');

      setState(() {
        availableLibraries = response
            .map((library) => {
                  'user_id': library['user_id'],
                  'user_name': (library['user_name'] ?? '名称未設定') + '図書館',
                })
            .toList();

        // Providerから現在選択されている図書館のIDを取得
        final currentLibraryId =
            Provider.of<UserProvider>(context, listen: false).availableLibrary;

        if (availableLibraries.isNotEmpty) {
          // 現在選択されている図書館があるかチェック
          if (currentLibraryId.isNotEmpty) {
            try {
              final currentLibrary = availableLibraries.firstWhere((library) =>
                  library['user_id'].toString() == currentLibraryId);
              // 既存の選択を維持
              selectedLibrary = currentLibrary['user_name'];
            } catch (e) {
              // 選択されていた図書館が見つからない場合は最初の図書館を選択
              selectedLibrary = availableLibraries[0]['user_name'];
              Provider.of<UserProvider>(context, listen: false)
                  .setAvailableLibrary(
                      availableLibraries[0]['user_id'].toString());
            }
          } else {
            // 初回の場合は最初の図書館を選択
            selectedLibrary = availableLibraries[0]['user_name'];
            Provider.of<UserProvider>(context, listen: false)
                .setAvailableLibrary(
                    availableLibraries[0]['user_id'].toString());
          }
        }

        isLoading = false;
      });
      print('図書館データ読み込み完了: ${availableLibraries.length}件');
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      print('図書館データの読み込みエラー: $e');
    }
  }

  void _onLibraryChanged(String? newLibraryName) {
    if (newLibraryName == null) return;

    // 選択された図書館名からuser_idを取得
    final selectedLibraryData = availableLibraries.firstWhere(
      (library) => library['user_name'] == newLibraryName,
    );

    final userId = selectedLibraryData['user_id'];

    setState(() {
      selectedLibrary = newLibraryName;
    });

    // Providerにuser_idを格納
    Provider.of<UserProvider>(context, listen: false)
        .setAvailableLibrary(userId.toString());

    // 成功メッセージを表示
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('利用図書館を「$newLibraryName」に変更しました'),
        backgroundColor: const Color(0xFF4CAF50),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, const Text('マイページ')) as PreferredSizeWidget,
      bottomNavigationBar: bottomBar(context, 3),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // プロフィールカード
            _profileCard(context),
            const SizedBox(height: 16),

            // アクションボタン
            _selectLibrary(context),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _profileCard(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF4CAF50),
            const Color(0xFF4CAF50).withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            // プロフィール画像
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person,
                size: 40,
                color: Color(0xFF4CAF50),
              ),
            ),
            const SizedBox(width: 16),

            // ユーザー情報
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FutureBuilder<String>(
                    future: _getCurrentUserName(),
                    builder: (context, snapshot) {
                      return Text(
                        snapshot.data ?? 'ユーザー名',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? 'メールアドレス',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '図書館利用者',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectLibrary(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'アクション',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),

          // 利用中の図書館変更
          _librarySelector(context),
          const SizedBox(height: 12),

          // ボタン1（空）
          ElevatedButton(
            onPressed: () {
              // TODO: 機能を実装
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('機能は準備中です')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.settings, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  '設定・プロフィール編集',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ボタン2（空）
          OutlinedButton(
            onPressed: () {
              // TODO: 機能を実装
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('機能は準備中です')),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF4CAF50)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.help_outline, color: Color(0xFF4CAF50)),
                const SizedBox(width: 8),
                const Text(
                  'ヘルプ・サポート',
                  style: TextStyle(
                    color: Color(0xFF4CAF50),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _getCurrentUserName() async {
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) return 'ユーザー名';

      final response = await Supabase.instance.client
          .from('user_data')
          .select('user_name')
          .eq('user_id', currentUser.id)
          .single();

      return response['user_name'] ?? 'ユーザー名';
    } catch (e) {
      return 'ユーザー名';
    }
  }

  Widget _librarySelector(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        // 現在選択されている図書館名を計算
        String? currentSelectedLibrary;
        if (userProvider.availableLibrary.isNotEmpty &&
            availableLibraries.isNotEmpty) {
          try {
            final currentLibrary = availableLibraries.firstWhere((library) =>
                library['user_id'].toString() == userProvider.availableLibrary);
            currentSelectedLibrary = currentLibrary['user_name'];
          } catch (e) {
            // 図書館が見つからない場合はnull
          }
        }
        final displayLibrary = currentSelectedLibrary ?? selectedLibrary;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF4CAF50)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.library_books,
                  color: Color(0xFF4CAF50),
                  size: 20,
                ),
                const SizedBox(width: 12),
                const Text(
                  '利用中の図書館:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: isLoading
                      ? const Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Color(0xFF4CAF50),
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text('読み込み中...'),
                          ],
                        )
                      : availableLibraries.isEmpty
                          ? const Text(
                              '図書館が見つかりません',
                              style: TextStyle(color: Colors.red),
                            )
                          : DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: availableLibraries.any((lib) =>
                                        lib['user_name'] == displayLibrary)
                                    ? displayLibrary
                                    : null,
                                isExpanded: true,
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: Color(0xFF4CAF50),
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: availableLibraries
                                    .map<DropdownMenuItem<String>>((library) {
                                  return DropdownMenuItem<String>(
                                    value: library['user_name'] as String,
                                    child: Text(
                                      library['user_name'] as String,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: _onLibraryChanged,
                              ),
                            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
