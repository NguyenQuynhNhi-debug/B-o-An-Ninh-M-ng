import 'package:firebase_auth/firebase_auth.dart';

// Lớp xử lý logic liên quan đến xác thực tài khoản người dùng
class AuthController {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Lấy thông tin người dùng hiện tại
  User? get currentUser => _auth.currentUser;

  // 1. ĐĂNG KÝ: Đã cập nhật nhận 3 tham số để sửa lỗi gạch đỏ
  Future<String?> register(String name, String email, String password) async {
    try {
      // Tạo tài khoản mới trên Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email, 
        password: password,
      );

      // Cập nhật Họ tên (DisplayName) vào Profile của Firebase
      await userCredential.user?.updateDisplayName(name);
      
      // Gửi email xác thực tài khoản
      await userCredential.user?.sendEmailVerification();

      return "success";
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        return "Mật khẩu quá yếu, bạn hãy đặt dài hơn nhé.";
      } else if (e.code == 'email-already-in-use') {
        return "Email này đã được sử dụng cho tài khoản khác.";
      } else if (e.code == 'invalid-email') {
        return "Định dạng Email không hợp lệ.";
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // 2. ĐĂNG NHẬP
  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return "success";
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return "Email hoặc mật khẩu không chính xác.";
      }
      return "Lỗi đăng nhập: ${e.message}";
    } catch (e) {
      return e.toString();
    }
  }

  // 3. QUÊN MẬT KHẨU: Gửi link khôi phục về Email
  Future<String?> resetPassword(String email) async {
    try {
      if (email.isEmpty) return "Vui lòng nhập email để nhận link khôi phục.";
      
      await _auth.sendPasswordResetEmail(email: email);
      return "success";
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return "Không tìm thấy tài khoản với email này.";
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // 4. ĐĂNG XUẤT
  Future<void> signOut() async {
    await _auth.signOut();
  }
}