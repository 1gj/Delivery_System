import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// أضف هذا السطر لاستدعاء ملف الربط التلقائي
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة الفايربيز باستخدام إعدادات الملف المولد تلقائياً
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const DesktopOrderApp()); // تشغيل مشروع اللابتوب
}

// =========================================================================
// 1. مـوديل الـبيانات (Data Model)
// =========================================================================
class OrderModel {
  String id;
  String customerName;
  String phone;
  String address;
  String details;
  double totalPrice;
  String status; // pending, printed
  DateTime createdAt;

  OrderModel({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.details,
    required this.totalPrice,
    this.status = 'pending',
    required this.createdAt,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map, String docId) {
    return OrderModel(
      id: docId,
      customerName: map['customerName'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      details: map['details'] ?? '',
      totalPrice: (map['totalPrice'] as num).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }
}

// =========================================================================
// 2. خـدمة الـطباعة (Printing Service)
// =========================================================================
class PrintService {
  Future<void> printInvoice({
    required OrderModel order,
    required double widthMm,
    required double heightMm,
  }) async {
    final pdf = pw.Document();

    // تحميل الخط العربي لضمان ظهور الكلمات بشكل صحيح بدون مربعات
    final fontData = await rootBundle.load("assets/fonts/Tajawal-Regular.ttf");
    final ttf = pw.Font.ttf(fontData);

    pdf.addPage(
      pw.Page(
        // تحويل المليمتر إلى النقاط البرمجية (1 ملم = 2.834 نقطة)
        pageFormat: PdfPageFormat(
          widthMm * PdfPageFormat.mm,
          heightMm * PdfPageFormat.mm,
        ),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Container(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Center(
                    child: pw.Text(
                      'وصل طلبية',
                      style: pw.TextStyle(
                        font: ttf,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'التاريخ: ${order.createdAt.toString().substring(0, 16)}',
                    style: pw.TextStyle(font: ttf, fontSize: 10),
                  ),
                  pw.Divider(thickness: 1),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'الزبون: ${order.customerName}',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'الهاتف: ${order.phone}',
                    style: pw.TextStyle(font: ttf, fontSize: 12),
                  ),
                  pw.Text(
                    'العنوان: ${order.address}',
                    style: pw.TextStyle(font: ttf, fontSize: 12),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Divider(thickness: 1),
                  pw.Text(
                    'تفاصيل الطلب:',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    order.details,
                    style: pw.TextStyle(font: ttf, fontSize: 11),
                  ),
                  pw.Spacer(),
                  pw.Divider(thickness: 1),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'الحساب الإجمالي:',
                        style: pw.TextStyle(
                          font: ttf,
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        '${order.totalPrice} د.ع',
                        style: pw.TextStyle(
                          font: ttf,
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    // أمر إرسال الملف مباشرة إلى الطابعة الافتراضية للويندوز/الماك
    await Printing.directPrintPdf(
      printer: const Printer(url: 'default'),
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
}

// =========================================================================
// 3. التطبيق الرئيسي والواجهات (Main UI Layout)
// =========================================================================
class DesktopOrderApp extends StatelessWidget {
  const DesktopOrderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'لوحة تحكم الإدارة المركزية',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        fontFamily: 'Tajawal',
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const MainDesktopShell(),
    );
  }
}

class MainDesktopShell extends StatefulWidget {
  const MainDesktopShell({super.key});

  @override
  State<MainDesktopShell> createState() => _MainDesktopShellState();
}

class _MainDesktopShellState extends State<MainDesktopShell> {
  int _selectedIndex = 0; // التحكم بالصفحة النشطة من الشريط الجانبي

  // مقاسات الطابعة الافتراضية القابلة للتعديل ديناميكياً
  double currentWidth = 100.0;
  double currentHeight = 150.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // شريط التنقل الجانبي (Sidebar) متناسق للابتوب
          NavigationRail(
            selectedIndex: _selectedIndex,
            elevation: 5,
            labelType: NavigationRailLabelType.all,
            backgroundColor: Colors.blueGrey.shade900,
            unselectedIconTheme: const IconThemeData(color: Colors.white60),
            unselectedLabelTextStyle: const TextStyle(color: Colors.white60),
            selectedIconTheme: const IconThemeData(color: Colors.tealAccent),
            selectedLabelTextStyle: const TextStyle(
              color: Colors.tealAccent,
              fontWeight: FontWeight.bold,
            ),
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('لوحة التحكم'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.receipt_long),
                label: Text('الطلبات المتبقية'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.settings),
                label: Text('إعدادات الطابعة'),
              ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          // عرض المحتوى بناءً على الخيار المحدد
          Expanded(child: _buildPageContent()),
        ],
      ),
    );
  }

  Widget _buildPageContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardView();
      case 1:
        return _buildOrdersListView();
      case 2:
        return _buildPrinterSettingsView();
      default:
        return _buildDashboardView();
    }
  }

  // -----------------------------------------------------------------------
  // أ. واجهة لوحة التحكم الرئيسية (Dashboard View)
  // -----------------------------------------------------------------------
  Widget _buildDashboardView() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('نظرة عامة على النظام'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('orders').snapshots(),
        builder: (context, snapshot) {
          int totalOrders = snapshot.hasData ? snapshot.data!.docs.length : 0;
          int pendingOrders = 0;
          int printedOrders = 0;

          if (snapshot.hasData) {
            for (var doc in snapshot.data!.docs) {
              String status = doc['status'] ?? 'pending';
              if (status == 'printed') {
                printedOrders++;
              } else {
                pendingOrders++;
              }
            }
          }

          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start, // <--- تم التصحيح هنا
              children: [
                const Text(
                  'إحصائيات اليوم اللحظية',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _buildStatCard(
                      'إجمالي الطلبات',
                      totalOrders.toString(),
                      Colors.blue,
                    ),
                    const SizedBox(width: 16),
                    _buildStatCard(
                      'قيد الانتظار (لم تطبع)',
                      pendingOrders.toString(),
                      Colors.orange,
                    ),
                    const SizedBox(width: 16),
                    _buildStatCard(
                      'تم طباعتها وشحنها',
                      printedOrders.toString(),
                      Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                const Text(
                  'مؤشر الربط المستمر:',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Row(
                  children: const [
                    Row(
                      children: const [
                        Icon(
                          Icons.cloud_done,
                          color: Colors.green,
                        ), // <--- تم تصحيح اسم الأيقونة هنا
                        SizedBox(width: 8),
                        Text(
                          'قاعدة بيانات Firebase متصلة ومستعدة للاستقبال اللحظي...',
                          style: TextStyle(color: Colors.green),
                        ),
                      ],
                    ),
                    SizedBox(width: 8),
                    Text(
                      'قاعدة بيانات Firebase متصلة ومستعدة للاستقبال اللحظي...',
                      style: TextStyle(color: Colors.green),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: color, width: 6)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, // <--- تم التصحيح هنا
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------------------
  // ب. واجهة إدارة واستقبال الطلبات (Orders List View)
  // -----------------------------------------------------------------------
  Widget _buildOrdersListView() {
    return Scaffold(
      appBar: AppBar(title: const Text('قائمة الطلبات الواردة من الهواتف')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد طلبات مستلمة حتى الآن.',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              OrderModel order = OrderModel.fromMap(
                doc.data() as Map<String, dynamic>,
                doc.id,
              );
              bool isPrinted = order.status == 'printed';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  title: Row(
                    children: [
                      Text(
                        order.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Chip(
                        label: Text(isPrinted ? 'تمت الطباعة' : 'جديد منتظر'),
                        backgroundColor: isPrinted
                            ? Colors.green.shade100
                            : Colors.orange.shade100,
                        labelStyle: TextStyle(
                          color: isPrinted
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      'العنوان: ${order.address}  |  الهاتف: ${order.phone}\nالتفاصيل: ${order.details}\nالسعر: ${order.totalPrice} د.ع',
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                  trailing: ElevatedButton.icon(
                    icon: const Icon(Icons.print, color: Colors.white),
                    label: Text(
                      isPrinted ? 'إعادة طباعة الوصل' : 'طباعة الوصل الحالي',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPrinted
                          ? Colors.blueGrey.shade400
                          : Colors.teal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () async {
                      // استخدام المقاسات المحددة حالياً في صفحة الإعدادات
                      await PrintService().printInvoice(
                        order: order,
                        widthMm: currentWidth,
                        heightMm: currentHeight,
                      );
                      // تحديث الحالة في الفايربيز
                      await FirebaseFirestore.instance
                          .collection('orders')
                          .doc(order.id)
                          .update({'status': 'printed'});
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // -----------------------------------------------------------------------
  // ج. واجهة إعدادات الطابعة والمقاسات (Printer Settings View)
  // -----------------------------------------------------------------------
  Widget _buildPrinterSettingsView() {
    final widthController = TextEditingController(
      text: currentWidth.toString(),
    );
    final heightController = TextEditingController(
      text: currentHeight.toString(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات الطابعة الحرارية')),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: MaxWidthContainer(
          maxWidth: 500,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, // <--- تم التصحيح هنا
            children: [
              const Text(
                'تخصيص أبعاد ورق الطباعة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'يمكنك تعديل العرض والارتفاع بالمليمتر ليناسب البكرة الحرارية المستخدمة حالياً.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: widthController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'عرض الورقة الافتراضي (ملم)',
                  border: OutlineInputBorder(),
                  suffixText: 'ملم',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: heightController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'ارتفاع الورقة الافتراضي (ملم)',
                  border: OutlineInputBorder(),
                  suffixText: 'ملم',
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blueGrey.shade800,
                  ),
                  onPressed: () {
                    setState(() {
                      currentWidth =
                          double.tryParse(widthController.text) ?? 100.0;
                      currentHeight =
                          double.tryParse(heightController.text) ?? 150.0;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تم حفظ المقاسات الجديدة: $currentWidth × $currentHeight ملم بنجاح! 🛠️',
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'حفظ الإعدادات الحالية',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// كلاس مساعد للحفاظ على تناسق العرض في شاشات اللابتوب الواسعة
class MaxWidthContainer extends StatelessWidget {
  final double maxWidth;
  final Widget child;
  const MaxWidthContainer({
    super.key,
    required this.maxWidth,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
