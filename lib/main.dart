import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://ifxkwijtqmkgcsxvgxqv.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlmeGt3aWp0cW1rZ2NzeHZneHF2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY5NjIwNjUsImV4cCI6MjA3MjUzODA2NX0.cI9S24ipNDErcYPuUSjcYtD9lK69hvIVh-ocHfJCqQs',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Library App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const AuthScreen(), // 起動時にユーザー登録画面を出す
    );
  }
}

/// =====================
/// ユーザー登録 / ログイン
/// =====================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _pref;
  final _cardCtrl = TextEditingController();
  final _mailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  final _prefs = const [
    '北海道',
    '青森',
    '岩手',
    '宮城',
    '秋田',
    '山形',
    '福島',
    '茨城',
    '栃木',
    '群馬',
    '埼玉',
    '千葉',
    '東京',
    '神奈川',
    '新潟',
    '富山',
    '石川',
    '福井',
    '山梨',
    '長野',
    '岐阜',
    '静岡',
    '愛知',
    '三重',
    '滋賀',
    '京都',
    '大阪',
    '兵庫',
    '奈良',
    '和歌山',
    '鳥取',
    '島根',
    '岡山',
    '広島',
    '山口',
    '徳島',
    '香川',
    '愛媛',
    '高知',
    '福岡',
    '佐賀',
    '長崎',
    '熊本',
    '大分',
    '宮崎',
    '鹿児島',
    '沖縄',
  ];

  @override
  void dispose() {
    _cardCtrl.dispose();
    _mailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget _rowField({required String label, required Widget field}) {
    const labelWidth = 120.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(child: field),
        ],
      ),
    );
  }

  void _onSignup() {
    if (_formKey.currentState!.validate()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _onLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ユーザー登録'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _rowField(
                  label: '住んでいる県',
                  field: DropdownButtonFormField<String>(
                    value: _pref,
                    items:
                        _prefs
                            .map(
                              (p) => DropdownMenuItem(value: p, child: Text(p)),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => _pref = v),
                    decoration: InputDecoration(
                      isDense: true,
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) => v == null ? '選択してください' : null,
                  ),
                ),
                _rowField(
                  //a
                  label: '図書カードの番号',
                  field: TextFormField(
                    controller: _cardCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      //a
                      hintText: '例）123456789',
                      border: inputBorder,
                      filled: true,
                    ),
                    maxLength: 9, // 入力は9桁まで
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return '入力してください';
                      }
                      if (!RegExp(r'^[0-9]+$').hasMatch(v)) {
                        return '数字のみ入力してください';
                      }
                      if (v.length != 9) {
                        return '9桁の番号を入力してください';
                      }
                      return null;
                    },
                  ),
                ),

                _rowField(
                  label: 'メールアドレス',
                  field: TextFormField(
                    controller: _mailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'example@mail.com',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '入力してください';
                      final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v);
                      return ok ? null : 'メール形式で入力してください';
                    },
                  ),
                ),
                _rowField(
                  label: 'パスワード',
                  field: TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: '8文字以上推奨',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator:
                        (v) => (v == null || v.isEmpty) ? '入力してください' : null,
                  ),
                ),
                const SizedBox(height: 28),
                // ボタン2つを横並び・同じ幅で
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _onSignup,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('サインアップ'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _onLogin,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('ログイン'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ========== ダミーのホーム ==========
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: const Center(child: Text('ログイン後のホーム画面')),
    );
  }
}
