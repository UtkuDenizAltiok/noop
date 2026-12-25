package com.noop.ui

import com.noop.data.DailyMetric
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * StressModel.build carry (#543). The Today "Stress" metric derives against a 30-day RHR/HRV baseline.
 * Today's own daily row is often vitals-less until the overnight is analyzed (especially right after an
 * app update relaunches and re-runs the analyze pass), and every OTHER Today vital carries last night's
 * value — Stress used to be the one card that didn't, so it dropped to "Calibrating" while the rest showed
 * numbers. These pin the carry: score the newest day that actually has RHR/HRV. Twin of the Swift
 * StressModelCarryTests.
 */
class StressModelTest {

    private fun day(d: String, rhr: Int?, hrv: Double?) =
        DailyMetric(deviceId = "my-whoop", day = d, restingHr = rhr, avgHrv = hrv)

    // 31 days that all carry RHR + HRV: a full 30-day baseline plus one more scorable day.
    private val baseline = (1..30).map { day("2026-06-%02d".format(it), rhr = 55, hrv = 60.0) } +
        day("2026-07-01", rhr = 55, hrv = 60.0)

    @Test
    fun vitalsLessTodayCarriesInsteadOfCalibrating() {
        // Control: today HAS vitals -> builds (unchanged behaviour).
        assertNotNull(StressModel.build(baseline + day("2026-07-02", rhr = 58, hrv = 45.0), emptyMap()))
        // The fix: today has NO RHR/HRV yet (the post-update window) but a prior day does -> carries, not null.
        assertNotNull(
            "a vitals-less today must carry the last day with RHR/HRV, not calibrate",
            StressModel.build(baseline + day("2026-07-02", rhr = null, hrv = null), emptyMap()),
        )
    }

    @Test
    fun invalidStoredValuesAndMissingVitalsCannotInventAStressBand() {
        val d = "2026-07-02"
        val bad = day(d, 0, Double.NaN)
        for (v in listOf(Double.NaN, Double.POSITIVE_INFINITY, Double.NEGATIVE_INFINITY, -1.0, 3.01)) {
            assertNull(StressModel.build(listOf(bad), mapOf(d to v)))
        }
        val prior = day("2026-07-01", 0, -1.0)
        assertNull(StressModel.build(listOf(prior, day(d, 62, 51.0)), emptyMap()))
        for (v in listOf(0.0, 3.0)) {
            val model = requireNotNull(StressModel.build(listOf(bad), mapOf(d to v)))
            assertEquals(v, model.score, 0.0)
            assertNull(model.rhrToday)
            assertNull(model.hrvToday)
        }
    }

    @Test
    fun invalidRowDoesNotReplaceRealStressOrDistortItsBaseline() {
        val latest = day("2026-07-02", 62, 51.0)
        val rows = listOf(day("2026-06-29", 53, 66.0), day("2026-06-30", 59, 58.0))
        val expected = requireNotNull(StressModel.build(rows + latest, emptyMap()))
        val actual = requireNotNull(StressModel.build(rows + listOf(
            day("2026-07-01", -1, Double.POSITIVE_INFINITY), latest, day("2026-07-03", 0, 0.0),
        ), mapOf("2026-07-03" to 90.0)))
        assertEquals(expected.score, actual.score, 1e-12)
        assertEquals(expected.fullTrend.size, actual.fullTrend.size)
        assertEquals(6.0, actual.rhrDelta!!, 0.0)
        assertEquals(-11.0, actual.hrvDelta!!, 0.0)
    }

    @Test
    fun noVitalsAnywhereStillCalibrates() {
        // Genuine cold start: no day has RHR/HRV and nothing stored -> honestly calibrating (null).
        val days = (1..5).map { day("2026-07-0$it", rhr = null, hrv = null) }
        assertNull(StressModel.build(days, emptyMap()))
    }

    @Test
    fun storedStressOnLatestVitalsLessDayIsUsedNotSkipped() {
        // An imported latest day carries a STORED stress value but no RHR/HRV (e.g. a Xiaomi / Garmin /
        // WHOOP export). The original gate honoured it; the carry must NOT skip it back to an older vitals
        // day. The stored 2.5 must win over any derived carry.
        val days = baseline + day("2026-07-02", rhr = null, hrv = null)
        val model = StressModel.build(days, mapOf("2026-07-02" to 2.5))
        assertNotNull(model)
        assertEquals("the latest day's stored stress must win over a carry", 2.5, model!!.score, 0.001)
    }
}
