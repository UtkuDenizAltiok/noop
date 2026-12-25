package com.noop.data

import java.lang.reflect.Proxy
import java.sql.DriverManager
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Test

class RecentBatteryTest {
    @Test fun estimatorRetainsNewestUsableChargeInADenseWindow() = runBlocking {
        DriverManager.getConnection("jdbc:sqlite::memory:").use { db ->
            db.createStatement().use { sql ->
                sql.execute("CREATE TABLE battery(deviceId TEXT, ts INTEGER, soc REAL, PRIMARY KEY(deviceId,ts))")
                sql.execute("""WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i < 2010)
                    INSERT INTO battery SELECT 'dev1', i*480, 16 FROM n""")
                sql.execute("""INSERT INTO battery VALUES ('dev1', 2011*480, 99), ('dev1', 2012*480, 92),
                    ('dev1', 2013*480, 91.5), ('dev1', 2014*480, NULL), ('dev1', 2015*480, 101),
                    ('dev1', 2016*480, -1), ('dev1', 2017*480, 0), ('other', 2014*480, 2)""")
            }
            val dao = Proxy.newProxyInstance(WhoopDao::class.java.classLoader, arrayOf(WhoopDao::class.java)) { _, method, args ->
                check(method.name == "recentBatteryLevels")
                db.prepareStatement(RECENT_BATTERY_SQL).use { stmt ->
                    stmt.setString(1, args[0] as String)
                    stmt.setLong(2, args[1] as Long)
                    stmt.setLong(3, args[2] as Long)
                    stmt.setInt(4, args[3] as Int)
                    stmt.executeQuery().use { result ->
                        buildList {
                            while (result.next()) add(BatterySample(
                                result.getString(1), result.getLong(2), result.getDouble(3),
                            ))
                        }
                    }
                }
            } as WhoopDao
            val repo = WhoopRepository(dao)
            val levels = repo.recentBatteryLevels("dev1", 0, 2016L * 480, 2_000)
            assertEquals(2_000, levels.size)
            assertEquals(listOf(99.0, 92.0, 91.5), levels.takeLast(3).map { it.soc })
            val zero = repo.recentBatteryLevels("dev1", 2013L * 480, 2017L * 480, 1)
            assertEquals(0.0, zero.single().soc!!, 0.0)
        }
    }
}
