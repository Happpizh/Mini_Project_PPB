import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _controller = AuthController();
  
  bool isLogin = true;
  bool isLoading = false;

  void _submit() {
    _controller.handleAuth(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      isLogin: isLogin,
      onLoading: (val) => setState(() => isLoading = val),
      onError: (msg) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $msg')));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.dataset, size: 80, color: Colors.green),
              const SizedBox(height: 20),
              Text(isLogin ? "Login" : "Daftar Akun", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 16),
              TextField(controller: _passwordController, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()), obscureText: true),
              const SizedBox(height: 24),
              isLoading 
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    onPressed: _submit,
                    child: Text(isLogin ? 'Masuk' : 'Daftar'),
                  ),
              TextButton(onPressed: () => setState(() => isLogin = !isLogin), child: Text(isLogin ? 'Belum punya akun? Daftar' : 'Sudah punya akun? Login'))
            ],
          ),
        ),
      ),
    );
  }
}