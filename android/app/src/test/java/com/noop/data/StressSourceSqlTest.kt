package com.noop.data

import java.sql.DriverManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class StressSourceSqlTest {
    @Test fun lateRowsBehindTheNewestPulseMatchSwiftAndUseIndexRanges() {
        val sql = STRESS_HR_COUNT_SQL + STRESS_HR_LAST_SQL + STRESS_RR_COUNT_SQL +
            STRESS_RR_LAST_SQL + STRESS_MOTION_COUNT_SQL + STRESS_MOTION_LAST_SQL
        DriverManager.getConnection("jdbc:sqlite::memory:").use { db ->
            db.createStatement().use { s ->
                for (name in listOf("hrSample", "rrInterval", "gravitySample")) {
                    s.execute("CREATE TABLE $name(deviceId TEXT NOT NULL, ts INTEGER NOT NULL, value INTEGER)")
                    s.execute("CREATE INDEX ${name}Range ON $name(deviceId, ts)")
                }
                s.execute("INSERT INTO hrSample VALUES('dev1',100,60),('dev1',200,61),('dev1',300,62)")
                s.execute("INSERT INTO rrInterval VALUES('dev1',100,800),('dev1',100,820)")
                fun key() = db.prepareStatement(sql).use { stmt ->
                    listOf("dev1", "alias").joinToString(",") { source ->
                        stmt.setString(1, source)
                        stmt.setInt(2, 100)
                        stmt.setInt(3, 250)
                        stmt.executeQuery().use { rows ->
                            check(rows.next())
                            "$source=" + rows.getString(1)
                        }
                    }
                }
                val start = key()
                assertEquals("dev1=2:200:2:100:0:0,alias=0:0:0:0:0:0", start)
                s.execute("INSERT INTO gravitySample VALUES('dev1',251,1)")
                s.execute("INSERT INTO rrInterval VALUES('other',110,700)")
                assertEquals(start, key())
                s.execute("INSERT INTO gravitySample VALUES('alias',250,1)")
                s.execute("INSERT INTO rrInterval VALUES('alias',220,760)")
                assertEquals("dev1=2:200:2:100:0:0,alias=0:0:1:220:1:250", key())
                s.execute("INSERT INTO gravitySample VALUES('alias',130,1)")
                s.execute("INSERT INTO rrInterval VALUES('alias',170,740)")
                assertEquals("dev1=2:200:2:100:0:0,alias=0:0:2:220:2:250", key())
                val plan = s.executeQuery("EXPLAIN QUERY PLAN $sql").use { rows ->
                    buildList { while (rows.next()) add(rows.getString(4)) }
                }
                for (name in listOf("hrSample", "rrInterval", "gravitySample")) {
                    assertFalse(plan.toString(), plan.any { it.contains("SCAN $name") })
                    assertEquals(plan.toString(), 2, plan.count { it.contains("SEARCH $name") })
                }
            }
        }
    }
}
