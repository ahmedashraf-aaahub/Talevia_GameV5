import 'models.dart';

class MealsPlanService {
  // ==============================
  // 1. إدارة الخطط (Plan Management)
  // ==============================

  // جلب خطة اليوم الحالي (من الـ 90 يوم المتكررة)
  // تم تغيير ChildData إلى ChildUser
  static DailyMealPlan getTodayMealPlan(ChildUser child) {
    // نستخدم يوم الشهر لتحديد الخطة (1-30)
    final dayOfMonth = DateTime.now().day;
    final indexIn30 = (dayOfMonth - 1) % 30; // لضمان أن المؤشر دائماً بين 0 و 29
    
    // حماية إضافية في حال كانت القائمة فارغة
    if (child.mealsPlan.isEmpty) {
      return DefaultDataGenerator.generate90DaysPlan()[0];
    }
    
    return child.mealsPlan[indexIn30];
  }

  // جلب قائمة وجبات لنوع محدد في اليوم الحالي
  static List<Meal> getTodayMeals(ChildUser child, String mealType) {
    final todayPlan = getTodayMealPlan(child);
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return todayPlan.breakfast;
      case 'lunch':
        return todayPlan.lunch;
      case 'dinner':
        return todayPlan.dinner;
      case 'snacks':
        return todayPlan.snacks;
      default:
        return [];
    }
  }

  // ==============================
  // 2. حساب السعرات (Calories Logic)
  // ==============================

  // حساب السعرات الحرارية المتوقعة (المخطط لها) لليوم
  static double getTodayExpectedCalories(ChildUser child) {
    final todayPlan = getTodayMealPlan(child);
    return todayPlan.breakfast.fold<double>(0, (sum, m) => sum + m.calories) +
        todayPlan.lunch.fold<double>(0, (sum, m) => sum + m.calories) +
        todayPlan.dinner.fold<double>(0, (sum, m) => sum + m.calories) +
        todayPlan.snacks.fold<double>(0, (sum, m) => sum + m.calories);
  }

  // التحقق هل الوجبة صحية أم لا (بناءً على حدود السعرات والعمر)
  static bool isHealthyMeal(Meal meal, ChildUser child) {
    final allLimits = _getMealCalorieLimits(child.age);
    // نستخدم حدود "meal" العامة لو النوع غير محدد بدقة
    final limits = allLimits['meal'] ?? {'min': 0.0, 'max': 1000.0};

    final min = limits['min'] ?? 0.0;
    final max = limits['max'] ?? 1000.0;

    return meal.calories >= min && meal.calories <= max;
  }

  // الحصول على حدود السعرات لكل نوع وجبة حسب العمر
  static Map<String, Map<String, double>> _getMealCalorieLimits(int age) {
    final baseLimits = {
      'breakfast': {'min': 200.0, 'max': 500.0},
      'lunch': {'min': 400.0, 'max': 800.0},
      'dinner': {'min': 300.0, 'max': 600.0},
      'snack': {'min': 50.0, 'max': 250.0},
      'meal': {'min': 200.0, 'max': 800.0}, // عام
    };

    // تعديل الحدود حسب الفئة العمرية
    final ageMultiplier = age <= 5
        ? 0.8 // الصغار يحتاجون أقل
        : age <= 10
            ? 1.0 // المتوسط
            : 1.2; // الكبار

    return {
      for (final entry in baseLimits.entries)
        entry.key: {
          'min': entry.value['min']! * ageMultiplier,
          'max': entry.value['max']! * ageMultiplier,
        }
    };
  }

  // ==============================
  // 3. الاقتراحات (Suggestions)
  // ==============================

  // اقتراح وجبات إضافية إذا كان الطفل جائعاً
  static List<Meal> getMealSuggestions(ChildUser child, String mealType) {
    final todayProgress = child.getTodayProgress() ?? DailyProgress.empty();
    
    // كم باقي من السعرات المسموحة؟
    final caloriesRemaining = child.dailyEnergyGoal - todayProgress.mealsCalories;

    if (caloriesRemaining <= 100) {
      return []; // لا نقترح شيئاً إذا اكتفى الطفل
    }

    final suggestions = <Meal>[];
    
    // 1. نضيف وجبات اليوم المخططة أولاً
    final todayMeals = getTodayMeals(child, mealType);
    suggestions.addAll(todayMeals);

    // 2. إذا كانت القائمة قصيرة، نضيف وجبات عامة صحية
    if (suggestions.length < 3) {
      suggestions.addAll(_getExtraHealthyMeals(mealType));
    }

    return suggestions.take(4).toList();
  }

  // قائمة وجبات صحية إضافية (Hardcoded)
  static List<Meal> _getExtraHealthyMeals(String mealType) {
    final extraMeals = {
      'breakfast': [
        Meal(name: 'شوفان بالحليب', calories: 280, iconId: 'oats'),
        Meal(name: 'عجة بيض وخضار', calories: 320, iconId: 'egg'),
        Meal(name: 'بان كيك صحي', calories: 300, iconId: 'pancake'),
      ],
      'lunch': [
        Meal(name: 'دجاج وخضار', calories: 550, iconId: 'chicken'),
        Meal(name: 'برجر منزلي', calories: 600, iconId: 'burger'),
        Meal(name: 'مكرونة بصلصة حمراء', calories: 450, iconId: 'pasta'),
      ],
      'dinner': [
        Meal(name: 'سمك مشوي', calories: 400, iconId: 'fish'),
        Meal(name: 'ساندويتش جبن', calories: 350, iconId: 'sandwich'),
        Meal(name: 'سلطة تونة', calories: 300, iconId: 'salad'),
      ],
      'snacks': [
        Meal(name: 'تفاحة', calories: 80, iconId: 'apple'),
        Meal(name: 'مكسرات', calories: 150, iconId: 'nuts'),
        Meal(name: 'كوب حليب', calories: 120, iconId: 'milk'),
      ],
    };

    return extraMeals[mealType.toLowerCase()] ?? 
           extraMeals['breakfast']!; 
  }

  // ==============================
  // 4. ملخصات (Summaries)
  // ==============================

  // ملخص خطة اليوم للعرض في لوحة التحكم
  static Map<String, dynamic> getTodayPlanSummary(ChildUser child) {
    final todayPlan = getTodayMealPlan(child);

    return {
      'day': todayPlan.day,
      'breakfastCalories': todayPlan.breakfast.fold<double>(0, (sum, m) => sum + m.calories),
      'lunchCalories': todayPlan.lunch.fold<double>(0, (sum, m) => sum + m.calories),
      'dinnerCalories': todayPlan.dinner.fold<double>(0, (sum, m) => sum + m.calories),
      'snacksCalories': todayPlan.snacks.fold<double>(0, (sum, m) => sum + m.calories),
      'totalCalories': getTodayExpectedCalories(child),
    };
  }

  static Meal getRandomHealthyMeal() {
    return Meal(
      name: 'وجبة صحية خفيفة',
      calories: 200,
      iconId: 'healthy_food',
    );
  }
}