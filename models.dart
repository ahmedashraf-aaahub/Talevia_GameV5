import 'dart:convert';

// ==========================================
// 1. Child User Model (الطفل الشامل)
// ==========================================
class ChildUser {
  // بيانات الحساب
  final String id;
  final String name;
  final String email;
  final String password;
  final String? parentEmail; // لربط الطفل بولي الأمر
  final bool isApproved; // هل وافق الأدمن عليه؟
  
  // بيانات اللعبة والشخصية
  final int age;
  final String gender; // 'boy' or 'girl'
  final String language; // 'ar' or 'en'
  final double dailyEnergyGoal;
  
  // بيانات التقدم
  final int totalStars;
  final List<DailyProgress> dailyProgress;
  final List<DailyMealPlan> mealsPlan;
  final DateTime createdDate;

  ChildUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.parentEmail,
    this.isApproved = false,
    required this.age,
    required this.gender,
    required this.language,
    required this.dailyEnergyGoal,
    required this.totalStars,
    required this.dailyProgress,
    required this.mealsPlan,
    required this.createdDate,
  });

  // حساب المستوى الحالي بناءً على النجوم
  int get currentLevel {
    if (totalStars < 50) return 1;
    if (totalStars < 150) return 2;
    if (totalStars < 300) return 3;
    if (totalStars < 500) return 4;
    return 5; // مستوى الأسطورة
  }

  // معرفة النجوم المتبقية للمستوى القادم
  int get starsToNextLevel {
    if (currentLevel == 1) return 50 - totalStars;
    if (currentLevel == 2) return 150 - totalStars;
    if (currentLevel == 3) return 300 - totalStars;
    if (currentLevel == 4) return 500 - totalStars;
    return 0;
  }

  ChildUser copyWith({
    String? id,
    String? name,
    String? email,
    String? password,
    String? parentEmail,
    bool? isApproved,
    int? age,
    String? gender,
    String? language,
    double? dailyEnergyGoal,
    int? totalStars,
    List<DailyProgress>? dailyProgress,
    List<DailyMealPlan>? mealsPlan,
    DateTime? createdDate,
  }) {
    return ChildUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      parentEmail: parentEmail ?? this.parentEmail,
      isApproved: isApproved ?? this.isApproved,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      language: language ?? this.language,
      dailyEnergyGoal: dailyEnergyGoal ?? this.dailyEnergyGoal,
      totalStars: totalStars ?? this.totalStars,
      dailyProgress: dailyProgress ?? this.dailyProgress,
      mealsPlan: mealsPlan ?? this.mealsPlan,
      createdDate: createdDate ?? this.createdDate,
    );
  }

  factory ChildUser.fromJson(Map<String, dynamic> json) {
    return ChildUser(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      parentEmail: json['parentEmail'],
      isApproved: json['isApproved'] ?? false,
      age: json['age'] ?? 10,
      gender: json['gender'] ?? 'boy',
      language: json['language'] ?? 'ar',
      dailyEnergyGoal: (json['dailyEnergyGoal'] ?? 2000).toDouble(),
      totalStars: json['totalStars'] ?? 0,
      dailyProgress: (json['dailyProgress'] as List<dynamic>?)
              ?.map((e) => DailyProgress.fromJson(e))
              .toList() ?? [],
      mealsPlan: (json['mealsPlan'] as List<dynamic>?)
              ?.map((e) => DailyMealPlan.fromJson(e))
              .toList() ?? [],
      createdDate: DateTime.parse(json['createdDate'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'password': password,
      'parentEmail': parentEmail,
      'isApproved': isApproved,
      'age': age,
      'gender': gender,
      'language': language,
      'dailyEnergyGoal': dailyEnergyGoal,
      'totalStars': totalStars,
      'dailyProgress': dailyProgress.map((e) => e.toJson()).toList(),
      'mealsPlan': mealsPlan.map((e) => e.toJson()).toList(),
      'createdDate': createdDate.toIso8601String(),
    };
  }

  // الحصول على تقدم اليوم الحالي
  DailyProgress? getTodayProgress() {
    final today = DateTime.now();
    try {
      return dailyProgress.firstWhere(
        (progress) => _isSameDay(progress.date, today),
      );
    } catch (e) {
      return null;
    }
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }
}

// ==========================================
// 2. Parent User Model (ولي الأمر)
// ==========================================
class ParentUser {
  final String id;
  final String name;
  final String email;
  final String password;
  final List<String> linkedChildEmails; // نربط عن طريق الإيميل

  ParentUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.linkedChildEmails,
  });

  factory ParentUser.fromJson(Map<String, dynamic> json) {
    return ParentUser(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      linkedChildEmails: List<String>.from(json['linkedChildEmails'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'password': password,
      'linkedChildEmails': linkedChildEmails,
    };
  }
}

// ==========================================
// 3. Daily Progress (تقدم اليوم)
// ==========================================
class DailyProgress {
  final DateTime date;
  final double waterConsumed; // ml
  final int exerciseMinutes;
  final double mealsCalories;
  final int starsEarned;
  
  // تتبعات الأهداف للإنجاز
  final bool waterGoalAchieved;
  final bool exerciseGoalAchieved;
  final bool mealsGoalAchieved;

  DailyProgress({
    required this.date,
    required this.waterConsumed,
    required this.exerciseMinutes,
    required this.mealsCalories,
    required this.starsEarned,
    required this.waterGoalAchieved,
    required this.exerciseGoalAchieved,
    required this.mealsGoalAchieved,
  });

  DailyProgress copyWith({
    DateTime? date,
    double? waterConsumed,
    int? exerciseMinutes,
    double? mealsCalories,
    int? starsEarned,
    bool? waterGoalAchieved,
    bool? exerciseGoalAchieved,
    bool? mealsGoalAchieved,
  }) {
    return DailyProgress(
      date: date ?? this.date,
      waterConsumed: waterConsumed ?? this.waterConsumed,
      exerciseMinutes: exerciseMinutes ?? this.exerciseMinutes,
      mealsCalories: mealsCalories ?? this.mealsCalories,
      starsEarned: starsEarned ?? this.starsEarned,
      waterGoalAchieved: waterGoalAchieved ?? this.waterGoalAchieved,
      exerciseGoalAchieved: exerciseGoalAchieved ?? this.exerciseGoalAchieved,
      mealsGoalAchieved: mealsGoalAchieved ?? this.mealsGoalAchieved,
    );
  }

  factory DailyProgress.empty() {
    return DailyProgress(
      date: DateTime.now(),
      waterConsumed: 0,
      exerciseMinutes: 0,
      mealsCalories: 0,
      starsEarned: 0,
      waterGoalAchieved: false,
      exerciseGoalAchieved: false,
      mealsGoalAchieved: false,
    );
  }

  factory DailyProgress.fromJson(Map<String, dynamic> json) {
    return DailyProgress(
      date: DateTime.parse(json['date']),
      waterConsumed: (json['waterConsumed'] ?? 0).toDouble(),
      exerciseMinutes: json['exerciseMinutes'] ?? 0,
      mealsCalories: (json['mealsCalories'] ?? 0).toDouble(),
      starsEarned: json['starsEarned'] ?? 0,
      waterGoalAchieved: json['waterGoalAchieved'] ?? false,
      exerciseGoalAchieved: json['exerciseGoalAchieved'] ?? false,
      mealsGoalAchieved: json['mealsGoalAchieved'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'waterConsumed': waterConsumed,
      'exerciseMinutes': exerciseMinutes,
      'mealsCalories': mealsCalories,
      'starsEarned': starsEarned,
      'waterGoalAchieved': waterGoalAchieved,
      'exerciseGoalAchieved': exerciseGoalAchieved,
      'mealsGoalAchieved': mealsGoalAchieved,
    };
  }
}

// ==========================================
// 4. Meals & Plans (الوجبات والخطط)
// ==========================================
class DailyMealPlan {
  final int day;
  final List<Meal> breakfast;
  final List<Meal> lunch;
  final List<Meal> dinner;
  final List<Meal> snacks;

  DailyMealPlan({
    required this.day,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.snacks,
  });

  factory DailyMealPlan.fromJson(Map<String, dynamic> json) {
    return DailyMealPlan(
      day: json['day'] ?? 1,
      breakfast: (json['breakfast'] as List?)?.map((e) => Meal.fromJson(e)).toList() ?? [],
      lunch: (json['lunch'] as List?)?.map((e) => Meal.fromJson(e)).toList() ?? [],
      dinner: (json['dinner'] as List?)?.map((e) => Meal.fromJson(e)).toList() ?? [],
      snacks: (json['snacks'] as List?)?.map((e) => Meal.fromJson(e)).toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    'day': day,
    'breakfast': breakfast.map((e) => e.toJson()).toList(),
    'lunch': lunch.map((e) => e.toJson()).toList(),
    'dinner': dinner.map((e) => e.toJson()).toList(),
    'snacks': snacks.map((e) => e.toJson()).toList(),
  };
}

class Meal {
  final String name;
  final double calories;
  final String iconId; // معرف الأيقونة (egg, apple, etc.)

  Meal({required this.name, required this.calories, required this.iconId});

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      name: json['name'] ?? '',
      calories: (json['calories'] ?? 0).toDouble(),
      iconId: json['iconId'] ?? 'food',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'calories': calories,
    'iconId': iconId,
  };
}

// ==========================================
// 5. Default Data Generators (مولد البيانات)
// ==========================================
class DefaultDataGenerator {
  // توليد خطة 90 يوم
  static List<DailyMealPlan> generate90DaysPlan() {
    return List.generate(30, (index) => _getDayPlan(index + 1))
        .expand((day) => [day, day, day])
        .toList();
  }

  static DailyMealPlan _getDayPlan(int day) {
    return DailyMealPlan(
      day: day,
      breakfast: [
        Meal(name: 'بيض مسلوق', calories: 150, iconId: 'egg'),
        Meal(name: 'خبز أسمر', calories: 100, iconId: 'toast'),
      ],
      lunch: [
        Meal(name: 'دجاج مشوي', calories: 300, iconId: 'chicken'),
        Meal(name: 'أرز', calories: 200, iconId: 'rice'),
        Meal(name: 'سلطة', calories: 50, iconId: 'salad'),
      ],
      dinner: [
        Meal(name: 'زبادي', calories: 120, iconId: 'yogurt'),
        Meal(name: 'تفاحة', calories: 80, iconId: 'apple'),
      ],
      snacks: [
        Meal(name: 'مكسرات', calories: 100, iconId: 'nuts'),
      ],
    );
  }
}