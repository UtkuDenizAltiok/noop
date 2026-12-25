package com.noop.ui

import com.noop.data.DASHBOARD_SOURCES_SQL
import com.noop.data.DASHBOARD_METRICS_SQL
import com.noop.data.DASHBOARD_JOIN_SQL
import com.noop.data.DASHBOARD_LATEST_SQL
import com.noop.data.DASHBOARD_STRESS_SQL
import com.noop.data.DailyMetric
import com.noop.data.MetricSeriesRow
import java.sql.DriverManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.flow.take
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

private const val DASHBOARD_READINGS_SQL = DASHBOARD_SOURCES_SQL + DASHBOARD_METRICS_SQL +
    DASHBOARD_JOIN_SQL + DASHBOARD_LATEST_SQL + DASHBOARD_STRESS_SQL

class DashboardReadingsTest {
    private val date = "2026-07-02"
    private val days = listOf(DailyMetric(deviceId = "my-whoop", day = date))
    private fun row(source: String, key: String, value: Double) = MetricSeriesRow(source, date, key, value)

    @Test fun seriesOnlyUpdatesAndStrapChangesReplaceTheCardsWithoutChangingDays() = runBlocking {
        val devices = MutableStateFlow("A")
        val first = MutableStateFlow(listOf(row("A", "stress", 1.0)))
        val second = MutableStateFlow(listOf(row("B", "stress", 3.0)))
        var reads = 0
        val observed = withTimeout(5000) {
            observeDashboardReadings(devices, { flowOf(days) }) { id, from, to ->
                assertEquals(date, from)
                assertEquals(date, to)
                reads++
                if (id == "A") first else second
            }.onEach {
                when (it.stress?.score) {
                    1.0 -> first.value = listOf(row("A", "stress", 2.0), row("A-noop", "vitality", 77.0))
                    2.0 -> devices.value = "B"
                    3.0 -> {
                        first.value = listOf(row("A", "stress", 0.5))
                        second.value = emptyList()
                    }
                }
            }.take(4).toList()
        }
        assertEquals(2, reads)
        assertEquals(listOf("A", "A", "B", "B"), observed.map { it.source })
        assertEquals(listOf(1.0, 2.0, 3.0, null), observed.map { it.stress?.score })
        assertEquals(listOf(null, 77.0, null, null), observed.map { it.vitality })
    }

    @Test fun oneIndexedReadKeepsScopeWindowAndSourcePriority() {
        DriverManager.getConnection("jdbc:sqlite::memory:").use { db ->
            db.createStatement().use { s ->
                s.execute("CREATE TABLE metricSeries(deviceId TEXT, day TEXT, key TEXT, value REAL, PRIMARY KEY(deviceId,day,key))")
                s.execute("CREATE INDEX seriesScope ON metricSeries(deviceId,key,day)")
                s.execute("""INSERT INTO metricSeries VALUES
                    ('A', '$date', 'stress', 1.0), ('B', '$date', 'stress', 3.0),
                    ('my-whoop', '$date', 'stress', 2.0), ('A', '2020-07-01', 'stress', 0.5),
                    ('A-noop', '$date', 'fitness_age', 32), ('A-noop', '2020-01-01', 'fitness_age', 20),
                    ('my-whoop-noop', '$date', 'fitness_age', 35), ('B-noop', '$date', 'fitness_age', 41),
                    ('my-whoop-noop', '$date', 'vo2max_est', 51), ('A-noop', '2026-06-30', 'vo2max_est', 47),
                    ('A', '2026-07-04', 'fitness_age', 96), ('A', '$date', 'vitality', 71),
                    ('my-whoop', '$date', 'vitality', 54), ('A-noop', '$date', 'vitality', 61)
                """)
            }
            fun query(active: String): List<MetricSeriesRow> =
                db.prepareStatement(DASHBOARD_READINGS_SQL).use { stmt ->
                    stmt.setString(1, active)
                    stmt.setString(2, date)
                    stmt.setString(3, date)
                    stmt.setString(4, date)
                    stmt.executeQuery().use { result ->
                        buildList {
                            while (result.next()) add(MetricSeriesRow(
                                result.getString(1), result.getString(2), result.getString(3), result.getDouble(4),
                            ))
                        }
                    }
                }

            val rows = query("A")
            assertEquals(9, rows.size)
            val snapshot = DashboardReadings.resolve("A", days, rows.reversed())
            assertEquals(1.0, snapshot.stress!!.score, 0.0)
            assertEquals(32.0, snapshot.fitnessAge!!, 0.0)
            assertEquals(51.0, snapshot.vo2max!!, 0.0)
            assertEquals(71.0, snapshot.vitality!!, 0.0)
            assertEquals(4, query("my-whoop").size)
            val fallback = DashboardReadings.resolve("C", days, query("C"))
            assertEquals(2.0, fallback.stress!!.score, 0.0)
            assertEquals(35.0, fallback.fitnessAge!!, 0.0)
            db.createStatement().use { s ->
                val plan = s.executeQuery("EXPLAIN QUERY PLAN $DASHBOARD_READINGS_SQL").use { result ->
                    buildList { while (result.next()) add(result.getString(4)) }
                }
                assertTrue(plan.toString(), plan.any { it.contains("seriesScope") })
                assertFalse(plan.toString(), plan.any { Regex("""^SCAN (m|d|metricSeries)\b""").containsMatchIn(it) })
            }
        }
    }
}
