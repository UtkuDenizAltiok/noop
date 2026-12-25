package com.noop.ui

import java.io.File
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StressRawReadScopeTest {
    private fun source(): String {
        var dir: File? = File(System.getProperty("user.dir"))
        repeat(5) {
            val current = dir ?: return@repeat
            val candidate = File(current, "app/src/main/java/com/noop/ui/StressScreen.kt")
            if (candidate.isFile) return candidate.readText()
            dir = current.parentFile
        }
        error("StressScreen.kt not found from ${System.getProperty("user.dir")}")
    }

    @Test
    fun intradayAndBaselineUseDeviceAwareRawReads() {
        val text = source().replace(Regex("\\s+"), " ")
        assertTrue(text.contains("val source = effectiveActiveStrapId(publishedSource, vm.deviceId)"))
        assertTrue(text.contains("LaunchedEffect(source, lifecycleOwner)"))
        assertTrue(text.contains("loadDaytimeCore(vm, source, personal)"))
        assertTrue(text.contains("hrSamplesUnion(source, from, nowSeconds"))
        assertTrue(text.contains("vm.repo, source, todayWindow.day"))
        assertTrue(text.contains("rrIntervalsUnion(source, from, nowSeconds"))
        assertTrue(text.contains("gravitySamplesUnion(source, from, nowSeconds"))
        assertFalse(Regex("(hrSamples|rrIntervals|gravitySamples)\\(\\s*\"my-whoop\"").containsMatchIn(text))
    }

    @Test
    fun storedDailyStressUsesTheSharedFeedWithCanonicalFallback() {
        val text = source()
        assertTrue(text.contains("vm.dashboardReadings.collectAsStateWithLifecycle()"))
        assertTrue(text.contains("it.source == source"))
        // The SQL fixture also runs the production query with active, canonical and decoy rows.
        val day = "2026-07-02"
        val days = listOf(com.noop.data.DailyMetric(deviceId = "second", day = day))
        val canonical = com.noop.data.MetricSeriesRow("my-whoop", day, "stress", 1.25)
        val unrelated = canonical.copy(deviceId = "unrelated", value = 2.75)
        val result = DashboardReadings.resolve("second", days, listOf(unrelated, canonical))
        assertTrue(result.stress?.usingStored == true)
        org.junit.Assert.assertEquals(1.25, result.stress!!.score, 0.0)
    }
}
