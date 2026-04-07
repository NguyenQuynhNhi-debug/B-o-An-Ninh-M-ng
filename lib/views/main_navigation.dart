import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Để dùng hiệu ứng rung
import 'home_view.dart';
import 'video_view.dart';
import 'shorts_view.dart';
import 'report_view.dart';
import 'profile_view.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // Danh sách 5 màn hình chính
  final List<Widget> _screens = [
    const HomeView(),
    const VideoListView(),     
    const ShortsView(),  
    const ReportView(), 
    const ProfileView(),
  ];

  void _onItemTapped(int index) {
    if (_selectedIndex == index) return;
    
    // Tạo hiệu ứng rung nhẹ khi chuyển tab giúp trải nghiệm mượt hơn
    HapticFeedback.lightImpact(); 
    
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0D47A1);

    return Scaffold(
      // Sử dụng IndexedStack để giữ trạng thái các trang không bị load lại
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        // Thêm bóng đổ nhẹ cho thanh điều hướng bên dưới
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: primaryColor,
          unselectedItemColor: Colors.grey[500],
          // Tinh chỉnh font size để tránh lỗi tràn 48 pixels
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold, 
            fontSize: 10,
            letterSpacing: 0.2,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 10,
            letterSpacing: 0.2,
          ),
          // Giảm kích thước icon một chút để hài hòa hơn
          iconSize: 22, 
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined), 
              activeIcon: Icon(Icons.home_rounded), 
              label: 'Trang chủ',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.play_circle_outline), 
              activeIcon: Icon(Icons.play_circle_filled_rounded), 
              label: 'Video',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bolt_outlined), 
              activeIcon: Icon(Icons.bolt_rounded), 
              label: 'Tin ngắn',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.report_gmailerrorred_outlined), 
              activeIcon: Icon(Icons.report_gmailerrorred_rounded), 
              label: 'Báo cáo',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), 
              activeIcon: Icon(Icons.person_rounded), 
              label: 'Cá nhân',
            ),
          ],
        ),
      ),
    );
  }
}