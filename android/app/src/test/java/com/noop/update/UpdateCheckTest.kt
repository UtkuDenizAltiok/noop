package com.noop.update

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Pins the version comparison that drives "Check for updates". The headline case is the string-compare
 * trap: "1.40" must be NEWER than "1.39" (lexicographically it isn't), and "1.9" must be OLDER than
 * "1.10". Also covers the demo flavour's "-demo" suffix and a leading "v".
 */
class UpdateCheckTest {
    @Test fun rollingBuildsRequireTheProjectPageAndCorrectDownload() {
        val header = "NOOP 13.0.0 · iPhone 445 · macOS 201 · Android 560"
        val file = "NOOP-android-v13.0.0.apk"
        val page = "https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest"
        val asset = org.json.JSONObject().put("name", file).put("state", "uploaded").put("size", 20)
        val data = org.json.JSONObject().put("body", header + "\n\nA small fix\nDownloads\nMore")
            .put("tag_name", "testing-latest").put("html_url", page).put("draft", false)
            .put("assets", org.json.JSONArray().put(asset))
        val current = "13.0.0 (559)"
        val result = UpdateCheck.release(data, current, false)
        assertTrue(result == UpdateCheck.Result.Available("13.0.0 (560)", page, "A small fix"))
        assertTrue(UpdateCheck.release(data, "13.0.0 (560)", false) is UpdateCheck.Result.UpToDate)
        assertTrue(UpdateCheck.release(data, "13.1.0 (1)", false) is UpdateCheck.Result.UpToDate)
        assertTrue(UpdateCheck.release(data, current, true) == UpdateCheck.Result.Failed)
        asset.put("name", "NOOP-android-debug-v13.0.0.apk")
        assertTrue(UpdateCheck.release(data, current, true) == result)
        asset.put("size", 0)
        assertTrue(UpdateCheck.release(data, current, true) == UpdateCheck.Result.Failed)
        asset.put("size", 20)
        data.put("html_url", page + "/elsewhere")
        assertTrue(UpdateCheck.release(data, current, true) == UpdateCheck.Result.Failed)
        data.put("html_url", page).put("body", header.replace("560", "0"))
        assertTrue(UpdateCheck.release(data, current, true) == UpdateCheck.Result.Failed)
    }


    @Test
    fun newer() {
        assertTrue(UpdateCheck.isNewer("1.40", "1.39"))   // the trap: "1.40" < "1.39" as strings
        assertTrue(UpdateCheck.isNewer("1.10", "1.9"))    // and "1.10" < "1.9" as strings
        assertTrue(UpdateCheck.isNewer("2.0", "1.39"))
        assertTrue(UpdateCheck.isNewer("1.39.1", "1.39")) // extra patch segment
        assertTrue(UpdateCheck.isNewer("v1.40", "1.39"))  // tolerant of the tag's "v"
    }

    @Test
    fun notNewer() {
        assertFalse(UpdateCheck.isNewer("1.39", "1.39"))      // equal
        assertFalse(UpdateCheck.isNewer("1.38", "1.39"))      // older
        assertFalse(UpdateCheck.isNewer("1.9", "1.10"))
        assertFalse(UpdateCheck.isNewer("1.39-demo", "1.39")) // demo flavour vs the same release
        assertFalse(UpdateCheck.isNewer("garbage", "1.39"))   // unparseable → not newer (no false alarm)
    }
}
