package com.noop.update

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * "Check for updates": a single call to the project's PUBLIC releases API (GitHub) that reads the latest
 * version and compares it to the installed one. Nothing about the user is sent, and it never installs
 * anything.
 *
 * TWO callers share this, and the distinction matters to anyone auditing what the app does on its own:
 *  - the Settings button, which runs only when tapped;
 *  - [UpdateWatch], the #1659 daily check, which runs at most once a day after onboarding and the Terms
 *    gate. It is ON by default and switching it off in Settings stops the request entirely.
 *
 * This header previously said the read happened ONLY on a tap. That stopped being true the moment the
 * automatic caller was added, and a false claim here is worse than none: it is the file someone opens to
 * answer "does this app poll?". Documented for real in docs/PRIVACY_SECURITY.md §1.1c.
 *
 * (Android already holds INTERNET for the opt-in AI Coach, so this adds no new capability.)
 */
object UpdateCheck {

    private const val ENDPOINT = "https://api.github.com/repos/UtkuDenizAltiok/noop/releases/tags/testing-latest"

    internal const val PAGE = "https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest"

    val installedVersion: String
        get() = com.noop.BuildConfig.VERSION_NAME.substringBefore("-") + " (" + com.noop.BuildConfig.VERSION_CODE + ")"

    internal fun release(json: JSONObject, currentVersion: String, debug: Boolean): Result {
        if (json.optString("tag_name") != "testing-latest" || json.optString("html_url") != PAGE ||
            json.opt("draft") != false) return Result.Failed
        val body = json.optString("body")
        val header = body.substringBefore("\n").trim().split(" ")
        if (header.size != 11 || header[0] != "NOOP" || header[2] != "·" || header[3] != "iPhone" ||
            header[5] != "·" || header[6] != "macOS" || header[8] != "·" || header[9] != "Android") return Result.Failed
        val version = header[1]
        val parts = version.split(".")
        val builds = listOf(header[4], header[7], header[10])
        if (parts.size != 3 || (parts + builds).any { it.length !in 1..9 || !it.all { c -> c in '0'..'9' } } ||
            builds.any { it.toInt() <= 0 }) return Result.Failed
        val prefix = if (debug) "NOOP-android-debug-v" else "NOOP-android-v"
        val file = prefix + version + ".apk"
        val assets = json.optJSONArray("assets") ?: return Result.Failed
        if ((0 until assets.length()).none { i ->
                val asset = assets.optJSONObject(i)
                asset?.optString("name") == file && asset.optString("state") == "uploaded" && asset.optLong("size") > 0
            }) return Result.Failed
        val latest = version + " (" + builds[2] + ")"
        return if (isNewer(latest, currentVersion)) {
            Result.Available(latest, PAGE, cleanNotes(body.substringAfter("\n", "")))
        } else Result.UpToDate(latest)
    }

    sealed interface Result {
        data class UpToDate(val version: String) : Result
        data class Available(val version: String, val url: String, val notes: String) : Result
        object Failed : Result
    }

    /** Fetch the latest release and classify it against [currentVersion]. Never throws — any error
     *  (offline, rate-limited, malformed) resolves to [Result.Failed] so the caller shows a calm
     *  "try again" rather than crashing. */
    suspend fun check(currentVersion: String): Result = withContext(Dispatchers.IO) {
        runCatching {
            val conn = (URL(ENDPOINT).openConnection() as HttpURLConnection).apply {
                connectTimeout = 12_000
                readTimeout = 12_000
                setRequestProperty("Accept", "application/vnd.github+json")
            }
            try {
                if (conn.responseCode != 200) return@runCatching Result.Failed
                val json = JSONObject(conn.inputStream.bufferedReader().use { it.readText() })
                release(json, currentVersion, com.noop.BuildConfig.DEBUG)
            } finally {
                conn.disconnect()
            }
        }.getOrDefault(Result.Failed)
    }

    /**
     * True iff [latest] is a strictly newer version than [current]. Compares dot-separated numeric
     * segments left to right — so `1.40 > 1.39` and `1.9 < 1.10`, both of which a plain string compare
     * gets WRONG. Tolerant of a leading "v" and any non-numeric suffix (e.g. the demo flavour's
     * "1.39-demo", or build metadata). Pure + unit-tested.
     */
    fun isNewer(latest: String, current: String): Boolean {
        val a = segments(latest)
        val b = segments(current)
        for (i in 0 until maxOf(a.size, b.size)) {
            val x = a.getOrElse(i) { 0 }
            val y = b.getOrElse(i) { 0 }
            if (x != y) return x > y
        }
        return false
    }

    private fun segments(s: String): List<Int> =
        s.trim().replace(" (", ".").removePrefix("v").removePrefix("V")
            .takeWhile { it.isDigit() || it == '.' }   // stop at "-demo" / build metadata
            .split(".")
            .mapNotNull { it.toIntOrNull() }

    /** Turn a GitHub release body into a short, readable "what's new" for an inline preview: drop the
     *  "Downloads"/footer boilerplate, strip the heaviest markdown markers, and cap the length. */
    fun cleanNotes(body: String): String {
        var s = body.substringBefore("Downloads")
        for (marker in listOf("**", "## ", "# ")) s = s.replace(marker, "")
        s = s.trim()
        return if (s.length > 700) s.take(700).trim() + "…" else s
    }
}
