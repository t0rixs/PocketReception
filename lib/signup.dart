import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

Future<String> url() async {
  return await Supabase.instance.client.storage
      .from('public_bucket')
      .getPublicUrl('material/icon_green.jpg');
}

@override
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _mailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
    );

    Widget _inputbox({required String label, required Widget field}) {
      const labelWidth = 120.0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: labelWidth,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: field),
          ],
        ),
      );
    }

    return Scaffold(
        appBar: AppBar(
          title: const Text('ユーザー登録'),
          centerTitle: true,
          backgroundColor: const Color(0xFF4CAF50),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 16),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // サービスアイコン
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final screenWidth =
                                  MediaQuery.of(context).size.width;
                              final isWideScreen = screenWidth > 600;

                              return Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: isWideScreen
                                    ? Row(
                                        children: [
                                          Container(
                                            width: 80,
                                            height: 80,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: const Color(0xFF4CAF50),
                                                width: 2,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: FutureBuilder(
                                                  future: url(),
                                                  builder: (context, snapshot) {
                                                    return Image.network(
                                                      snapshot.data as String,
                                                      fit: BoxFit.contain,
                                                      errorBuilder: (context,
                                                              error,
                                                              stackTrace) =>
                                                          const Icon(
                                                        Icons.library_books,
                                                        color:
                                                            Color(0xFF4CAF50),
                                                        size: 40,
                                                      ),
                                                    );
                                                  }),
                                            ),
                                          ),
                                          const SizedBox(width: 24),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'ポケットレセプション',
                                                  style: TextStyle(
                                                    fontSize: 24,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF2E2E2E),
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  '新規アカウント作成',
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          Container(
                                            width: 80,
                                            height: 80,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: const Color(0xFF4CAF50),
                                                width: 2,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: FutureBuilder(
                                                  future: url(),
                                                  builder: (context, snapshot) {
                                                    return Image.network(
                                                      snapshot.data as String,
                                                      fit: BoxFit.contain,
                                                      errorBuilder: (context,
                                                              error,
                                                              stackTrace) =>
                                                          const Icon(
                                                        Icons.library_books,
                                                        color:
                                                            Color(0xFF4CAF50),
                                                        size: 40,
                                                      ),
                                                    );
                                                  }),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          const Text(
                                            'ポケットレセプション',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF2E2E2E),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '新規アカウント作成',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                              );
                            },
                          ),
                          const SizedBox(height: 32),

                          // フォーム
                          _inputbox(
                            label: 'ユーザーネーム',
                            field: TextFormField(
                              controller: _nameCtrl,
                              decoration: InputDecoration(
                                hintText: 'ユーザーネーム',
                                border: inputBorder,
                                filled: true,
                                fillColor: Colors.grey[50],
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return '入力してください';
                                return null;
                              },
                            ),
                          ),
                          _inputbox(
                            label: 'メールアドレス',
                            field: TextFormField(
                              controller: _mailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                hintText: 'example@mail.com',
                                border: inputBorder,
                                filled: true,
                                fillColor: Colors.grey[50],
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return '入力してください';
                                final ok =
                                    RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v);
                                return ok ? null : 'メール形式で入力してください';
                              },
                            ),
                          ),
                          _inputbox(
                            label: 'パスワード',
                            field: TextFormField(
                              controller: _passCtrl,
                              obscureText: true,
                              decoration: InputDecoration(
                                hintText: '6文字以上',
                                border: inputBorder,
                                filled: true,
                                fillColor: Colors.grey[50],
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                              ),
                              validator: (v) =>
                                  (v == null || v.isEmpty) ? '入力してください' : null,
                            ),
                          ),
                          const SizedBox(height: 32),

                          // サインアップボタン
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: signup,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF4CAF50),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              child: const Text(
                                'サインアップ',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ログインリンク
                          TextButton(
                            onPressed: onLogin,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF4CAF50),
                            ),
                            child: const Text(
                              '既存アカウントでログイン',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ));
  }

  Future<void> signup() async {
    if (_passCtrl.text.length < 6) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('パスワードは6文字以上で入力してください')));
      return;
    }
    if (_formKey.currentState!.validate()) {
      await Supabase.instance.client.auth.signUp(
        email: _mailCtrl.text,
        password: _passCtrl.text,
      );
      final u = Supabase.instance.client.auth.currentUser;
      await Supabase.instance.client.from('user_data').insert({
        'user_id': u!.id,
        'user_name': _nameCtrl.text,
        'mail_address': u.email,
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('登録が完了しました')));
      context.go('/login');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('入力内容を確認してください')));
    }
  }

  void onLogin() {
    context.go('/login');
  }
}
