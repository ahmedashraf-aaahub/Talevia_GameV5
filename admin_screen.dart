import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'main.dart';
import 'models.dart';
import 'shared_prefs_helper.dart';

class AdminScreen extends StatefulWidget {
  @override
  _AdminScreenState createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  List<ChildUser> _allChildren = [];
  List<ChildUser> _pendingChildren = [];
  List<ChildUser> _approvedChildren = [];
  
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final children = await SharedPrefsHelper.getAllChildren();
    
    if (mounted) {
      setState(() {
        _allChildren = children;
        _pendingChildren = children.where((c) => !c.isApproved).toList();
        _approvedChildren = children.where((c) => c.isApproved).toList();
        _isLoading = false;
      });
    }
  }

  // دالة الخروج المصححة
  void _handleLogout() {
    // 1. مسح الجلسة
    Provider.of<AppState>(context, listen: false).logout();
    
    // 2. الانتقال لشاشة الدخول وإلغاء كل الشاشات السابقة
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
        title: const Text('لوحة تحكم المشرف'),
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          // زر الخروج المصحح
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: [
            Tab(
              icon: Badge(
                label: Text('${_pendingChildren.length}'),
                isLabelVisible: _pendingChildren.isNotEmpty,
                child: const Icon(Icons.notifications_active),
              ),
              text: 'الطلبات الجديدة',
            ),
            Tab(
              icon: const Icon(Icons.people),
              text: 'قاعدة البيانات (${_approvedChildren.length})',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPendingTab(),
                _buildApprovedTab(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red,
        onPressed: _showFactoryResetDialog,
        child: const Icon(Icons.delete_forever, color: Colors.white),
        tooltip: 'تصفير النظام',
      ),
    );
  }

  Widget _buildPendingTab() {
    if (_pendingChildren.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 80, color: Colors.green.shade200),
            const SizedBox(height: 10),
            Text(
              'لا توجد طلبات معلقة',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingChildren.length,
      itemBuilder: (context, index) {
        final child = _pendingChildren[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.shade100,
                    child: Icon(Icons.person_add, color: Colors.orange.shade800),
                  ),
                  title: Text(child.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Email: ${child.email}\nالعمر: ${child.age} | النوع: ${child.gender}'),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.close, color: Colors.red),
                      label: const Text('رفض/حذف', style: TextStyle(color: Colors.red)),
                      onPressed: () => _deleteChild(child),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check, color: Colors.white),
                      label: const Text('قبول وتفعيل'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      onPressed: () => _approveChild(child),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildApprovedTab() {
    final filteredList = _approvedChildren.where((child) {
      final query = _searchController.text.toLowerCase();
      return child.name.toLowerCase().contains(query) ||
             child.email.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'بحث بالاسم أو الإيميل...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            onChanged: (val) => setState(() {}),
          ),
        ),
        Expanded(
          child: filteredList.isEmpty
              ? Center(child: Text('لا توجد نتائج', style: TextStyle(color: Colors.grey.shade600)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    final child = filteredList[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: child.gender == 'boy' ? Colors.blue.shade100 : Colors.pink.shade100,
                          child: Icon(
                            child.gender == 'boy' ? Icons.face : Icons.face_3,
                            color: child.gender == 'boy' ? Colors.blue : Colors.pink,
                          ),
                        ),
                        title: Text(child.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          'Stars: ${child.totalStars} | Level: ${child.currentLevel}\nEmail: ${child.email}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteChild(child),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _approveChild(ChildUser child) async {
    await SharedPrefsHelper.approveChild(child.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تفعيل حساب ${child.name} بنجاح ✅')),
    );
    _loadData();
  }

  Future<void> _deleteChild(ChildUser child) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف حساب ${child.name}؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SharedPrefsHelper.deleteChild(child.id);
      _loadData();
    }
  }

  void _showFactoryResetDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصفير النظام بالكامل!'),
        content: const Text(
          'تحذير: سيتم حذف جميع البيانات والعودة للصفر.\nهل أنت متأكد؟',
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await SharedPrefsHelper.clearAllData();
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                context, 
                MaterialPageRoute(builder: (_) => SplashScreen()), 
                (route) => false
              );
            },
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
  }
}