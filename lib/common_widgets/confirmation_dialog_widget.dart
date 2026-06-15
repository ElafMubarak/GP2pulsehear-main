import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/util/dimensions.dart';
import 'package:pulse_hear/util/styles.dart';

class ConfirmationDialogWidget extends StatelessWidget {
  final String icon;
  final String? title;
  final String description;
  final Function onYesPressed;
  final bool isLogOut;
  final Function? onNoPressed;
  final bool isLoading;

  const ConfirmationDialogWidget({
    super.key,
    required this.icon,
    this.title,
    required this.description,
    required this.onYesPressed,
    this.isLogOut = false,
    this.onNoPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
        backgroundColor: Colors.transparent, // لجعل الخلفية شفافة
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFFFFF), // نهاية التدرج

                Color(0xFFFFEFF2), // بداية التدرج
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(icon, width: 50, height: 50),

                const SizedBox(height: Dimensions.paddingSizeLarge),

                // العنوان
                if (title != null)
                  Text(
                    title!,
                    textAlign: TextAlign.center,
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeExtraLarge,
                      color: Colors.red,
                    ),
                  ),

                const SizedBox(height: Dimensions.paddingSizeSmall),

                // الوصف
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style:
                      textMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
                ),

                const SizedBox(height: Dimensions.paddingSizeLarge),

                // مؤشر التحميل أو الأزرار
                isLoading
                    ? SpinKitCircle(
                        color: Theme.of(context).primaryColor, size: 40.0)
                    : Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => onYesPressed(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).primaryColor,
                                minimumSize: const Size(double.infinity, 40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      Dimensions.radiusSmall),
                                ),
                              ),
                              child: Text(
                                isLogOut ? 'تسجيل الخروج' : 'نعم',
                                style: textBold.copyWith(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: Dimensions.paddingSizeLarge),
                          Expanded(
                            child: TextButton(
                              onPressed: () => onNoPressed != null
                                  ? onNoPressed!()
                                  : Get.back(),
                              style: TextButton.styleFrom(
                                backgroundColor: Theme.of(context)
                                    .disabledColor
                                    .withValues(alpha: 0.2),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        Dimensions.radiusSmall)),
                              ),
                              child: Text(
                                isLogOut ? 'إلغاء' : 'لا',
                                style: textBold.copyWith(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyMedium!
                                        .color),
                              ),
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ));
  }
}
