import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import 'main.dart';
import 'models.dart';
import 'shared_prefs_helper.dart';
import 'daily_progress_service.dart';

class ParentDashboard extends StatefulWidget {
  @override
  _ParentDashboardState createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  ParentUser? _currentUser;
  List<ChildUser> _myChildren = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadParentData();
  }

  Future<void> _loadParentData() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    
    final parents = await SharedPrefsHelper.getAllParents();
    try {
      _currentUser = parents.firstWhere((p) => p.id == appState.currentUserId);
      if (_currentUser != null) {
        _myChildren = await SharedPrefsHelper.getChildrenForParent(_currentUser!.email);
      }
    } catch (e) {
      print('Error loading parent data: $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // دالة الخروج المصححة
  void _handleLogout() {
    Provider.of<AppState>(context, listen: false).logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('متابعة أطفالي'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadParentData,
          ),
          // زر الخروج المصحح
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _myChildren.isEmpty
              ? _buildEmptyState()
              : _buildChildrenList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showLinkChildDialog,
        backgroundColor: Colors.blue.shade800,
        icon: const Icon(Icons.link, color: Colors.white),
        label: const Text('ربط حساب طفل', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset('assets/lottie/boy_normal.json', width: 180),
            const SizedBox(height: 20),
            const Text(
              'لم تقم بربط أي طفل بعد',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'اطلب من طفلك إنشاء حساب، ثم استخدم إيميله لربطه هنا.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _showLinkChildDialog,
              icon: const Icon(Icons.add_link),
              label: const Text('إضافة طفل الآن'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChildrenList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myChildren.length,
      itemBuilder: (context, index) {
        return _buildChildCard(_myChildren[index]);
      },
    );
  }

  Widget _buildChildCard(ChildUser child) {
    final todayProgress = child.getTodayProgress() ?? DailyProgress.empty();
    final level = child.currentLevel;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: child.gender == 'boy' ? Colors.blue.shade100 : Colors.pink.shade100,
                  child: Icon(
                    child.gender == 'boy' ? Icons.face : Icons.face_3,
                    color: child.gender == 'boy' ? Colors.blue : Colors.pink,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'المستوى $level | ${child.totalStars} نجمة ⭐',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
                if (!child.isApproved)
                  const Text('بانتظار التفعيل', style: TextStyle(color: Colors.orange, fontSize: 12))
                else
                  const Icon(Icons.check_circle, color: Colors.green),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMiniStat(Icons.water_drop, Colors.blue, '${todayProgress.waterConsumed.toInt()} مل'),
                _buildMiniStat(Icons.directions_run, Colors.orange, '${todayProgress.exerciseMinutes} د'),
                _buildMiniStat(Icons.local_fire_department, Colors.red, '${todayProgress.mealsCalories.toInt()} cal'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, Color color, String value) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showLinkChildDialog() {
    final emailController = TextEditingController();
    bool loading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('ربط حساب طفل'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('أدخل إيميل الطفل:', style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 10),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  border: OutlineInputBorder(),
                ),
              ),
              if (loading) const LinearProgressIndicator(),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: loading ? null : () async {
                setState(() => loading = true);
                final result = await SharedPrefsHelper.linkChildToParent(
                  parentEmail: _currentUser!.email,
                  childEmail: emailController.text.trim(),
                );
                setState(() => loading = false);

                if (result == 'success') {
                  Navigator.pop(context);
                  _loadParentData();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الربط بنجاح'), backgroundColor: Colors.green));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result), backgroundColor: Colors.red));
                }
              },
              child: const Text('ربط'),
            ),
          ],
        ),
      ),
    );
  }
}