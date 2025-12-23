import 'models.dart';
import 'shared_prefs_helper.dart';
import 'audio_player_service.dart';

class DailyProgressService {
  // ==============================
  // 1. تعريف الأهداف (Goals Configuration)
  // ==============================

  static Map<int, double> getAgeBasedWaterGoals() {
    return {
      3: 800.0, 4: 900.0, 5: 1000.0, 6: 1100.0, 7: 1200.0,
      8: 1300.0, 9: 1400.0, 10: 1500.0, 11: 1600.0, 12: 1700.0,
    };
  }

  static Map<int, int> getAgeBasedExerciseGoals() {
    return {
      3: 20, 4: 20, 5: 25, 6: 25, 7: 30,
      8: 30, 9: 30, 10: 35, 11: 35, 12: 40,
    };
  }

  // ==============================
  // 2. منطق الحسابات (Calculation Logic)
  // ==============================

  static int calculateDailyStars({
    required ChildUser child,
    required double waterMl,
    required int exerciseMin,
    required double calories,
  }) {
    int stars = 0;

    // 1. الماء
    final waterGoal = getAgeBasedWaterGoals()[child.age] ?? 1500.0;
    if (waterMl >= waterGoal) stars += 3;
    else if (waterMl >= waterGoal * 0.7) stars += 2;
    else if (waterMl >= waterGoal * 0.4) stars += 1;

    // 2. الرياضة
    final exerciseGoal = getAgeBasedExerciseGoals()[child.age] ?? 30;
    if (exerciseMin >= exerciseGoal) stars += 3;
    else if (exerciseMin >= exerciseGoal * 0.7) stars += 2;
    else if (exerciseMin >= exerciseGoal * 0.4) stars += 1;

    // 3. الوجبات (80% من الهدف)
    final mealsGoal = child.dailyEnergyGoal * 0.8;
    if (calories >= mealsGoal) stars += 3;
    else if (calories >= mealsGoal * 0.7) stars += 2;
    else if (calories >= mealsGoal * 0.4) stars += 1;

    return stars;
  }

  // ==============================
  // 3. تحديث البيانات (Update Action)
  // ==============================

  static Future<void> updateTodayProgress({
    required ChildUser child,
    required double waterMl,
    required int exerciseMin,
    required double calories,
  }) async {
    // 1. جلب التقدم الحالي
    final oldProgress = child.getTodayProgress() ?? DailyProgress.empty();
    final oldStars = oldProgress.starsEarned;

    // 2. حساب النجوم الجديدة
    final newStarsTotal = calculateDailyStars(
      child: child,
      waterMl: waterMl,
      exerciseMin: exerciseMin,
      calories: calories,
    );

    // 3. التحقق من الإنجازات للأهداف (لحساب الـ Streak لاحقاً)
    final waterGoal = getAgeBasedWaterGoals()[child.age] ?? 1500.0;
    final exerciseGoal = getAgeBasedExerciseGoals()[child.age] ?? 30;
    final mealsGoal = child.dailyEnergyGoal * 0.8;

    final today = DateTime.now();

    // تجهيز الكائن الجديد
    // ملاحظة: هنا نحتاج تحديث القائمة كاملة داخل SharedPrefs
    // لكن للتبسيط سنقوم بتعديل الطفل وحفظه
    
    // إنشاء نسخة جديدة من الطفل مع التحديث
    List<DailyProgress> updatedProgressList = List.from(child.dailyProgress);
    
    // حذف سجل اليوم القديم إن وجد
    updatedProgressList.removeWhere((p) => 
      p.date.year == today.year && p.date.month == today.month && p.date.day == today.day
    );

    // إضافة السجل الجديد
    final newProgress = DailyProgress(
      date: today,
      waterConsumed: waterMl,
      exerciseMinutes: exerciseMin,
      mealsCalories: calories,
      starsEarned: newStarsTotal,
      waterGoalAchieved: waterMl >= waterGoal,
      exerciseGoalAchieved: exerciseMin >= exerciseGoal,
      mealsGoalAchieved: calories >= mealsGoal,
    );
    
    updatedProgressList.add(newProgress);

    // حساب فرق النجوم لإضافته للمجموع الكلي
    final starsDelta = newStarsTotal - oldStars;
    
    final updatedChild = child.copyWith(
      dailyProgress: updatedProgressList,
      totalStars: child.totalStars + starsDelta,
    );

    // 4. تشغيل الأصوات
    await _handleSoundFeedback(
      child: child,
      waterMl: waterMl,
      exerciseMin: exerciseMin,
      calories: calories,
      newStars: newStarsTotal,
      oldStars: oldStars,
    );

    // 5. حفظ في قاعدة البيانات
    await SharedPrefsHelper.updateChild(updatedChild);
  }

  // ==============================
  // 4. إدارة الأصوات
  // ==============================

  static Future<void> _handleSoundFeedback({
    required ChildUser child,
    required double waterMl,
    required int exerciseMin,
    required double calories,
    required int newStars,
    required int oldStars,
  }) async {
    if (newStars > oldStars) {
      await child.playStarSound();
      return;
    }

    final oldProgress = child.getTodayProgress() ?? DailyProgress.empty();
    final waterGoal = getAgeBasedWaterGoals()[child.age] ?? 1500.0;

    // مثال بسيط للماء
    if (waterMl >= waterGoal && oldProgress.waterConsumed < waterGoal) {
      await child.playTaskSound('water', isGoalAchieved: true);
    } else if (waterMl > oldProgress.waterConsumed) {
      await child.playTaskSound('water', isGoalAchieved: false);
    }
    // يمكن تكرار المنطق للرياضة والأكل
  }
}