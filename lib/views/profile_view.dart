import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import '../controllers/auth_controller.dart';
import 'auth_view.dart';
import 'saved_news_view.dart';
import 'history_view.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final AuthController _authController = AuthController();

  @override
  Widget build(BuildContext context) {
    // Lắng nghe trạng thái đăng nhập thời gian thực
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        User? user = snapshot.data;
        final themeProvider = Provider.of<ThemeProvider>(context);
        final bool isDark = themeProvider.themeMode == ThemeMode.dark;

        return Scaffold(
          backgroundColor: isDark ? Colors.black : Colors.grey[50],
          appBar: AppBar(
            title: const Text("CÁ NHÂN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            backgroundColor: isDark ? Colors.black87 : const Color(0xFF0D47A1),
            foregroundColor: Colors.white,
            centerTitle: true,
            elevation: 0,
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // 1. Header hiển thị thông tin User hoặc Khách
                _buildUserHeader(user, isDark),
                
                const SizedBox(height: 10),

                // 2. Nhóm tính năng Cá nhân hóa (Chỉ hiện khi đã đăng nhập)
                if (user != null) ...[
                  _buildSectionTitle("CÁ NHÂN HÓA"),
                  _buildListTile(Icons.bookmark_added_outlined, "Bài báo đã lưu", () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const SavedNewsView()));
                  }, isDark),
                  _buildListTile(Icons.history_outlined, "Lịch sử đã đọc", () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryView()));
                  }, isDark),
                ] else 
                  _buildGuestNotice(isDark),

                const SizedBox(height: 10),

                // 3. Nhóm cài đặt hệ thống
                _buildSectionTitle("CÀI ĐẶT HỆ THỐNG"),
                
                Container(
                  color: isDark ? Colors.grey[900] : Colors.white,
                  child: SwitchListTile(
                    secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode, 
                                  color: isDark ? Colors.orangeAccent : Colors.blue),
                    title: const Text("Chế độ đọc (Dark Mode)", style: TextStyle(fontSize: 15)),
                    value: isDark,
                    onChanged: (val) {
                      themeProvider.toggleTheme(val);
                    },
                  ),
                ),

                // 4. Nút Đăng xuất (Chỉ hiện khi đã đăng nhập)
                if (user != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 30),
                    child: OutlinedButton.icon(
                      onPressed: () => _showLogoutDialog(),
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      label: const Text("ĐĂNG XUẤT", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.redAccent),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // Widget hiển thị thông tin người dùng
  Widget _buildUserHeader(User? user, bool isDark) {
    String name = user?.displayName ?? (user?.email?.split('@')[0] ?? "Chào bạn!");

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: const Color(0xFF0D47A1).withOpacity(0.1),
                child: Icon(Icons.person, size: 50, color: isDark ? Colors.white : const Color(0xFF0D47A1)),
              ),
              if (user != null)
                Positioned(
                  right: 0,
                  bottom: 5,
                  child: Container(
                    width: 15, height: 15,
                    decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user != null ? name.toUpperCase() : "Khách",
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                if (user == null)
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AuthView())),
                    child: const Text("Đăng nhập ngay để đồng bộ dữ liệu", 
                      style: TextStyle(color: Color(0xFF0D47A1), fontWeight: FontWeight.w600)),
                  )
                else
                  Text(user.email!, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestNotice(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : const Color(0xFF0D47A1).withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.security, color: Color(0xFF0D47A1), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text("Đăng nhập để nhận thông báo và quản lý dữ liệu an toàn hơn.", 
              style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 25, 16, 10),
      child: Text(title,
        style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildListTile(IconData icon, String title, VoidCallback onTap, bool isDark) {
    return Container(
      color: isDark ? Colors.grey[900] : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF0D47A1), size: 22),
        title: Text(title, style: const TextStyle(fontSize: 15)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận"),
        content: const Text("Bạn có muốn đăng xuất khỏi ứng dụng?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("HỦY")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _authController.signOut();
            }, 
            child: const Text("ĐĂNG XUẤT", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}