import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:visibility_detector/visibility_detector.dart'; 
import '../models/article_model.dart';
import '../controllers/news_controller.dart';

class ShortsView extends StatelessWidget {
  const ShortsView({super.key});

  @override
  Widget build(BuildContext context) {
    final NewsController newsController = NewsController();

    return Scaffold(
      backgroundColor: Colors.black,
      body: StreamBuilder<List<ArticleModel>>(
        // Lấy dữ liệu từ mục 'Tin ngắn' trên Firestore
        stream: newsController.getNewsStream('Tin ngắn'), 
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Lỗi tải video", style: TextStyle(color: Colors.white)));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2));
          }

          final videos = snapshot.data ?? [];
          if (videos.isEmpty) {
            return const Center(child: Text("Chưa có video cảnh báo nào", style: TextStyle(color: Colors.white)));
          }

          return PageView.builder(
            scrollDirection: Axis.vertical, 
            itemCount: videos.length,
            itemBuilder: (context, index) {
              return ShortVideoItem(article: videos[index]);
            },
          );
        },
      ),
    );
  }
}

class ShortVideoItem extends StatefulWidget {
  final ArticleModel article;
  const ShortVideoItem({super.key, required this.article});

  @override
  State<ShortVideoItem> createState() => _ShortVideoItemState();
}

class _ShortVideoItemState extends State<ShortVideoItem> {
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
    
    String? videoId = YoutubePlayer.convertUrlToId(widget.article.videoUrl);
    _controller = YoutubePlayerController(
      initialVideoId: videoId ?? '',
      flags: const YoutubePlayerFlags(
        autoPlay: false, 
        mute: false,
        loop: true,
        disableDragSeek: true,
        hideControls: true, 
      ),
    );
  }

  // HÀM XỬ LÝ LIKE/TIM ĐỒNG BỘ
  void _handleLike() {
    HapticFeedback.mediumImpact(); 
    setState(() {
      if (_isLiked) {
        _isLiked = false;
        _localLikes--;
      } else {
        _isLiked = true;
        _localLikes++;
      }
    });
    // Gọi hàm toggle từ NewsController
    _newsController.toggleLikeArticle(widget.article.id, widget.article.likes, !_isLiked);
  }

  // HÀM XỬ LÝ LƯU BÀI ĐỒNG BỘ
  void _handleSave() async {
    HapticFeedback.lightImpact();
    setState(() => _isSaved = !_isSaved);
    await _newsController.toggleSaveArticle(widget.article);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key(widget.article.id),
      onVisibilityChanged: (visibilityInfo) {
        if (mounted) {
          if (visibilityInfo.visibleFraction > 0.8) {
            _controller.play();
            // TỰ ĐỘNG THÊM VÀO LỊCH SỬ KHI XEM
            _newsController.addToHistory(widget.article);
          } else {
            _controller.pause();
          }
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. TRÌNH PHÁT VIDEO
          GestureDetector(
            onDoubleTap: _handleLike,
            onTap: () => _controller.value.isPlaying ? _controller.pause() : _controller.play(),
            child: Center(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width,
                  height: MediaQuery.of(context).size.width * (16 / 9),
                  child: YoutubePlayer(
                    controller: _controller,
                    aspectRatio: 9 / 16,
                  ),
                ),
              ),
            ),
          ),

          // 2. PHỦ GRADIENT
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.8)
                  ],
                  stops: const [0.0, 0.2, 0.7, 1.0],
                ),
              ),
            ),
          ),

          // 3. CỘT NÚT TƯƠNG TÁC
          Positioned(
            right: 15,
            bottom: 100,
            child: Column(
              children: [
                _interactionButton(
                  icon: _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  label: "$_localLikes",
                  color: _isLiked ? Colors.red : Colors.white,
                  onTap: _handleLike,
                ),
                const SizedBox(height: 25),
                _interactionButton(
                  icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  label: "Lưu",
                  color: _isSaved ? Colors.orange : Colors.white,
                  onTap: _handleSave,
                ),
                const SizedBox(height: 25),
                _interactionButton(
                  icon: Icons.reply_rounded,
                  label: "Gửi",
                  color: Colors.white,
                  onTap: () {
                    Share.share("Cảnh báo: ${widget.article.title}\nLink: ${widget.article.videoUrl}");
                  },
                ),
              ],
            ),
          ),

          // 4. THÔNG TIN MÔ TẢ
          Positioned(
            left: 15,
            bottom: 40,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white24,
                        child: Icon(Icons.shield_rounded, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.article.sourceName,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _interactionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 32, shadows: const [Shadow(blurRadius: 10, color: Colors.black54)]),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}