import 'package:audioplayers/audioplayers.dart';
import 'models.dart';

class AudioPlayerService {
  // Singleton Pattern لضمان وجود نسخة واحدة فقط من مشغل الصوت في التطبيق كله
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();

  // تهيئة الخدمة
  Future<void> init() async {
    // إعداد المشغل ليكون جاهزاً، وضع Stop يحرر الموارد بمجرد انتهاء الصوت
    await _audioPlayer.setReleaseMode(ReleaseMode.stop);
  }

  // تشغيل صوت تشجيعي أو صوت تحقيق الهدف
  Future<void> playSuccessSound({
    required String gender, // "boy" أو "girl"
    required String language, // "ar" أو "en"
    required String taskType, // "water", "exercise", "meal", "star"
    required bool isGoalAchieved, // true = goal (إنجاز كبير), false = good (تشجيع عادي)
  }) async {
    try {
      // إيقاف أي صوت سابق لمنع التداخل
      await stop();

      final soundPath = _getSoundPath(
        gender: gender,
        language: language,
        taskType: taskType,
        isGoalAchieved: isGoalAchieved,
      );

      // تشغيل الملف من مجلد الـ assets
      await _audioPlayer.play(AssetSource(soundPath));
    } catch (e) {
      print('خطأ في تشغيل الصوت: $e');
    }
  }

  // إيقاف الصوت يدوياً
  Future<void> stop() async {
    await _audioPlayer.stop();
  }

  // تحرير الموارد عند إغلاق التطبيق
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }

  // دالة داخلية لتكوين مسار الملف الصحيح بناءً على القواعد
  String _getSoundPath({
    required String gender,
    required String language,
    required String taskType,
    required bool isGoalAchieved,
  }) {
    // تحديد البادئة ونوع الملف بناءً على الجنس
    // الولد: wav
    // البنت: mp3
    final prefix = gender == 'boy' ? 'boy' : 'girl';
    final ext = gender == 'boy' ? 'wav' : 'mp3';

    // حالة خاصة: صوت النجمة (ليس له good/goal)
    if (taskType == 'star') {
      return 'sounds/$gender/${prefix}_star_$language.$ext';
    }

    // تحديد الحالة (هدف كامل أم تشجيع عادي)
    final status = isGoalAchieved ? 'goal' : 'good';

    // تركيب المسار النهائي
    // مثال: sounds/boy/boy_water_goal_ar.wav
    return 'sounds/$gender/${prefix}_${taskType}_${status}_$language.$ext';
  }
}

// =======================================================
// Extension: (هام جداً)
// هذا الجزء يضيف دوال الصوت مباشرة لكائن ChildUser
// مما يسمح بكتابة child.playTaskSound(...) في أي مكان
// =======================================================
extension AudioHelper on ChildUser {
  Future<void> playTaskSound(String taskType,
      {bool isGoalAchieved = false}) async {
    final audioService = AudioPlayerService();
    await audioService.playSuccessSound(
      gender: gender,
      language: language,
      taskType: taskType,
      isGoalAchieved: isGoalAchieved,
    );
  }

  Future<void> playStarSound() async {
    final audioService = AudioPlayerService();
    await audioService.playSuccessSound(
      gender: gender,
      language: language,
      taskType: 'star',
      isGoalAchieved: true, // النجمة دائماً تعتبر إنجاز
    );
  }
}