import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

class Helpers {
  /// ✅ دالة ذكية لترجمة البيانات القادمة من الباك إند تلقائياً
  /// [context]: لجلب اللغة الحالية للتطبيق
  /// [data]: الكائن (Map) الذي يحتوي على البيانات (مثلاً الوجبة أو الباقة)
  /// [key]: اسم الحقل الأساسي بالعربي (مثلاً 'name', 'description')
  ///
  /// الإرجاع: النص المناسب حسب اللغة (إذا إنجليزي يرجع name_en، وإذا فارغ يرجع name)
  static String translate(BuildContext context, dynamic data, String key) {
    if (data == null) return '';

    // 1. معرفة لغة التطبيق الحالية
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isEnglish = langProvider.appLocale.languageCode == 'en';

    // 2. إذا كانت اللغة إنجليزية
    if (isEnglish) {
      String enKey = '${key}_en'; // اسم الحقل الإنجليزي (مثلاً name_en)
      
      // التعامل مع البيانات إذا كانت Map (JSON)
      if (data is Map) {
        // هل يوجد قيمة في الحقل الإنجليزي؟
        if (data.containsKey(enKey) && data[enKey] != null && data[enKey].toString().trim().isNotEmpty) {
          return data[enKey].toString();
        }
        // إذا لم يوجد إنجليزي، نستخدم العربي كاحتياطي (Fallback)
        return data[key]?.toString() ?? '';
      }
    }

    // 3. الحالة الافتراضية (عربي)
    if (data is Map) {
      return data[key]?.toString() ?? '';
    }

    return '';
  }
}