import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:waiter_pos/data/app_config.dart';

class SumUpCharge {
  const SumUpCharge({
    required this.success,
    required this.message,
    this.transactionCode,
  });

  final bool success;
  final String message;
  final String? transactionCode;
}

class SumUpCheckout {
  static const _channel = MethodChannel('com.waiterpos/sumup');

  static Future<SumUpCharge> charge({
    required int amountPence,
    required String title,
    required String foreignId,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const SumUpCharge(
        success: false,
        message: 'Take card payments from the iPhone or Android app.',
      );
    }
    if (AppConfig.sumUpAffiliateKey.isEmpty) {
      return const SumUpCharge(
        success: false,
        message: 'The SumUp affiliate key is not on this phone yet.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('checkout', {
        'amountPence': amountPence,
        'title': title,
        'foreignId': foreignId,
        'affiliateKey': AppConfig.sumUpAffiliateKey,
      });
      return SumUpCharge(
        success: raw?['success'] == true,
        message: raw?['message'] as String? ?? 'The card was not charged.',
        transactionCode: raw?['transactionCode'] as String?,
      );
    } on PlatformException catch (error) {
      return SumUpCharge(
        success: false,
        message: error.message ?? 'The SumUp machine did not answer.',
      );
    }
  }
}
