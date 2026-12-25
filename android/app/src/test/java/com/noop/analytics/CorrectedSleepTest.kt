package com.noop.analytics

import com.noop.data.HrSample
import com.noop.data.RrInterval
import com.noop.data.SleepSession
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CorrectedSleepTest {
    private val profile = UserProfile(weightKg = 75.0, heightCm = 178.0, age = 30.0, sex = "male")

    /** Swift CorrectedSleepTests, same raw signals and masks in the same order. */
    @Test fun editedIntervalAndLateBeatsUseOnlyTheRemainingWindow() {
        val start = 1_768_514_400L
        val end = start + 8 * 3600
        val a = start + 3600
        val b = end - 3600
        val day = AnalyticsEngine.dayString(end, 0)
        val old = DetectedSleep(start, end, 1.0, listOf(StageSegment(start, end, "light")), 45, 99.0)
        val stages = AnalyticsEngine.encodeStages(listOf(StageSegment(a, b, "light")))
        val edit = SleepSession("s-noop", start, b, 0.1, 45, 99.0, stages, userEdited = true, startTsAdjusted = a)
        val hr = (start until end step 10).map { HrSample("s", it, if (it < a) 52 else 60) }
        val beats = (start until end).map { t -> RrInterval("s", t, 1000 + if (t % 2 == 0L) 10 else -10) }
        val nap = DetectedSleep(end + 4 * 3600, end + 4 * 3600 + 1800, 1.0, emptyList(), 42, 60.0)
        val oracle = listOf(null, 20.0, 60.0, 23.076923076923077, null, null, null, null)
        for (mask in 0 until 8) {
            val rr = if (mask and 1 == 0) beats.filter { it.ts < a } else beats
            val windows = if (mask and 2 == 0) listOf(old) else listOf(old, nap)
            val res = AnalyticsEngine.analyzeDay(day, hr = hr, rr = rr, profile = profile,
                providedSleep = windows, correctedSleep = listOf(edit), deepHrvWindow = mask and 4 != 0)
            val first = res.sleepSessions.first()
            assertEquals(windows.size, res.sleepSessions.size)
            assertEquals(a, first.start)
            assertEquals(b, first.end)
            assertEquals(1.0, first.efficiency, 0.0)
            assertEquals(60, first.restingHR)
            assertEquals(if (mask and 1 == 0) null else 20.0, first.avgHRV)
            assertEquals(60, res.daily.restingHr)
            assertEquals(360.0, res.daily.totalSleepMin!!, 0.001)
            val expected = oracle[mask]
            if (expected == null) assertNull(res.daily.avgHrv)
            else assertEquals(expected, res.daily.avgHrv!!, 1e-10)
        }
    }

    @Test fun movedWakeRemovesOldTwinWithoutInventingMissingHeartData() {
        val midnight = 1_767_225_600L
        val start = midnight - 8 * 3600
        val old = DetectedSleep(start, midnight + 3600, 1.0, emptyList(), 43, 80.0)
        val edit = SleepSession("s-noop", start, midnight - 60, 1.0, 43, 80.0,
            userEdited = true, startTsAdjusted = start)
        val before = AnalyticsEngine.analyzeDay("2025-12-31", profile = profile,
            providedSleep = listOf(old), correctedSleep = listOf(edit))
        val after = AnalyticsEngine.analyzeDay("2026-01-01", profile = profile,
            providedSleep = listOf(old), correctedSleep = listOf(edit))
        assertEquals(1, before.sleepSessions.size)
        assertNull(before.daily.restingHr)
        assertNull(before.daily.avgHrv)
        assertTrue(after.sleepSessions.isEmpty())
        assertNull(after.daily.restingHr)
        assertNull(after.daily.avgHrv)
    }
}
