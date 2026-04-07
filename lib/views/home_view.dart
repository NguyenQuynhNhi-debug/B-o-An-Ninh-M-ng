import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../controllers/news_controller.dart';
import '../models/article_model.dart';
import 'news_detail_view.dart'; 
import 'video_detail_view.dart'; 
import 'notification_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final NewsController _newsController = NewsController();
  final List<String> categories = ['Tin tức', 'Cảnh báo', 'Pháp luật'];
  int _selectedCategoryIndex = 0;
  final Color primaryColor = const Color(0xFF0D47A1);
  final SearchController _searchController = SearchController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0, 
        centerTitle: false,
        // Loại bỏ khoảng trống thừa phía trên AppBar
        toolbarHeight: 60,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 10, bottom: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/Logo0.png', fit: BoxFit.cover),
          ),
        ),
        title: _buildSearchAnchor(),
        actions: [
          _buildNotificationIcon(),
          const SizedBox(width: 8),
        ],
        // ĐƯA TABS VÀO BOTTOM ĐỂ ĐẢM BẢO LIỀN MẠCH
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: _buildTabs(),
        ),
      ),
      // Bọc toàn bộ body để tránh lỗi tràn 48 pixel
      body: SafeArea(
        child: Column(
          children: [
            _buildShortsBar(),
            
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  setState(() {}); 
                },
                color: primaryColor,
                child: StreamBuilder<List<ArticleModel>>(
                  stream: _newsController.getNewsStream(categories[_selectedCategoryIndex]),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Lỗi: ${snapshot.error}"));
                    }
                    
                    final news = snapshot.data ?? [];
                    if (news.isEmpty) return _buildEmptyState();

                    return ListView.builder(
                      // Sửa lỗi: Đặt padding zero để danh sách sát lên trên
                      padding: EdgeInsets.zero, 
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      itemCount: news.length,
                      itemBuilder: (context, index) => _buildNewsItem(news[index]),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey[200]!, width: 1)),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          bool isSelected = _selectedCategoryIndex == index;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(categories[index]),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedCategoryIndex = index);
                }
              },
              selectedColor: primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              backgroundColor: Colors.grey[100],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              side: BorderSide.none,
            ),
          );
        },
      ),
    );
  }

  Widget _buildShortsBar() {
    return StreamBuilder<List<ArticleModel>>(
      stream: _newsController.getVideoNewsStream(), 
      builder: (context, snapshot) {
        final shorts = snapshot.data?.where((e) => e.type == 'short_video').toList() ?? [];
        if (shorts.isEmpty) return const SizedBox.shrink();

        return Container(
          height: 100,
          padding: const EdgeInsets.symmetric(vertical: 8),
          color: Colors.white,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: shorts.length,
            itemBuilder: (context, index) {
              final short = shorts[index];
              return _buildShortCircle(short);
            },
          ),
        );
      },
    );
  }

  Widget _buildShortCircle(ArticleModel short) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => VideoPlayerScreen(article: short))),
      child: Container(
        width: 70,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: primaryColor,
              child: CircleAvatar(
                radius: 26,
                backgroundImage: NetworkImage(short.imageUrl),
              ),
            ),
            const SizedBox(height: 4),
            Text(short.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAnchor() {
    return SearchAnchor(
      searchController: _searchController,
      builder: (context, controller) {
        return SearchBar(
          controller: controller,
          hintText: "Tìm kiếm tin tức...",
          elevation: WidgetStateProperty.all(0),
          backgroundColor: WidgetStateProperty.all(Colors.grey[100]),
          onTap: () => controller.openView(),
          constraints: const BoxConstraints(maxHeight: 40),
        );
      },
      suggestionsBuilder: (context, controller) async {
        final input = controller.text.trim().toLowerCase();
        if (input.isEmpty) return [];
        
        // TỐI ƯU: Sử dụng searchKeywords để tìm kiếm thông minh hơn
        final snapshot = await FirebaseFirestore.instance
            .collection('news')
            .where('searchKeywords', arrayContains: input)
            .limit(5)
            .get();

        return snapshot.docs.map((doc) {
          final article = ArticleModel.fromMap(doc.id, doc.data());
          return ListTile(
            title: Text(article.title),
            onTap: () => _navigateToDetail(article),
          );
        }).toList();
      },
    );
  }

  Widget _buildNewsItem(ArticleModel article) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      // Xóa các ràng buộc height cố định để tránh lỗi tràn 48 pixel
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            article.imageUrl, 
            width: 90, height: 70, fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(width: 90, height: 70, color: Colors.grey[200], child: const Icon(Icons.broken_image)),
          ),
        ),
        title: Text(article.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 2),
        subtitle: Text("${article.sourceName} • ${article.formattedTime}", style: const TextStyle(fontSize: 11)),
        onTap: () => _navigateToDetail(article),
      ),
    );
  }

  // Các hàm phụ trợ giữ nguyên logic chuyển trang
  void _navigateToDetail(ArticleModel article) {
    if (article.type == "video" || article.type == "short_video") {
      Navigator.push(context, MaterialPageRoute(builder: (c) => VideoPlayerScreen(article: article)));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (c) => NewsDetailView(article: article)));
    }
  }

  Widget _buildNotificationIcon() {
    return IconButton(
      icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF0D47A1)),
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const NotificationView())),
    );
  }

  Widget _buildEmptyState() {
    return const Center(child: Text("Đang cập nhật tin tức..."));
  }
}