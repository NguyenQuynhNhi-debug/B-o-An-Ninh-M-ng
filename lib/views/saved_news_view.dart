import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/article_model.dart';
import '../controllers/news_controller.dart';
import 'news_detail_view.dart';
import 'video_detail_view.dart';

class SavedNewsView extends StatefulWidget {
  const SavedNewsView({super.key});

  @override
  State<SavedNewsView> createState() => _SavedNewsViewState();
}

class _SavedNewsViewState extends State<SavedNewsView> {
  final NewsController _newsController = NewsController();
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? "";
  final Color primaryColor = const Color(0xFF0D47A1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("BÀI BÁO ĐÃ LƯU", 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: _uid.isEmpty 
        ? _buildEmptyState("Vui lòng đăng nhập để xem bài viết đã lưu")
        : StreamBuilder<List<ArticleModel>>(
            // Lấy dữ liệu từ sub-collection 'saved_news' của User hiện tại
            stream: _getSavedNewsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (snapshot.hasError) {
                return Center(child: Text("Lỗi: ${snapshot.error}"));
              }

              final savedList = snapshot.data ?? [];
              
              if (savedList.isEmpty) {
                return _buildEmptyState("Bạn chưa lưu bài viết nào");
              }

              return ListView.builder(
                padding: EdgeInsets.zero, // Xóa khoảng trống đầu danh sách
                itemCount: savedList.length,
                itemBuilder: (context, index) {
                  final article = savedList[index];
                  // Đánh dấu là đã lưu để icon bookmark hiện đúng màu
                  article.isSaved = true; 
                  return _buildSavedItem(article);
                },
              );
            },
          ),
    );
  }

  // Hàm lấy Stream dữ liệu từ Firebase
  Stream<List<ArticleModel>> _getSavedNewsStream() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('saved_news')
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ArticleModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Widget _buildSavedItem(ArticleModel article) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            article.imageUrl,
            width: 100, height: 75, fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              width: 100, height: 75, color: Colors.grey[200], 
              child: const Icon(Icons.broken_image)),
          ),
        ),
        title: Text(article.title, 
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), 
          maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text("${article.sourceName} • ${article.formattedTime}", 
          style: const TextStyle(fontSize: 11)),
        trailing: IconButton(
          icon: const Icon(Icons.bookmark_remove_rounded, color: Colors.orange),
          onPressed: () async {
            // Thực hiện bỏ lưu trực tiếp
            await _newsController.toggleSaveArticle(article);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Đã xóa khỏi danh sách lưu")),
              );
            }
          },
        ),
        onTap: () {
          if (article.type == "video" || article.type == "short_video") {
            Navigator.push(context, MaterialPageRoute(builder: (c) => VideoPlayerScreen(article: article)));
          } else {
            Navigator.push(context, MaterialPageRoute(builder: (c) => NewsDetailView(article: article)));
          }
        },
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border_rounded, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}