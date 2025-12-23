import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import 'main.dart';
import 'models.dart';
import 'shared_prefs_helper.dart';
import 'daily_progress_service.dart';
import 'meals_plan_service.dart';

class EnhancedDashboard extends StatefulWidget {
  @override
  _EnhancedDashboardState createState() => _EnhancedDashboardState();
}

class _EnhancedDashboardState extends State<EnhancedDashboard> with TickerProviderStateMixin {
  late AnimationController _lottieController;
  ChildUser? _child;
  bool _isLoading = true;

  // القيم المحلية للتحديث الفوري (Optimistic UI)
  double _waterMl = 0;
  int _exerciseMin = 0;
  double _calories = 0;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
    _loadChildData();
  }

  Future<void> _loadChildData() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    
    // جلب بيانات الطفل الحالي من القائمة الكاملة باستخدام الـ ID
    final children = await SharedPrefsHelper.getAllChildren();
    try {
      final child = children.firstWhere((c) => c.id == appState.currentUserId);
      _child = child;
      
      // تحديث القيم المحلية
      final today = child.getTodayProgress();
      if (today != null) {
        _waterMl = today.waterConsumed;
        _exerciseMin = today.exerciseMinutes;
        _calories = today.mealsCalories;
      }
    } catch (e) {
      print("Error loading child: $e");
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_child == null) {
      return const Scaffold(body: Center(child: Text("حدث خطأ في تحميل البيانات")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: RefreshIndicator(
        onRefresh: _loadChildData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildCreativeHeader(),
              Transform.translate(
                offset: const Offset(0, -40),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _buildLevelCard(),
                      const SizedBox(height: 20),
                      _buildTasksSection(),
                      const SizedBox(height: 20),
                      _buildMealsSection(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 1. Creative Header (الشخصية والخلفية)
  // ==========================================
  Widget _buildCreativeHeader() {
    // تحديد الأنيميشن بناءً على النجوم
    final todayStars = _child!.getTodayProgress()?.starsEarned ?? 0;
    String anim = 'normal';
    if (todayStars >= 5) anim = 'happy';
    if (todayStars >= 8) anim = 'celebrating';

    return Container(
      height: 380,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        boxShadow: [
          BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: SafeArea(
        child: Stack(
          children: [
            // أزرار التحكم العلوية
            Positioned(
              top: 10,
              left: 20,
              child: CircleAvatar(
                backgroundColor: Colors.white24,
                child: IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () {
                    // تسجيل الخروج والعودة للشاشة الرئيسية
                    Provider.of<AppState>(context, listen: false).logout();
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
                  },
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 20,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade400,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.white, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '${_child!.totalStars}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // الشخصية
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      // عند الضغط على الشخصية تشغل صوت عشوائي (مستقبلاً)
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('مرحباً يا ${_child!.name}! 👋'), duration: const Duration(milliseconds: 500)),
                      );
                    },
                    child: Lottie.asset(
                      'assets/lottie/${_child!.gender}_$anim.json',
                      height: 220,
                      controller: _lottieController,
                      onLoaded: (comp) {
                        _lottieController
                          ..duration = comp.duration
                          ..repeat();
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'صباح النشاط، ${_child!.name}!',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black26, blurRadius: 10)],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 2. Level Card (شريط المستوى)
  // ==========================================
  Widget _buildLevelCard() {
    final currentLevel = _child!.currentLevel;
    final starsToNext = _child!.starsToNextLevel;
    // معادلة بسيطة للنسبة المئوية للمستوى (للعرض فقط)
    // نفترض أن كل مستوى يحتاج نقاط محددة، هنا نحسب نسبة تقريبية
    final progress = 1.0 - (starsToNext / (starsToNext + _child!.totalStars + 1)); 

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المستوى $currentLevel',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
              ),
              Text(
                'باقي $starsToNext ⭐ للمستوى القادم',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 3. Tasks Section (المهام)
  // ==========================================
  Widget _buildTasksSection() {
    final waterGoal = DailyProgressService.getAgeBasedWaterGoals()[_child!.age] ?? 1500;
    final exerciseGoal = DailyProgressService.getAgeBasedExerciseGoals()[_child!.age] ?? 30;

    return Column(
      children: [
        _buildTaskTile(
          title: 'شرب الماء',
          value: '${_waterMl.toInt()}',
          target: '${waterGoal.toInt()}',
          unit: 'مل',
          icon: Icons.water_drop,
          color: Colors.blue,
          progress: _waterMl / waterGoal,
          onTap: () => _updateProgress(waterDelta: 250),
        ),
        const SizedBox(height: 16),
        _buildTaskTile(
          title: 'الرياضة',
          value: '$_exerciseMin',
          target: '$exerciseGoal',
          unit: 'دقيقة',
          icon: Icons.directions_run,
          color: Colors.orange,
          progress: _exerciseMin / exerciseGoal,
          onTap: () => _updateProgress(exerciseDelta: 10),
        ),
      ],
    );
  }

  Widget _buildTaskTile({
    required String title,
    required String value,
    required String target,
    required String unit,
    required IconData icon,
    required Color color,
    required double progress,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: color.withOpacity(0.1),
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Text('$value / $target $unit', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: color,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 4. Meals Section (الوجبات)
  // ==========================================
  Widget _buildMealsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الوجبات الصحية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Icon(Icons.restaurant_menu, color: Colors.green.shade600),
            ],
          ),
          const SizedBox(height: 16),
          _buildMealTypeRow('فطور', 'breakfast', Colors.orange),
          const Divider(height: 20),
          _buildMealTypeRow('غداء', 'lunch', Colors.red),
          const Divider(height: 20),
          _buildMealTypeRow('عشاء', 'dinner', Colors.indigo),
        ],
      ),
    );
  }

  Widget _buildMealTypeRow(String title, String type, Color color) {
    final meals = MealsPlanService.getTodayMeals(_child!, type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: meals.length,
            itemBuilder: (context, index) {
              final meal = meals[index];
              return Container(
                width: 80,
                margin: const EdgeInsets.only(left: 10),
                child: InkWell(
                  onTap: () => _updateProgress(caloriesDelta: meal.calories),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: color.withOpacity(0.2)),
                        ),
                        child: Icon(_getFoodIcon(meal.iconId), color: color, size: 24),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        meal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _getFoodIcon(String id) {
    switch (id) {
      case 'egg': return Icons.egg_alt;
      case 'toast': return Icons.breakfast_dining;
      case 'chicken': return Icons.dinner_dining;
      case 'apple': return Icons.apple;
      default: return Icons.fastfood;
    }
  }

  // ==========================================
  // 5. Logic (التحديث)
  // ==========================================
  Future<void> _updateProgress({double waterDelta = 0, int exerciseDelta = 0, double caloriesDelta = 0}) async {
    // 1. تحديث محلي (UI)
    setState(() {
      _waterMl += waterDelta;
      _exerciseMin += exerciseDelta;
      _calories += caloriesDelta;
    });

    // 2. تحديث في الخلفية
    await DailyProgressService.updateTodayProgress(
      child: _child!,
      waterMl: _waterMl,
      exerciseMin: _exerciseMin,
      calories: _calories,
    );

    // 3. إعادة تحميل البيانات بالكامل للتأكد من النجوم والمستويات
    _loadChildData();
  }
}