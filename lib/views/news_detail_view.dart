import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/news_controller.dart';
import '../models/article_model.dart';

class NewsDetailView extends StatefulWidget {
  final ArticleModel article;

  const NewsDetailView({
    super.key, 
    required this.article, 
  });

  @override
  State<NewsDetailView> createState() => _NewsDetailViewState();
}

class _NewsDetailViewState extends State<NewsDetailView> {
  late final WebViewController _controller;
  final NewsController _newsController = NewsController();
  
  bool _isLoading = true;
  double _loadingProgress = 0;
  late bool _isSaved;
  bool _isLiked = false;
  late int _localLikes;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.article.isSaved;
    _localLikes = widget.article.likes;
    
    // Giả định trạng thái like (có thể lấy từ Firebase để chuẩn hơn)
    _isLiked = false; 

    // Tự động lưu vào lịch sử khi vừa mở bài báo
    _newsController.addToHistory(widget.article);

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _loadingProgress = progress / 100;
              });
            }
          },
          onPageStarted: (String url) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint("Lỗi tải trang: ${error.description}");
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.article.videoUrl));
  }

  // Mở link bằng trình duyệt ngoài
  Future<void> _launchInBrowser() async {
    final url = Uri.parse(widget.article.videoUrl);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Không thể mở trình duyệt ngoài")),
        );
      }
    }
  }

  // Xử lý Lưu/Bỏ lưu
  void _handleSave() async {
    HapticFeedback.selectionClick();
    setState(() => _isSaved = !_isSaved);
    await _newsController.toggleSaveArticle(widget.article);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isSaved ? "✅ Đã lưu tin tức" : "❌ Đã bỏ lưu"),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  // Xử lý Like/Tim hai chiều
  void _handleLike() {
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
    // Gọi hàm xử lý trên Firebase từ NewsController
    _newsController.toggleLikeArticle(widget.article.id, widget.article.likes, !_isLiked);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0D47A1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else {
          if (context.mounted) Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          elevation: 0,
          titleSpacing: 0,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.article.title, 
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              Text(
                widget.article.videoUrl,
                style: const TextStyle(fontSize: 10, color: Colors.white70),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.open_in_browser_rounded, size: 22),
              onPressed: _launchInBrowser,
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 22),
              onPressed: () => _controller.reload(),
            ),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            
            if (_isLoading)
              LinearProgressIndicator(
                value: _loadingProgress,
                backgroundColor: Colors.transparent,
                color: Colors.orange,
                minHeight: 3,
              ),

            if (_isLoading && _loadingProgress < 0.1)
              const Center(child: CircularProgressIndicator(color: primaryColor)),
          ],
        ),
        
        // THANH CÔNG CỤ TƯƠNG TÁC
        bottomNavigationBar: BottomAppBar(
          padding: EdgeInsets.zero,
          height: 65,
          elevation: 15,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly, 
              children: [
                _buildBottomAction(
                  icon: _isLiked ? Icons.favorite : Icons.favorite_border_rounded,
                  label: "$_localLikes",
                  color: _isLiked ? Colors.red : null,
                  onTap: _handleLike,
                ),
                _buildBottomAction(
                  icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  label: "Lưu tin",
                  color: _isSaved ? Colors.orange : null,
                  onTap: _handleSave,
                ),
                _buildBottomAction(
                  icon: Icons.share_rounded,
                  label: "Chia sẻ",
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    Share.share("Tin bảo mật: ${widget.article.title}\nLink: ${widget.article.videoUrl}");
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction({required IconData icon, required String label, Color? color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color ?? Colors.grey[700], size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color ?? Colors.grey[700])),
          ],
        ),
      ),
    );
  }
}