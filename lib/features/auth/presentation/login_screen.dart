import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:warung_hanimur_aplikasi_kasir/features/pos/presentation/cashier_selection_screen.dart';
// Import file-file tujuan navigasi Bos (sesuaikan jalurnya)
import '../../pos/presentation/cashier_selection_screen.dart';
// import '../dashboard/presentation/dashboard_screen.dart'; // Aktifkan jika sudah ada file dashboard

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan Password tidak boleh kosong!'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        // 1. PROSES LOGIN KE FIREBASE
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (!mounted) return;

        // 2. LOGIKA PEMISAH JALUR (ROLE)
        if (email == "mihyau12345@gmail.com") {
          // KHUSUS KASIR: Masuk ke Pilih Nama Karyawan (Tati, Laras, dkk)
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const CashierSelectionScreen()),
          );
        } else {
          // SELAIN EMAIL DI ATAS (OWNER/ADMIN): Masuk ke Dashboard Utama
          // Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DashboardScreen()));
          // Jika Bos pakai route name:
          Navigator.pushReplacementNamed(context, '/dashboard');
        }

      } else {
        // PROSES DAFTAR AKUN BARU
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akun berhasil dibuat! Silakan masuk.'), backgroundColor: Colors.green),
          );
          setState(() => _isLogin = true);
        }
      }
    } catch (e) {
      if (mounted) {
        String pesanError = "Terjadi kesalahan";
        if (e is FirebaseAuthException) {
          if (e.code == 'user-not-found') pesanError = "Email tidak terdaftar";
          else if (e.code == 'wrong-password') pesanError = "Password salah";
          else pesanError = e.message ?? pesanError;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $pesanError'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[50],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // LOGO
                  Container(
                    height: 120,
                    width: 120,
                    decoration: const BoxDecoration(color: Colors.transparent),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.asset(
                        'assets/logo_hanimur.jpeg',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.store, size: 80, color: Colors.teal),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _isLogin ? 'Masuk ke Warung Hanimur' : 'Daftar Akun Baru',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal[900]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  
                  // INPUT EMAIL
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // INPUT PASSWORD
                  TextField(
                    controller: _passwordController,
                    obscureText: !_isPasswordVisible,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                      ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // TOMBOL LOGIN
                  _isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal[800],
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 55),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _submit,
                          child: Text(_isLogin ? 'MASUK' : 'DAFTAR', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                  
                  const SizedBox(height: 20),
                  
                  // TOGGLE LOGIN / REGISTER
                  TextButton(
                    onPressed: () => setState(() => _isLogin = !_isLogin),
                    child: Text(
                      _isLogin ? 'Belum punya akun? Daftar di sini' : 'Sudah punya akun? Masuk di sini',
                      style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}