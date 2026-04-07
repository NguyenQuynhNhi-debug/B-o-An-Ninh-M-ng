import requests
from bs4 import BeautifulSoup
import firebase_admin
from firebase_admin import credentials, firestore
from datetime import datetime
import time
import hashlib
from urllib.parse import urljoin
import yt_dlp
import urllib3
import dateparser

# Tắt cảnh báo SSL
urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

# 1. Khởi tạo Firebase
if not firebase_admin._apps:
    cred = credentials.Certificate("service_key.json")
    firebase_admin.initialize_app(cred)
db = firestore.client()

# --- CẤU HÌNH TỪ KHÓA CHUYÊN SÂU ---
KEYWORDS_CANH_BAO = ['lừa đảo', 'mã độc', 'virus', 'phishing', 'scam', 'ransomware', 'chiếm đoạt', 'giả mạo', 'ngân hàng', 'tài khoản']
KEYWORDS_TIN_TUC = ['ai', 'trí tuệ nhân tạo', 'số hóa', 'chuyển đổi số', 'vá lỗi', 'hacker', 'bảo mật', 'an ninh mạng']
KEYWORDS_PHAP_LUAT = ['luật an ninh mạng', 'nghị định', 'xử phạt', 'quy định', 'thông tư']
EXCLUDE_KEYWORDS = ['ma túy', 'cướp giật', 'hình sự', 'giao thông', 'đua xe']

# --- DANH SÁCH NGUỒN TIN (Đã cập nhật Selector chuẩn) ---
SOURCES = [
    {
        "name": "Cục ATTT - Khonggianmang.vn",
        "url": "https://khonggianmang.vn/tin-tuc",
        "item_selector": "div.post-item", # Cập nhật chuẩn theo cấu trúc web
        "title_selector": "h3.post-title a",
        "desc_selector": "div.post-desc",
        "img_selector": "img",
        "time_selector": "span.post-date",
        "category_default": "Cảnh báo"
    },
    {
        "name": "WhiteHat",
        "url": "https://whitehat.vn/forums/thao-luan-ve-ma-doc-malware.23/",
        "item_selector": "div.structItem--thread",
        "title_selector": "div.structItem-title a",
        "desc_selector": "div.structItem-minor",
        "img_selector": "span.avatar img",
        "time_selector": "time.u-dt",
        "category_default": "Cảnh báo"
    },
    {
        "name": "Tạp chí ATTT",
        "url": "https://antoanthongtin.vn/giai-phap-c108",
        "item_selector": "div.box-news",
        "title_selector": "h3 a",
        "desc_selector": "p.sapo",
        "img_selector": "img",
        "time_selector": "span.date",
        "category_default": "Tin tức"
    },
    {
        "name": "Tin tức Ngân hàng (VnExpress)",
        "url": "https://vnexpress.net/kinh-doanh/ngan-hang",
        "item_selector": "article.item-news",
        "title_selector": "h3.title-news a",
        "desc_selector": "p.description",
        "img_selector": "img",
        "time_selector": "span.time-now",
        "category_default": "Cảnh báo"
    }
]

def generate_id(text):
    return hashlib.md5(text.encode('utf-8')).hexdigest()

def parse_date(date_str):
    if not date_str: return datetime.now()
    # Tối ưu hóa parse_date cho tiếng Việt
    dt = dateparser.parse(date_str, settings={'RELATIVE_BASE': datetime.now(), 'TIMEZONE': 'Asia/Ho_Chi_Minh'})
    return dt if dt else datetime.now()

def start_crawl():
    print(f"🚀 [DEFENDER CRAWLER] Đang quét tin từ Cục ATTT & Ngân hàng: {datetime.now().strftime('%H:%M:%S')}")
    headers = {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
        'Referer': 'https://www.google.com/' # Thêm referer để tránh bị web chặn
    }
    
    for source in SOURCES:
        try:
            print(f"\n📡 Đang kết nối: {source['name']}")
            res = requests.get(source['url'], headers=headers, timeout=30, verify=False)
            res.raise_for_status()
            soup = BeautifulSoup(res.content, 'html.parser')
            items = soup.select(source['item_selector'])
            
            for item in items[:15]:
                try:
                    title_node = item.select_one(source['title_selector'])
                    if not title_node: continue
                    
                    link = urljoin(source['url'], title_node.get('href'))
                    doc_id = generate_id(link)
                    
                    # Kiểm tra tồn tại để tránh tốn tài nguyên Firebase
                    if db.collection('news').document(doc_id).get().exists: continue

                    title = title_node.text.strip()
                    desc_node = item.select_one(source['desc_selector'])
                    desc = desc_node.text.strip() if desc_node else ""
                    
                    content_lower = (title + desc).lower()
                    if any(ex in content_lower for ex in EXCLUDE_KEYWORDS): continue

                    # Phân loại thông minh
                    category = source['category_default']
                    if any(kw in content_lower for kw in KEYWORDS_PHAP_LUAT): category = "Pháp luật"
                    elif any(kw in content_lower for kw in KEYWORDS_CANH_BAO): category = "Cảnh báo"
                    elif any(kw in content_lower for kw in KEYWORDS_TIN_TUC): category = "Tin tức"
                    
                    # Gán nhãn "Cảnh báo" cho mọi tin từ Cục ATTT và Ngân hàng
                    if "ngân hàng" in content_lower or source['name'] == "Cục ATTT - Khonggianmang.vn":
                        category = "Cảnh báo"

                    time_node = item.select_one(source['time_selector'])
                    published_at = parse_date(time_node.text.strip() if time_node else None)

                    img_node = item.select_one(source['img_selector'])
                    img_url = ""
                    if img_node:
                        # Lấy link ảnh từ src hoặc data-src (phòng trường hợp lazy load)
                        img_url = urljoin(source['url'], img_node.get('src') or img_node.get('data-src') or "")

                    db.collection('news').document(doc_id).set({
                        'title': title,
                        'content': desc, 
                        'imageUrl': img_url if "http" in img_url else "https://via.placeholder.com/600x400?text=Cyber+Defender",
                        'videoUrl': link,
                        'category': category,
                        'type': "news",
                        'sourceName': source['name'],
                        'createdAt': published_at,
                        'likes': 0,
                        'isSaved': False
                    })
                    print(f"   ✅ [{category}] {title[:55]}...")
                except Exception as inner_e:
                    continue # Bỏ qua bài lỗi, tiếp tục bài khác
            time.sleep(1) # Nghỉ 1s giữa các nguồn để tránh bị ban IP
        except Exception as e:
            print(f"💥 Lỗi tại nguồn {source['name']}: {e}")

def crawl_youtube(is_short=False):
    type_label = "short_video" if is_short else "video"
    category_label = "Tin ngắn" if is_short else "Video"
    
    queries = [
        "cảnh báo lừa đảo ngân hàng shorts", 
        "Cục an toàn thông tin cảnh báo lừa đảo shorts"
    ] if is_short else [
        "thủ đoạn lừa đảo ngân hàng mới nhất 2024",
        "phân tích mã độc ransomware cục an toàn thông tin",
        "cảnh báo lừa đảo không gian mạng vtv24"
    ]
    
    print(f"\n📺 [YOUTUBE] Đang lấy {category_label} về bảo mật...")
    ydl_opts = {'quiet': True, 'extract_flat': True, 'skip_download': True}
    
    with yt_dlp.YoutubeDL(ydl_opts) as ydl:
        for query in queries:
            try:
                results = ydl.extract_info(f"ytsearch6:{query}", download=False)
                for entry in results['entries']:
                    v_url = f"https://www.youtube.com/watch?v={entry['id']}"
                    doc_id = generate_id(v_url)
                    
                    if not db.collection('news').document(doc_id).get().exists:
                        raw_date = entry.get('upload_date')
                        try:
                            dt_pub = datetime.strptime(raw_date, '%Y%m%d') if raw_date else datetime.now()
                        except:
                            dt_pub = datetime.now()

                        db.collection('news').document(doc_id).set({
                            'title': entry['title'],
                            'content': f"Video cảnh báo từ chuyên gia: {entry.get('uploader')}.",
                            'imageUrl': f"https://i.ytimg.com/vi/{entry['id']}/maxresdefault.jpg",
                            'videoUrl': v_url,
                            'category': category_label,
                            'type': type_label,
                            'sourceName': entry.get('uploader', 'An Ninh Mạng'),
                            'createdAt': dt_pub,
                            'likes': 0,
                            'isSaved': False
                        })
                        print(f"   🎬 {category_label}: {entry['title'][:55]}")
            except:
                continue

if __name__ == "__main__":
    start_crawl()
    crawl_youtube(is_short=False)
    crawl_youtube(is_short=True)
    print(f"\n🏁 [HOÀN TẤT] Cập nhật dữ liệu thành công!")