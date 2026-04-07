import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firebase

class ReportView extends StatefulWidget {
  const ReportView({super.key});
  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  final _phoneController = TextEditingController();
  final _descController = TextEditingController();
  String _selectedType = 'Lừa đảo qua cuộc gọi';
  bool _isSending = false; // Biến trạng thái để hiện loading

  // Hàm xử lý gửi báo cáo lên Firebase
  Future<void> _submitReport() async {
    // Kiểm tra dữ liệu đầu vào
    if (_phoneController.text.trim().isEmpty || _descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đầy đủ thông tin báo cáo!")),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      // Đẩy dữ liệu lên collection 'user_reports'
      await FirebaseFirestore.instance.collection('user_reports').add({
        'type': _selectedType,
        'target': _phoneController.text.trim(),
        'description': _descController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(), // Lưu thời gian server
        'status': 'pending', // Mặc định là chờ duyệt
      });

      // Thông báo thành công
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Báo cáo đã được gửi thành công. Cảm ơn bạn!")),
        );
        // Xóa trắng form sau khi gửi
        _phoneController.clear();
        _descController.clear();
      }
    } catch (e) {
      // Xử lý lỗi (ví dụ: lỗi mạng hoặc Security Rules chặn)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi gửi báo cáo: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("BÁO CÁO LỪA ĐẢO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Chọn loại hình:", style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              isExpanded: true,
              value: _selectedType,
              items: <String>['Lừa đảo qua cuộc gọi', 'Tin nhắn SMS', 'Link giả mạo', 'App độc hại']
                  .map((String value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedType = val!),
            ),
            const SizedBox(height: 15),
            const Text("Số điện thoại/Tài khoản nghi vấn:", style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: _phoneController, 
              decoration: const InputDecoration(hintText: "Nhập số điện thoại hoặc link lạ..."),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 15),
            const Text("Nội dung chi tiết:", style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: _descController, 
              maxLines: 4, 
              decoration: const InputDecoration(
                hintText: "Mô tả thủ đoạn lừa đảo...",
                border: OutlineInputBorder()
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: _isSending ? null : _submitReport, // Vô hiệu hóa khi đang gửi
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              child: _isSending 
                ? const CircularProgressIndicator(color: Colors.white) 
                : const Text("GỬI BÁO CÁO AN TOÀN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}