import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class SharedPrefsHelper {
  static const String _childrenKey = 'children_users_v2';
  static const String _parentsKey = 'parents_users_v2';
  static const String _currentUserKey = 'current_user_session';
  static const String _userTypeKey = 'user_type_session'; // 'child', 'parent', 'admin'

  // ==========================================
  // 1. Auth & Session Management (إدارة الجلسات)
  // ==========================================

  // تسجيل دخول طفل
  static Future<dynamic> loginChild(String email, String password) async {
    final children = await getAllChildren();
    try {
      final child = children.firstWhere(
        (c) => c.email == email && c.password == password,
      );
      
      if (!child.isApproved) {
        return 'not_approved'; // الحساب موجود لكن لم يوافق عليه الأدمن
      }
      
      // حفظ الجلسة
      await _saveSession(child.id, 'child');
      return child;
    } catch (e) {
      return null; // بيانات خاطئة
    }
  }

  // تسجيل دخول ولي أمر
  static Future<ParentUser?> loginParent(String email, String password) async {
    final parents = await getAllParents();
    try {
      final parent = parents.firstWhere(
        (p) => p.email == email && p.password == password,
      );
      await _saveSession(parent.id, 'parent');
      return parent;
    } catch (e) {
      return null;
    }
  }

  // تسجيل دخول أدمن (ثابت)
  static Future<bool> loginAdmin(String password) async {
    if (password == "1234") { // كلمة مرور الأدمن
      await _saveSession("admin", "admin");
      return true;
    }
    return false;
  }

  static Future<void> _saveSession(String id, String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, id);
    await prefs.setString(_userTypeKey, type);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    await prefs.remove(_userTypeKey);
  }

  static Future<String?> getUserType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userTypeKey);
  }

  // ==========================================
  // 2. Child Management (إدارة الأطفال)
  // ==========================================

  static Future<String?> registerChild(ChildUser newChild) async {
    final children = await getAllChildren();
    
    // التحقق من تكرار الإيميل
    if (children.any((c) => c.email == newChild.email)) {
      return 'الإيميل مستخدم بالفعل';
    }

    children.add(newChild);
    await _saveChildrenList(children);
    return null; // نجاح
  }

  static Future<List<ChildUser>> getAllChildren() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_childrenKey);
    if (jsonString == null) return [];

    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((e) => ChildUser.fromJson(e)).toList();
  }

  static Future<void> updateChild(ChildUser updatedChild) async {
    final children = await getAllChildren();
    final index = children.indexWhere((c) => c.id == updatedChild.id);
    
    if (index != -1) {
      children[index] = updatedChild;
      await _saveChildrenList(children);
    }
  }

  static Future<void> deleteChild(String childId) async {
    final children = await getAllChildren();
    children.removeWhere((c) => c.id == childId);
    await _saveChildrenList(children);
  }

  static Future<void> _saveChildrenList(List<ChildUser> list) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = json.encode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_childrenKey, jsonString);
  }

  // جلب الأطفال المرتبطين بولي أمر معين
  static Future<List<ChildUser>> getChildrenForParent(String parentEmail) async {
    final children = await getAllChildren();
    // إرجاع الأطفال الذين لديهم هذا الـ parentEmail
    return children.where((c) => c.parentEmail == parentEmail).toList();
  }

  // ==========================================
  // 3. Parent Management (إدارة أولياء الأمور)
  // ==========================================

  static Future<String?> registerParent(ParentUser newParent) async {
    final parents = await getAllParents();
    
    if (parents.any((p) => p.email == newParent.email)) {
      return 'الإيميل مستخدم بالفعل';
    }

    parents.add(newParent);
    await _saveParentsList(parents);
    await _saveSession(newParent.id, 'parent'); // دخول تلقائي
    return null;
  }

  static Future<List<ParentUser>> getAllParents() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_parentsKey);
    if (jsonString == null) return [];

    final List<dynamic> jsonList = json.decode(jsonString);
    return jsonList.map((e) => ParentUser.fromJson(e)).toList();
  }

  static Future<void> _saveParentsList(List<ParentUser> list) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = json.encode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_parentsKey, jsonString);
  }

  // ==========================================
  // 4. Admin Actions (أوامر الأدمن والربط)
  // ==========================================

  // الموافقة على طفل (بواسطة الأدمن)
  static Future<void> approveChild(String childId) async {
    final children = await getAllChildren();
    final index = children.indexWhere((c) => c.id == childId);
    if (index != -1) {
      final approvedChild = children[index].copyWith(isApproved: true);
      children[index] = approvedChild;
      await _saveChildrenList(children);
    }
  }

  // ربط طفل بولي أمر (بواسطة ولي الأمر)
  static Future<String> linkChildToParent({
    required String parentEmail,
    required String childEmail,
  }) async {
    final children = await getAllChildren();
    final index = children.indexWhere((c) => c.email == childEmail);

    if (index == -1) {
      return 'لم يتم العثور على حساب بهذا الإيميل';
    }

    final child = children[index];
    if (child.parentEmail != null && child.parentEmail!.isNotEmpty) {
      return 'هذا الحساب مرتبط بالفعل بولي أمر آخر';
    }

    // تحديث بيانات الطفل
    final linkedChild = child.copyWith(parentEmail: parentEmail);
    children[index] = linkedChild;
    await _saveChildrenList(children);

    // تحديث قائمة ولي الأمر (اختياري، لأننا نعتمد على parentEmail في الطفل، لكن للحفاظ على التزامن)
    final parents = await getAllParents();
    final parentIndex = parents.indexWhere((p) => p.email == parentEmail);
    if (parentIndex != -1) {
      final parent = parents[parentIndex];
      if (!parent.linkedChildEmails.contains(childEmail)) {
        final updatedList = List<String>.from(parent.linkedChildEmails)..add(childEmail);
        parents[parentIndex] = ParentUser(
          id: parent.id,
          name: parent.name,
          email: parent.email,
          password: parent.password,
          linkedChildEmails: updatedList,
        );
        await _saveParentsList(parents);
      }
    }

    return 'success';
  }

  // مسح كل البيانات (Factory Reset)
  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_childrenKey);
    await prefs.remove(_parentsKey);
    await prefs.remove(_currentUserKey);
    await prefs.remove(_userTypeKey);
  }
}