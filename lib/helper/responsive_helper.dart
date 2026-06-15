import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';

class ResponsiveHelper {
  static bool get isMobilePhone => !kIsWeb;

  static bool get isDesktop => Get.context!.width >= 1300;
}
//مكان مركزي واحد لشكل كل الرسائل المنبثقة في التطبيق. لو أردت تغيير الشكل (الألوان، الموضع، المدة) → تعدّل ملف واحد فقط ويتطبّق على كل التطبيق