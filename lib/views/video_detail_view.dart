import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../models/article_model.dart';
import '../controllers/news_controller.dart'; 

class VideoPlayerScreen extends StatefulWidget {
  final ArticleModel article;
  const VideoPlayerScreen({super.key, required this.article});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late YoutubePlayerController _controller;
  final NewsController _newsController = NewsController();
  
  bool _isLiked = false;
  late int _localLikes;
  late bool _isSaved;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.article.isSaved;
    _localLikes = widget.article.likes;
    _isLiked = false; 

    final videoId = YoutubePlayer.convertUrlToId(widget.article.videoUrl);
    _controller = YoutubePlayerController(
      initialVideoId: videoId ?? '',
      flags: const YoutubePlayerFlags(
        autoPlay: true, 
        mute: false,
        disableDragSeek: false,
      ),
    );
  }

  void _toggleLike() {
    HapticFeedback.lightImpact(); 
    setState(() {
      if (_isLiked) {
        _isLiked = false;
        _localLikes--;
      } else {
        _isLiked = true;
        _localLikes++;
      }
    });

    _newsController.toggleLikeArticle(
      widget.article.id, 
      widget.article.likes,
      !_isLiked, 
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0D47A1);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("XEM VIDEO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView( 
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TRÌNH PHÁT VIDEO
            YoutubePlayer(
              controller: _controller, 
              showVideoProgressIndicator: true,
              progressIndicatorColor: Colors.red,
            ),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.article.title, 
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.3)
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.history_toggle_off_rounded, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        "${widget.article.sourceName} • ${widget.article.formattedTime}",
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                  const Divider(height: 28, thickness: 0.8),
                  
                  // 2. THANH TƯƠNG TÁC
                  _buildInteractionBar(primaryColor),
                  
                  const SizedBox(height: 16),
                  
                  // 3. PHẦN MÔ TẢ (SỬA LỖI GẠCH ĐỎ TRIỆT ĐỂ)
                  _buildDescriptionSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Hàm xử lý mô tả để tránh lỗi Null-safety và gạch đỏ
  Widget _buildDescriptionSection() {
    // Ép kiểu sang String? một cách an toàn [Image of Flutter Null Safety operators]
    final String? content = widget.article.content as String?;
    
    if (content != null && content.trim().isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Text(
          content,
          style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
        ),
      );
    }
    return const SizedBox.shrink(); // Trả về widget rỗng nếu không có nội dung
  }

  Widget _buildInteractionBar(Color primaryColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildActionButton(
            icon: _isLiked ? Icons.favorite : Icons.favorite_border_rounded,
            label: "$_localLikes",
            color: _isLiked ? Colors.red : Colors.grey[700]!,
            onTap: _toggleLike,
          ),
          _buildActionButton(
            icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            label: _isSaved ? "Đã lưu" : "Lưu",
            color: _isSaved ? Colors.orange : Colors.grey[700]!,
            onTap: () async {
              HapticFeedback.selectionClick();
              setState(() => _isSaved = !_isSaved);
              await _newsController.toggleSaveArticle(widget.article);
            },
          ),
          _buildActionButton(
            icon: Icons.share_rounded,
            label: "Chia sẻ",
            color: primaryColor,
            onTap: () {
              HapticFeedback.mediumImpact();
              Share.share(
                "Xem video cảnh báo an ninh mạng: ${widget.article.title}\nLink: ${widget.article.videoUrl}",
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon, 
    required String label, 
    required Color color, 
    required VoidCallback onTap
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}