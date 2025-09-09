import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

@override
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _mailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _mailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ポケレスにログイン'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _inputbox(
                  label: 'メールアドレス',
                  field: TextFormField(
                    controller: _mailCtrl,
                    decoration: InputDecoration(
                      hintText: 'example@mail.com',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '入力してください';
                      return null;
                    },
                  ),
                ),
                _inputbox(
                  label: 'パスワード',
                  field: TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? '入力してください' : null,
                  ),
                ),
                const SizedBox(height: 28),
                // ボタン2つを横並び・同じ幅で
                Column(
                  children: [
                    SizedBox(
                      width: 200,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white),
                                  ),
                                )
                              : const Text('ログイン'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('アカウントをお持ちでない方は'),
                        TextButton(
                          onPressed: onSignup,
                          child: const Text('新規登録'),
                        ),
                      ],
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

  Future<void> _handleLogin() async {
    // フォームバリデーション
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _login();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ログインに失敗しました: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _login() async {
    final client = Supabase.instance.client;

    final authResponse = await client.auth.signInWithPassword(
      email: _mailCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (authResponse.user == null) {
      throw Exception('認証に失敗しました');
    }

    // lib_dataテーブルに存在するかチェック（図書館アカウントかどうか）
    final libData = await client
        .from('lib_data')
        .select('user_id')
        .eq('user_id', authResponse.user!.id)
        .maybeSingle();

    final isLibraryAccount = libData != null;

    if (mounted) {
      if (isLibraryAccount) {
        context.go('/lib');
      } else {
        context.go('/user');
      }
    }
  }

  void onSignup() {
    context.go('/signup');
  }
}

Widget _inputbox({required String label, required Widget field}) {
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
