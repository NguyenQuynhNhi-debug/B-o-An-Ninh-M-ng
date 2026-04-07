import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/auth_controller.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key});

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final AuthController _authController = AuthController();
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  bool _isLogin = true; 
  bool _isLoading = false; 
  bool _obscureText = true; 

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // HÀM XỬ LÝ CHÍNH
  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    
    String? result;

    try {
      if (_isLogin) {
        // Đăng nhập
        result = await _authController.login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        // Đăng ký
        result = await _authController.register(
          _nameController.text.trim(),         
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      }

      if (mounted) {
        setState(() => _isLoading = false);
        if (result == "success") {
          HapticFeedback.lightImpact(); // Rung nhẹ khi thành công

          // 1. Hiển thị thông báo thành công
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isLogin 
                ? "Đăng nhập thành công! Chào mừng bạn đã đến với Báo An Ninh Mạng." 
                : "Đăng ký thành công! Bạn có thể đăng nhập ngay."),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green[700],
              duration: const Duration(seconds: 2), // Hiển thị trong 2 giây
            ),
          );

          // 2. Chuyển hướng người dùng
          if (_isLogin) {
            // Nếu đăng nhập: Quay lại trang trước đó (thường là trang Cá nhân)
            // Hoặc dùng Navigator.pushReplacementNamed(context, '/home') nếu muốn về thẳng Home
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) Navigator.pop(context); 
            });
          } else {
            // Nếu đăng ký: Chuyển sang chế độ đăng nhập để người dùng nhập lại
            setState(() => _isLogin = true);
            _formKey.currentState!.reset();
          }
        } else {
          _showErrorDialog(result ?? "Đã có lỗi xảy ra");
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorDialog("Lỗi hệ thống: $e");
      }
    }
  }

  void _handleResetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showErrorDialog("Vui lòng nhập email hợp lệ để nhận link khôi phục.");
      return;
    }

    setState(() => _isLoading = true);
    final result = await _authController.resetPassword(email);
    
    if (mounted) {
      setState(() => _isLoading = false);
      if (result == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Link khôi phục mật khẩu đã được gửi!")),
        );
      } else {
        _showErrorDialog(result ?? "Không thể gửi email khôi phục.");
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.security_update_warning_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text("Cảnh báo bảo mật", style: TextStyle(fontSize: 18)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: const Text("Đã hiểu", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)))
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0D47A1);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Hero(
                    tag: 'app_logo',
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.1), blurRadius: 20)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset('assets/Logo0.png', height: 110),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    _isLogin ? "ĐĂNG NHẬP" : "THÀNH VIÊN MỚI",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: primaryColor, letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 10),
                  const Text("Hệ thống tin tức An Ninh Mạng", style: TextStyle(color: Colors.blueGrey, fontSize: 13)),
                  const SizedBox(height: 40),

                  if (!_isLogin) ...[
                    _buildTextField(
                      controller: _nameController,
                      label: "Họ và tên của bạn",
                      icon: Icons.person_add_alt_1_rounded,
                      textInputAction: TextInputAction.next,
                      validator: (val) => val!.trim().length < 2 ? "Tên quá ngắn" : null,
                    ),
                    const SizedBox(height: 20),
                  ],

                  _buildTextField(
                    controller: _emailController,
                    label: "Địa chỉ Email",
                    icon: Icons.alternate_email_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (val) => (val == null || !val.contains('@')) ? "Email không đúng định dạng" : null,
                  ),
                  const SizedBox(height: 20),

                  _buildTextField(
                    controller: _passwordController,
                    label: "Mật khẩu bảo mật",
                    icon: Icons.fingerprint_rounded,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (val) => val!.length < 6 ? "Mật khẩu phải từ 6 ký tự" : null,
                  ),

                  if (_isLogin)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _handleResetPassword,
                        child: const Text("Quên mật khẩu?", 
                          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ),
                  
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: primaryColor.withOpacity(0.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _isLoading 
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_isLogin ? "TIẾP TỤC" : "ĐĂNG KÝ NGAY", 
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_isLogin ? "Bạn chưa có tài khoản?" : "Đã có tài khoản rồi?", style: const TextStyle(color: Colors.grey)),
                      TextButton(
                        onPressed: () {
                          _formKey.currentState!.reset();
                          setState(() => _isLogin = !_isLogin);
                        },
                        child: Text(_isLogin ? "Đăng ký" : "Đăng nhập", 
                          style: const TextStyle(fontWeight: FontWeight.w900, color: primaryColor)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    void Function(String)? onFieldSubmitted,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword && _obscureText,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF0D47A1), size: 22),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(_obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
          onPressed: () => setState(() => _obscureText = !_obscureText),
        ) : null,
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 1.5),
        ),
      ),
    );
  }
}