import 'package:cloud_firestore/cloud_firestore.dart';

class ArticleModel {
  final String id;
  final String title;
  final String? content;
  final String imageUrl;
  final String videoUrl;
  final String sourceName;
  final String category;
  final String type;
  final int likes;
  final DateTime createdAt;
  bool isSaved;

  ArticleModel({
    required this.id,
    required this.title,
    this.content,
    required this.imageUrl,
    required this.videoUrl,
    required this.sourceName,
    required this.category,
    required this.type,
    required this.likes,
    required this.createdAt,
    this.isSaved = false,
  });

  // HÀM COPYWITH: Giúp cập nhật trạng thái Like/Save nhanh chóng
  ArticleModel copyWith({bool? isSaved, int? likes}) {
    return ArticleModel(
      id: id,
      title: title,
      content: content,
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      sourceName: sourceName,
      category: category,
      type: type,
      likes: likes ?? this.likes,
      createdAt: createdAt,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  String get formattedTime {
    final now = DateTime.now();
    final localCreatedAt = createdAt.toLocal();
    final difference = now.difference(localCreatedAt);

    if (difference.isNegative || difference.inSeconds < 30) return "Vừa xong";
    if (difference.inMinutes < 60) return "${difference.inMinutes} phút trước";
    if (difference.inHours < 24) return "${difference.inHours} giờ trước";
    if (difference.inDays < 7) return "${difference.inDays} ngày trước";
    return "${localCreatedAt.day}/${localCreatedAt.month}/${localCreatedAt.year}";
  }

  List<String> get searchKeywords {
    List<String> keywords = [];
    String cleanTitle = title.toLowerCase();
    List<String> words = cleanTitle.split(' ');
    for (var word in words) {
      String temp = "";
      for (var i = 0; i < word.length; i++) {
        temp += word[i];
        keywords.add(temp);
      }
    }
    return keywords.toSet().toList();
  }

  factory ArticleModel.fromMap(String id, Map<String, dynamic> map) {
    return ArticleModel(
      id: id,
      title: map['title']?.toString() ?? '',
      content: map['content'] as String?,
      imageUrl: map['imageUrl']?.toString() ?? '',
      videoUrl: map['videoUrl']?.toString() ?? '',
      sourceName: map['sourceName']?.toString() ?? 'Báo An Ninh',
      category: map['category']?.toString() ?? 'Tin tức',
      type: map['type']?.toString() ?? 'news',
      // Ép kiểu an toàn cho likes để tránh lỗi double/int
      likes: int.tryParse(map['likes']?.toString() ?? '0') ?? 0,
      createdAt: map['createdAt'] is Timestamp 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      isSaved: map['isSaved'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'sourceName': sourceName,
      'category': category,
      'type': type,
      'likes': likes,
      'createdAt': Timestamp.fromDate(createdAt),
      'searchKeywords': searchKeywords,
      'isSaved': isSaved,
    };
  }
}