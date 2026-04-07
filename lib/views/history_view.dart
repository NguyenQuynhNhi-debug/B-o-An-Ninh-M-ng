import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/article_model.dart';
import 'news_detail_view.dart';
import 'video_detail_view.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? "";
    const primaryColor = Color(0xFF0D47A1);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("LỊCH SỬ ĐÃ ĐỌC", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: uid.isEmpty 
        ? const Center(child: Text("Vui lòng đăng nhập để xem lịch sử"))
        : StreamBuilder<List<ArticleModel>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('history')
                .orderBy('viewedAt', descending: true) // Sắp xếp tin mới xem lên đầu
                .limit(50) // Giới hạn 50 tin gần nhất cho mượt
                .snapshots()
                .map((snapshot) => snapshot.docs
                    .map((doc) => ArticleModel.fromMap(doc.id, doc.data()))
                    .toList()),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final history = snapshot.data ?? [];
              if (history.isEmpty) return _buildEmpty("Bạn chưa đọc bài viết nào");

              return ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: history.length,
                itemBuilder: (context, index) => _buildHistoryItem(context, history[index]),
              );
            },
          ),
    );
  }

  Widget _buildHistoryItem(BuildContext context, ArticleModel article) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(article.imageUrl, width: 80, height: 60, fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Container(width: 80, height: 60, color: Colors.grey[200])),
      ),
      title: Text(article.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), maxLines: 2),
      subtitle: Text(article.sourceName, style: const TextStyle(fontSize: 11)),
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (c) => 
          article.type.contains('video') ? VideoPlayerScreen(article: article) : NewsDetailView(article: article)));
      },
    );
  }

  Widget _buildEmpty(String msg) {
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.history, size: 64, color: Colors.grey[300]),
        Text(msg, style: const TextStyle(color: Colors.grey)),
      ],
    ));
  }
}