package com.waiterpos.waiter_pos

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.sumup.merchant.reader.api.SumUpAPI
import com.sumup.merchant.reader.api.SumUpLogin
import com.sumup.merchant.reader.api.SumUpPayment
import java.math.BigDecimal
import java.math.RoundingMode

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var amountPence: Int = 0
    private var paymentTitle: String = ""
    private var foreignId: String = ""

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel)
            .setMethodCallHandler { call, result ->
                if (call.method != "checkout") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    result.error("busy", "A card payment is already in progress.", null)
                    return@setMethodCallHandler
                }
                val affiliateKey = call.argument<String>("affiliateKey") ?: ""
                if (affiliateKey.isEmpty()) {
                    result.success(failure("Add the SumUp affiliate key before taking a card."))
                    return@setMethodCallHandler
                }
                amountPence = call.argument<Int>("amountPence") ?: 0
                paymentTitle = call.argument<String>("title") ?: "Table"
                foreignId = call.argument<String>("foreignId") ?: ""
                if (amountPence < 100) {
                    result.success(failure("SumUp needs a bill of at least £1.00."))
                    return@setMethodCallHandler
                }
                pending = result
                if (SumUpAPI.isLoggedIn()) {
                    startCheckout()
                } else {
                    SumUpAPI.openLoginActivity(
                        this,
                        SumUpLogin.builder(affiliateKey).build(),
                        loginRequest,
                    )
                }
            }
    }

    private fun startCheckout() {
        val pounds = BigDecimal(amountPence)
            .movePointLeft(2)
            .setScale(2, RoundingMode.HALF_UP)
        val payment = SumUpPayment.builder()
            .total(pounds)
            .currency(SumUpPayment.Currency.GBP)
            .title(paymentTitle)
            .foreignTransactionId(foreignId)
            .skipSuccessScreen()
            .build()
        SumUpAPI.checkout(this, payment, checkoutRequest)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == loginRequest) {
            val code = data?.getIntExtra(SumUpAPI.Response.RESULT_CODE, -1)
            if (code == SumUpAPI.Response.ResultCode.SUCCESSFUL ||
                code == SumUpAPI.Response.ResultCode.ERROR_ALREADY_LOGGED_IN
            ) {
                startCheckout()
            } else {
                finishPending(false, null, data?.getStringExtra(SumUpAPI.Response.MESSAGE)
                    ?: "SumUp sign-in did not finish.")
            }
            return
        }
        if (requestCode == checkoutRequest) {
            val code = data?.getIntExtra(SumUpAPI.Response.RESULT_CODE, -1)
            if (code == SumUpAPI.Response.ResultCode.SUCCESSFUL) {
                finishPending(true, data?.getStringExtra(SumUpAPI.Response.TX_CODE), "Paid")
            } else {
                finishPending(
                    false,
                    null,
                    data?.getStringExtra(SumUpAPI.Response.MESSAGE)
                        ?: "The card was not charged.",
                )
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun finishPending(success: Boolean, transactionCode: String?, message: String) {
        pending?.success(
            mapOf(
                "success" to success,
                "transactionCode" to transactionCode,
                "message" to message,
            ),
        )
        pending = null
    }

    private fun failure(message: String): Map<String, Any?> {
        return mapOf("success" to false, "transactionCode" to null, "message" to message)
    }

    companion object {
        private const val channel = "com.waiterpos/sumup"
        private const val loginRequest = 11
        private const val checkoutRequest = 12
    }
}
