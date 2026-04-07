import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/article_model.dart';

class NewsController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 1. LẤY TIN TỨC THEO DANH MỤC (Trang chủ)
  // Index cần: category (Asc) + createdAt (Desc) -> Viết thường hoàn toàn!
  Stream<List<ArticleModel>> getNewsStream(String category) {
    return _db.collection('news')
        .where('category', isEqualTo: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ArticleModel.fromMap(
                doc.id, 
                doc.data() as Map<String, dynamic>))
            .toList());
  }

  // 2. LẤY VIDEO & TIN NGẮN (Trang Video)
  // LƯU Ý: Nếu vẫn lỗi Index, hãy click vào link trong Debug Console của VS Code
  Stream<List<ArticleModel>> getVideoNewsStream() {
    return _db.collection('news')
        .where('type', whereIn: ['video']) 
        .orderBy('createdAt', descending: true) // Sắp xếp theo thời gian mới nhất
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ArticleModel.fromMap(
                doc.id, 
                doc.data() as Map<String, dynamic>))
            .toList());
  }

  // 3. LẤY NỘI DUNG ĐÃ LIKE (Trang Theo dõi)
  // Index cần: likes (Desc) + type (Asc)
  Stream<List<ArticleModel>> getLikedContentStream(String filterType) {
    Query query = _db.collection('news').where('likes', isGreaterThan: 0);

    if (filterType != 'all') {
      query = query.where('type', isEqualTo: filterType);
    }

    return query
        .orderBy('likes', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ArticleModel.fromMap(
                doc.id, 
                doc.data() as Map<String, dynamic>))
            .toList());
  }

  // 4. XỬ LÝ LIKE / UNLIKE HAI CHIỀU
  Future<void> toggleLikeArticle(String docId, int currentLikes, bool isCurrentlyLiked) async {
    try {
      int newLikes = isCurrentlyLiked ? (currentLikes - 1) : (currentLikes + 1);
      if (newLikes < 0) newLikes = 0; 

      await _db.collection('news').doc(docId).update({
        'likes': newLikes,
      });
    } catch (e) {
      print("Lỗi xử lý Like: $e");
    }
  }

  // 5. LƯU / BỎ LƯU BÀI VIẾT
  Future<void> toggleSaveArticle(ArticleModel article) async {
    User? user = _auth.currentUser;

    if (user != null) {
      final docRef = _db.collection('users').doc(user.uid).collection('saved_news').doc(article.id);
      final doc = await docRef.get();

      if (doc.exists) {
        await docRef.delete();
      } else {
        await docRef.set({
          ...article.toMap(),
          'savedAt': FieldValue.serverTimestamp(),
          'isSaved': true,
        });
      }
    } else {
      // Lưu offline
      final prefs = await SharedPreferences.getInstance();
      List<String> savedIds = prefs.getStringList('saved_news_ids') ?? [];
      if (savedIds.contains(article.id)) {
        savedIds.remove(article.id);
      } else {
        savedIds.add(article.id);
      }
      await prefs.setStringList('saved_news_ids', savedIds);
    }
  }

  // 6. LƯU LỊCH SỬ ĐÃ XEM
  Future<void> addToHistory(ArticleModel article) async {
    User? user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).collection('history').doc(article.id).set({
        ...article.toMap(),
        'viewedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // 7. TÌM KIẾM THÔNG MINH
  Future<List<ArticleModel>> getSearchSuggestions(String query) async {
    if (query.isEmpty) return [];
    String lowercaseQuery = query.toLowerCase();

    final snapshot = await _db
        .collection('news')
        .where('searchKeywords', arrayContains: lowercaseQuery)
        .limit(10)
        .get();

    return snapshot.docs
        .map((doc) => ArticleModel.fromMap(
            doc.id, 
            doc.data() as Map<String, dynamic>))
        .toList();
  }
}