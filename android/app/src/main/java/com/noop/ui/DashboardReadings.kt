package com.noop.ui

import com.noop.data.DailyMetric
import com.noop.data.MetricSeriesRow
import com.noop.data.WhoopRepository
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map

/** One device-scoped snapshot for Today and Stress. A series-only write can leave
 * the daily rows byte-for-byte unchanged. Never use a hash of those rows as a cache key. */
internal data class DashboardReadings(
    val source: String,
    val stress: StressModel?,
    val fitnessAge: Double?,
    val vo2max: Double?,
    val vitality: Double?,
) {
    companion object {
        fun resolve(source: String, days: List<DailyMetric>, rows: List<MetricSeriesRow>): DashboardReadings {
            val imported = WhoopRepository.importedSourceIdsFor(source)
            val computed = WhoopRepository.computedSourceIdsFor(source)
            val stress = HashMap<String, Double>()
            for (id in imported) {
                for (row in rows) {
                    if (row.deviceId == id && row.key == "stress") stress.putIfAbsent(row.day, row.value)
                }
            }
            fun newest(key: String) = WhoopRepository.latestFromPerSourceLatest((imported + computed).map { id ->
                rows.firstOrNull { it.deviceId == id && it.key == key }
            })?.value
            return DashboardReadings(
                source, StressModel.build(days, stress), newest("fitness_age"), newest("vo2max_est"), newest("vitality"),
            )
        }
    }
}

@OptIn(ExperimentalCoroutinesApi::class)
internal fun observeDashboardReadings(
    devices: Flow<String>,
    daysFor: (String) -> Flow<List<DailyMetric>>,
    rowsFor: (String, String, String) -> Flow<List<MetricSeriesRow>>,
): Flow<DashboardReadings> = devices.distinctUntilChanged().flatMapLatest { source ->
    daysFor(source).distinctUntilChanged().flatMapLatest { days ->
        val first = days.firstOrNull()?.day ?: "9999-12-31"
        val last = days.lastOrNull()?.day ?: "0000-01-01"
        rowsFor(source, first, last)
            .catch { emit(emptyList()) }
            .distinctUntilChanged()
            .map { rows -> DashboardReadings.resolve(source, days, rows) }
    }
}
