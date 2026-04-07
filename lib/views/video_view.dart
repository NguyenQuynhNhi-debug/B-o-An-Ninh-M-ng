import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; 
import '../controllers/news_controller.dart';
import '../models/article_model.dart';
import 'video_detail_view.dart'; 

class VideoListView extends StatefulWidget {
  const VideoListView({super.key});

  @override
  State<VideoListView> createState() => _VideoListViewState();
}

class _VideoListViewState extends State<VideoListView> {
  final NewsController _newsController = NewsController();
  final Color primaryColor = const Color(0xFF0D47A1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Màu nền xám nhạt để nổi bật thẻ video
      appBar: AppBar(
        title: const Text("VIDEO", 
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 0.8)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<List<ArticleModel>>(
        // Lấy tất cả nội dung có type là 'video' hoặc 'short_video'
        stream: _newsController.getVideoNewsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF0D47A1)));
          }
          
          if (snapshot.hasError) {
            return _buildErrorUI(snapshot.error.toString());
          }
          
          final videos = snapshot.data ?? [];
          
          if (videos.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            itemCount: videos.length,
            padding: const EdgeInsets.only(top: 10, bottom: 20), 
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) => _videoCard(context, videos[index]),
          );
        },
      ),
    );
  }

  Widget _videoCard(BuildContext context, ArticleModel video) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact(); // Rung nhẹ tạo cảm giác phản hồi tốt
          
          // CHUYỂN SANG TRANG XEM VIDEO CHI TIẾT
          Navigator.push(
            context, 
            MaterialPageRoute(
              builder: (context) => VideoPlayerScreen(article: video),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Hình ảnh đại diện (Thumbnail) với nút Play
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    video.imageUrl, 
                    height: 200, 
                    width: double.infinity, 
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: const Icon(Icons.videocam_off_outlined, size: 50, color: Colors.grey),
                    ),
                  ),
                ),
                // Biểu tượng Play đè lên ảnh
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow_rounded, size: 45, color: Colors.white),
                ),
              ],
            ),
            
            // 2. Nội dung text bên dưới ảnh
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, height: 1.3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.account_circle_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        video.sourceName,
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const Spacer(),
                      const Icon(Icons.favorite_rounded, size: 16, color: Colors.redAccent),
                      const SizedBox(width: 4),
                      Text(
                        "${video.likes}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.video_library_outlined, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text("Hiện chưa có video mới", 
            style: TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildErrorUI(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 60),
            const SizedBox(height: 16),
            const Text("Không thể kết nối dữ liệu", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}