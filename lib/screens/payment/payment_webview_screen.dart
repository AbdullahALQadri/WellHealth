import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:convert';

class PaymentWebViewScreen extends StatefulWidget {
  final String paymentUrl;
  final double totalAmount;

  const PaymentWebViewScreen({
    Key? key,
    required this.paymentUrl,
    required this.totalAmount,
  }) : super(key: key);

  @override
  _PaymentWebViewScreenState createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    
    // إعداد الـ WebView
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
            // ✅ فحص الصفحة عند الانتهاء لقراءة النتيجة
            _checkPaymentStatus(url);
          },
          onWebResourceError: (WebResourceError error) {
             // تجاهل الأخطاء البسيطة
          },
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  // ✅✅ الدالة الذكية لقراءة النتيجة من الصفحة ✅✅
  Future<void> _checkPaymentStatus(String url) async {
    // نتأكد هل وصلنا لرابط العودة؟
    if (url.contains('payment/return')) {
      try {
        // 1. استخراج النص الموجود في الصفحة (الذي هو JSON)
        final String pageContent = await _controller.runJavaScriptReturningResult(
          "document.body.innerText"
        ) as String;

        // تنظيف النص من علامات التنصيص الزائدة التي يضيفها الـ WebView
        String cleanJson = pageContent.replaceAll(RegExp(r'^"|"$'), '').replaceAll(r'\"', '"');

        // 2. تحويل النص إلى بيانات
        final Map<String, dynamic> responseData = json.decode(cleanJson);
        final data = responseData['data'];

        // 3. التحقق من حالة الدفع (ClickPay Response)
        // A = Authorized (ناجح)
        // H = Hold
        // E = Error (فشل)
        // D = Declined (مرفوض)
        
        String status = data['respStatus'] ?? 'E';
        String message = data['respMessage'] ?? 'حدث خطأ غير معروف';

        // 4. اتخاذ القرار
        if (status == 'A') {
          // نجاح! 🎉
          Navigator.of(context).pop(true); // نرجع true للشاشة السابقة
        } else {
          // فشل ❌
          _showErrorAndExit(message);
        }

      } catch (e) {
        print("Error parsing payment result: $e");
        // في حال لم نستطع قراءة JSON، نعتبرها فشل
        // _showErrorAndExit("تعذر التحقق من الدفع");
      }
    }
  }

  void _showErrorAndExit(String message) {
    // عرض رسالة خطأ ثم الخروج
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('فشل الدفع: $message'), backgroundColor: Colors.red),
    );
    Navigator.of(context).pop(false); // نرجع false
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('الدفع الآمن', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.black),
          onPressed: () {
            // عند الإغلاق اليدوي نعتبرها فشل
            Navigator.of(context).pop(false);
          },
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(color: Color(0xFF67BD5A)),
            ),
        ],
      ),
    );
  }
}