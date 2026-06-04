import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// أضف هذا السطر لاستدعاء ملف الربط التلقائي
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة الفايربيز باستخدام إعدادات الملف المولد تلقائياً
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MobileOrderApp()); // في مشروع اللابتوب
  // أو runApp(const MobileOrderApp()); // في مشروع الهاتف
}

// ==========================================
// 1. Model Class
// ==========================================
class OrderModel {
  String? id;
  String customerName;
  String phone;
  String address;
  String details;
  double totalPrice;
  String status;
  DateTime createdAt;

  OrderModel({
    this.id,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.details,
    required this.totalPrice,
    this.status = 'pending',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'customerName': customerName,
      'phone': phone,
      'address': address,
      'details': details,
      'totalPrice': totalPrice,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// ==========================================
// 2. Service Class
// ==========================================
class FirebaseService {
  final CollectionReference _ordersCollection = FirebaseFirestore.instance
      .collection('orders');

  Future<void> addNewOrder(OrderModel order) async {
    await _ordersCollection.add(order.toMap());
  }
}

// ==========================================
// 3. Main App & UI Classes
// ==========================================
class MobileOrderApp extends StatelessWidget {
  const MobileOrderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تطبيق الإدخال',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AddOrderScreen(),
    );
  }
}

class AddOrderScreen extends StatefulWidget {
  const AddOrderScreen({super.key});

  @override
  State<AddOrderScreen> createState() => _AddOrderScreenState();
}

class _AddOrderScreenState extends State<AddOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _detailsController = TextEditingController();
  final _priceController = TextEditingController();

  bool _isLoading = false;

  void _submitOrder() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      OrderModel newOrder = OrderModel(
        customerName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        details: _detailsController.text.trim(),
        totalPrice: double.tryParse(_priceController.text.trim()) ?? 0.0,
        createdAt: DateTime.now(),
      );

      await FirebaseService().addNewOrder(newOrder);

      if (mounted) {
        setState(() => _isLoading = false);
        _nameController.clear();
        _phoneController.clear();
        _addressController.clear();
        _detailsController.clear();
        _priceController.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إرسال الطلبية بنجاح للرئيسي!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'إضافة طلبية جديدة',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    _buildTextField(
                      _nameController,
                      'اسم الزبون',
                      Icons.person,
                    ),
                    _buildTextField(
                      _phoneController,
                      'رقم الهاتف',
                      Icons.phone,
                      isNumber: true,
                    ),
                    _buildTextField(
                      _addressController,
                      'العنوان الكامل',
                      Icons.location_on,
                    ),
                    _buildTextField(
                      _detailsController,
                      'المنتجات / التفاصيل',
                      Icons.shopping_basket,
                      maxLines: 3,
                    ),
                    _buildTextField(
                      _priceController,
                      'السعر الإجمالي (د.ع)',
                      Icons.attach_money,
                      isNumber: true,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: Colors.teal,
                      ),
                      onPressed: _submitOrder,
                      child: const Text(
                        'إرسال',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (val) =>
            val == null || val.isEmpty ? 'هذا الحقل مطلوب' : null,
      ),
    );
  }
}
