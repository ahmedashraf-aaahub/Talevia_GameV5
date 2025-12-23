import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

// استيراد الملفات
import 'models.dart';
import 'shared_prefs_helper.dart';
import 'audio_player_service.dart';

// استيراد الشاشات (سيتم تحديثها في الخطوات القادمة)
import 'enhanced_dashboard.dart';
import 'parent_dashboard.dart';
import 'admin_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // تهيئة الصوت
  final audioService = AudioPlayerService();
  await audioService.init();

  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: TaleviaGameApp(),
    ),
  );
}

class TaleviaGameApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talevia Game',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        fontFamily: 'Segoe UI', // أو Cairo إذا أضفته للأصول
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.green, width: 2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
        ),
      ),
      home: SplashScreen(),
    );
  }
}

// ==========================================
// 1. App State (إدارة الحالة العامة)
// ==========================================
class AppState extends ChangeNotifier {
  String _userType = ''; // 'child', 'parent', 'admin'
  String _currentUserId = '';
  
  bool _isLoading = true;

  String get userType => _userType;
  String get currentUserId => _currentUserId;
  bool get isLoading => _isLoading;

  // فحص الجلسة عند فتح التطبيق
  Future<void> checkSession() async {
    _isLoading = true;
    notifyListeners();

    // محاكاة تأخير بسيط للسبلاش
    await Future.delayed(const Duration(seconds: 2));

    final type = await SharedPrefsHelper.getUserType();
    
    // ملاحظة: في تطبيق حقيقي، يجب جلب الـ ID أيضاً والتحقق منه
    // هنا سنعتمد على النوع للتوجيه المبدئي، والشاشات ستحمل البيانات بنفسها
    if (type != null && type.isNotEmpty) {
      _userType = type;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> login(String type, String id) async {
    _userType = type;
    _currentUserId = id;
    notifyListeners();
  }

  Future<void> logout() async {
    await SharedPrefsHelper.logout();
    _userType = '';
    _currentUserId = '';
    notifyListeners();
  }
}

// ==========================================
// 2. Splash Screen (شاشة البداية)
// ==========================================
class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  void _navigate() async {
    final appState = Provider.of<AppState>(context, listen: false);
    await appState.checkSession();

    if (!mounted) return;

    if (appState.userType.isNotEmpty) {
      // توجيه المستخدم المسجل
      Widget nextScreen;
      switch (appState.userType) {
        case 'admin': nextScreen = AdminScreen(); break;
        case 'parent': nextScreen = ParentDashboard(); break;
        case 'child': nextScreen = EnhancedDashboard(); break;
        default: nextScreen = LoginScreen();
      }
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => nextScreen));
    } else {
      // توجيه لتسجيل الدخول
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset('assets/lottie/boy_celebrating.json', width: 250),
            const SizedBox(height: 20),
            const Text(
              'Talevia Game',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. Login Screen (تسجيل الدخول)
// ==========================================
class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade50, Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // اللوجو
              Lottie.asset('assets/lottie/boy_happy.json', height: 180),
              const SizedBox(height: 20),
              const Text(
                'مرحباً بعودتك!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // التبويبات
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.black54,
                  tabs: const [
                    Tab(text: 'طفل'),
                    Tab(text: 'ولي أمر'),
                    Tab(text: 'أدمن'),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // الحقول
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              
              // حقل الباسورد (يختلف للأدمن)
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  return TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: _tabController.index == 2 ? 'كود الأدمن' : 'كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outlined),
                    ),
                    obscureText: true,
                  );
                },
              ),
              const SizedBox(height: 24),

              // زر الدخول
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                      : const Text('دخول', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 20),

              // زر التسجيل الجديد (غير متاح للأدمن)
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  if (_tabController.index == 2) return const SizedBox.shrink();
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('ليس لديك حساب؟'),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => RegisterScreen()),
                          );
                        },
                        child: const Text('إنشاء حساب جديد'),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleLogin() async {
    setState(() => _isLoading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final appState = Provider.of<AppState>(context, listen: false);

    try {
      if (_tabController.index == 0) {
        // --- Child Login ---
        final result = await SharedPrefsHelper.loginChild(email, password);
        if (result == 'not_approved') {
          _showMessage('الحساب بانتظار موافقة المسؤول.', isError: true);
        } else if (result is ChildUser) {
          await appState.login('child', result.id);
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => EnhancedDashboard()));
        } else {
          _showMessage('البيانات غير صحيحة', isError: true);
        }
      } else if (_tabController.index == 1) {
        // --- Parent Login ---
        final parent = await SharedPrefsHelper.loginParent(email, password);
        if (parent != null) {
          await appState.login('parent', parent.id);
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ParentDashboard()));
        } else {
          _showMessage('البيانات غير صحيحة', isError: true);
        }
      } else {
        // --- Admin Login ---
        final isAdmin = await SharedPrefsHelper.loginAdmin(password); // Password only for admin
        if (isAdmin) {
          await appState.login('admin', 'admin');
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AdminScreen()));
        } else {
          _showMessage('كود الأدمن غير صحيح', isError: true);
        }
      }
    } catch (e) {
      _showMessage('حدث خطأ غير متوقع: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }
}

// ==========================================
// 4. Register Screen (إنشاء حساب)
// ==========================================
class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _isParent = false; // Toggle between Child/Parent registration
  
  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // Child Specific
  int _age = 10;
  String _gender = 'boy';

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // اختيار نوع الحساب
            Row(
              children: [
                Expanded(
                  child: _buildTypeCard(
                    title: 'أنا طفل',
                    icon: Icons.child_care,
                    isSelected: !_isParent,
                    onTap: () => setState(() => _isParent = false),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTypeCard(
                    title: 'أنا ولي أمر',
                    icon: Icons.family_restroom,
                    isSelected: _isParent,
                    onTap: () => setState(() => _isParent = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // الحقول المشتركة
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'الاسم', prefixIcon: Icon(Icons.person)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email)),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock)),
              obscureText: true,
            ),
            const SizedBox(height: 16),

            // حقول خاصة بالطفل
            if (!_isParent) ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _gender,
                      items: const [
                        DropdownMenuItem(value: 'boy', child: Text('ولد')),
                        DropdownMenuItem(value: 'girl', child: Text('بنت')),
                      ],
                      onChanged: (v) => setState(() => _gender = v!),
                      decoration: const InputDecoration(labelText: 'النوع'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _age,
                      items: List.generate(10, (i) => i + 3).map((e) => 
                        DropdownMenuItem(value: e, child: Text('$e سنوات'))
                      ).toList(),
                      onChanged: (v) => setState(() => _age = v!),
                      decoration: const InputDecoration(labelText: 'العمر'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'ملاحظة: سيحتاج حسابك لموافقة المشرف قبل الدخول.',
                style: TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ],

            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleRegister,
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('تسجيل', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: isSelected ? Colors.green : Colors.grey),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.green : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى ملء جميع البيانات')));
      return;
    }

    setState(() => _isLoading = true);

    String? error;
    if (_isParent) {
      // --- Parent Register ---
      final newParent = ParentUser(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        email: email,
        password: password,
        linkedChildEmails: [],
      );
      error = await SharedPrefsHelper.registerParent(newParent);
      if (error == null) {
        // Success -> Login directly
        Provider.of<AppState>(context, listen: false).login('parent', newParent.id);
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ParentDashboard()));
      }
    } else {
      // --- Child Register ---
      // حساب الطاقة التقريبي
      final dailyGoal = _age <= 5 ? 1400.0 : (_age <= 10 ? 1800.0 : 2200.0);
      
      final newChild = ChildUser(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        email: email,
        password: password,
        isApproved: false, // Pending
        age: _age,
        gender: _gender,
        language: 'ar',
        dailyEnergyGoal: dailyGoal,
        totalStars: 0,
        dailyProgress: [],
        mealsPlan: DefaultDataGenerator.generate90DaysPlan(),
        createdDate: DateTime.now(),
      );
      
      error = await SharedPrefsHelper.registerChild(newChild);
      if (error == null) {
        // Success -> Show dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('تم التسجيل بنجاح'),
            content: const Text(
              'حسابك الآن قيد المراجعة.\nيرجى انتظار موافقة المسؤول لتتمكن من الدخول.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx); // Close dialog
                  Navigator.pop(context); // Back to Login
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    }

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }
}