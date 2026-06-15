import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pulse_hear/helper/responsive_helper.dart';
import 'package:pulse_hear/util/dimensions.dart';
import 'package:pulse_hear/util/images.dart';
import 'package:pulse_hear/util/styles.dart';

void showCustomSnackBar(String message, {bool isError = true, int seconds = 3,String? subMessage}) {
  if (Get.isSnackbarOpen) {
    Get.closeCurrentSnackbar();
  }
  Get.showSnackbar(GetSnackBar(
    dismissDirection: DismissDirection.horizontal,
    margin: const EdgeInsets.all(Dimensions.paddingSizeSmall).copyWith(
      right: ResponsiveHelper.isDesktop ? Get.context!.width*0.7 : Dimensions.paddingSizeSmall,
    ),
    duration: Duration(seconds: seconds),
    backgroundColor: Get.isDarkMode ? Colors.white : Theme.of(Get.context!).textTheme.titleMedium!.color!,
    borderRadius: Dimensions.paddingSizeSmall,
    messageText: Row(children: [
      Image.asset(isError ? Images.logo : Images.logo,height: 20,width: 20,),

      const SizedBox(width: Dimensions.paddingSize,),
      Expanded(child: SizedBox(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message, style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.titleMedium!.color : Colors.white)),
        subMessage != null ?
        Text(subMessage, style: textMedium.copyWith(color: Colors.white.withValues(alpha:0.75))) : const SizedBox(),

      ]))),

    ]),

  ));

}
//مكان مركزي واحد لشكل كل الرسائل المنبثقة في التطبيق. لو أردت تغيير الشكل (الألوان، الموضع، المدة) → تعدّل ملف واحد فقط ويتطبّق على كل التطبيق