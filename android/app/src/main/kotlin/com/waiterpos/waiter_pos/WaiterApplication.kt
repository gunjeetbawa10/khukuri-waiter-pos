package com.waiterpos.waiter_pos

import android.app.Application
import com.sumup.merchant.reader.api.SumUpState

class WaiterApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        SumUpState.init(this)
    }
}
