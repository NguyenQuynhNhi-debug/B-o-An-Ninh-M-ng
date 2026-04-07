import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/article_model.dart';
import 'news_detail_view.dart';
import 'video_detail_view.dart'; 

class NotificationView extends StatelessWidget {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0D47A1);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Thông báo", 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        centerTitle: true,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded, size: 22),
            onPressed: () => _markAllAsRead(context),
            tooltip: "Đánh dấu đã đọc",
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Lấy dữ liệu tin tức mới nhất để làm thông báo
        stream: FirebaseFirestore.instance
            .collection('news')
            .orderBy('createdAt', descending: true)
            .limit(30)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _buildErrorState();
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: primaryColor));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return _buildEmptyState();

          return ListView.separated(
            itemCount: docs.length,
            padding: const EdgeInsets.symmetric(vertical: 10),
            physics: const BouncingScrollPhysics(),
            separatorBuilder: (context, index) => const Divider(height: 1, indent: 85),
            itemBuilder: (context, index) {
              final article = ArticleModel.fromMap(
                docs[index].id, 
                docs[index].data() as Map<String, dynamic>
              );

              // Sử dụng getter formattedTime từ ArticleModel đã cập nhật
              bool isNew = DateTime.now().difference(article.createdAt).inHours < 24;

              return _buildNotificationItem(context, article, isNew, primaryColor);
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context, ArticleModel article, bool isNew, Color primaryColor) {
    bool isVideo = article.type == "video" || article.type == "short_video";

    return Dismissible(
      key: Key(article.id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        // Xóa thông báo khỏi Firestore
        FirebaseFirestore.instance.collection('news').doc(article.id).delete();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Đã dọn dẹp thông báo: ${article.title}"),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 25),
        color: Colors.redAccent.withOpacity(0.9),
        child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
      ),
      child: InkWell(
        onTap: () {
          // Điều hướng thông minh dựa trên loại bài viết
          if (isVideo) {
            // ĐÃ SỬA: Chuyển sang VideoPlayerScreen (khớp với import trên)
            Navigator.push(context, MaterialPageRoute(
              builder: (context) => VideoPlayerScreen(article: article)));
          } else {
            Navigator.push(context, MaterialPageRoute(
              builder: (context) => NewsDetailView(article: article)));
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: isNew ? primaryColor.withOpacity(0.05) : Colors.transparent,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: isVideo ? Colors.red[50] : primaryColor.withOpacity(0.1),
                    child: Icon(
                      isVideo ? Icons.play_circle_fill_rounded : Icons.shield_rounded,
                      color: isVideo ? Colors.red : primaryColor,
                      size: 26,
                    ),
                  ),
                  if (isNew)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: isNew ? FontWeight.bold : FontWeight.w600,
                        fontSize: 14.5,
                        height: 1.3,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isVideo 
                          ? "📢 Video mới: Cập nhật kỹ năng phòng vệ mạng" 
                          : "📰 Tin từ: ${article.sourceName}",
                      style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.history_toggle_off_rounded, size: 13, color: Colors.grey[400]),
                        const SizedBox(width: 5),
                        Text(
                          article.formattedTime, // ĐÃ SỬA: Dùng trực tiếp getter từ Model
                          style: TextStyle(fontSize: 11.5, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _markAllAsRead(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã đánh dấu đọc tất cả thông báo")),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_rounded, size: 100, color: Colors.grey[100]),
          const SizedBox(height: 20),
          const Text("Hộp thư đang trống", 
            style: TextStyle(color: Colors.black54, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Bạn sẽ nhận được thông báo khi có tin mới.", 
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_rounded, color: Colors.redAccent, size: 40),
          SizedBox(height: 12),
          Text("Lỗi đồng bộ thông báo", style: TextStyle(fontWeight: FontWeight.bold)),
          Text("Vui lòng kiểm tra kết nối internet của bạn."),
        ],
      ),
    );
  }
}