import SwiftUI
import StrandDesign
import StrandAnalytics
import WhoopStore

// MARK: - Sleep-debt ledger (#today-hosted-cards)
//
// The Sleep tab's "Sleep-debt ledger" card, extracted into a standalone view so it can ALSO be hosted in
// the Today tab. Both the Sleep tab and the Today host render THIS view from the SAME `SleepModel`, so the
// recency-weighted estimate can never diverge between the two surfaces (the parity contract). The
// card body + its `debtDeltaBars` strip and the debt-only formatting helpers (`debtHeadline` /
// `debtTag` / `debtRead` / `debtBalanceColor` / `debtSigned`) are a verbatim lift of the former
// `SleepView.sleepDebtLedger` (and the helpers only it used); the nap-credited ledger is computed once in
// `SleepModel.build` (the shared builder) and read here — it is NOT recomputed.

/// The "Sleep-debt ledger" card. A recency-weighted estimate across the recent fortnight — the
/// current debt headline, a plain-English read, and a diverging raw per-night delta bar —
/// rendered from the shared [SleepModel]'s `sleepDebtLedger`. (#242)
struct SleepDebtLedgerCard: View {
    let model: SleepModel
    /// Simple mode: the same figures, with an everyday title, advice and labels and a line saying what the
    /// bars are. The full view (Today and Sleep) keeps its own wording.
    var plain = false
    var history: MorningHistory? = nil

    var body: some View {
        let ledger = model.sleepDebtLedger
        let historical = MorningReadout.historicalNight(ledger.nights.last?.day, today: Repository.logicalDayKey(Date()))
        VStack(alignment: .leading, spacing: NoopMetrics.gap) {
            SectionHeader(plain ? "Sleep debt" : "Sleep-debt ledger",
                          overline: historical == nil ? "Last 14 nights" : "History")
            NoopCard(tint: StrandPalette.restColor) {
                if ledger.nightCount == 0 {
                    Text("No nights with sleep data yet. Your ledger fills in as you wear the strap to bed.")
                        .font(StrandFont.subhead)
                        .foregroundStyle(StrandPalette.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else if historical != nil || history != nil {
                    // Keep the readings available, without giving bedtime advice from a past
                    // fortnight or an incomplete history transfer.
                    VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                        if let historical {
                            Text("From \(MorningReadout.recordedDate(historical))")
                                .font(StrandFont.subhead.weight(.semibold))
                        } else {
                            Text("Pending sync").font(StrandFont.subhead.weight(.semibold))
                        }
                        debtDeltaBars(ledger)
                        ChartFooter([
                            ("Balance", debtSigned(ledger.balanceMin)),
                            ("Per-night need", durationText(ledger.needMin)),
                            ("Nights", "\(ledger.nightCount)"),
                        ])
                    }
                    .foregroundStyle(StrandPalette.textPrimary)
                } else {
                    if plain {
                        plainLedger(ledger)
                    } else {
                    VStack(alignment: .leading, spacing: NoopMetrics.space4) {
                        // Headline: net balance (count-up on appear) + the short tag (DEBT / SURPLUS / ON
                        // TARGET). The number ticks from the accumulated magnitude via the same formatter.
                        HStack(alignment: .firstTextBaseline) {
                            CountUpText(
                                value: ledger.magnitudeMin,
                                format: { debtHeadline(forMagnitudeMin: $0, ledger: ledger) },
                                font: StrandFont.number(26),
                                color: debtBalanceColor(ledger)
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            Spacer(minLength: NoopMetrics.space2)
                            Text(debtTag(ledger))
                                .font(StrandFont.captionNumber)
                                .foregroundStyle(debtBalanceColor(ledger))
                        }
                        // Plain-English read.
                        Text(debtRead(ledger))
                            .font(StrandFont.subhead)
                            .foregroundStyle(StrandPalette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        // Raw per-night delta bars (above/below base need), intentionally separate
                        // from the recurrence's current debt estimate.
                        debtDeltaBars(ledger)
                        Divider().overlay(StrandPalette.hairline)
                        ChartFooter([
                            ("Balance", debtSigned(ledger.balanceMin)),
                            ("Per-night need", durationText(ledger.needMin)),
                            ("Nights", "\(ledger.nightCount)"),
                        ])
                    }
                    }
                }
            }
        }
    }

    /// Simple mode's ledger (v6, S10 and W30): the debt in a sentence, advice that fits its size, the
    /// per-night bars with what they mean, and how many nights were counted. The signed "Balance" (the same
    /// debt a second time) and the need (stated by the card above this one) are left to the full view.
    private func plainLedger(_ ledger: SleepDebtLedger) -> some View {
        let advice = SimpleDayPlan.debtAdvice(debtMinutes: ledger.magnitudeMin, isDebt: ledger.isDebt)
        let headline: String
        let detail: String
        switch advice {
        case .caughtUp:
            headline = String(localized: "You're caught up on sleep")
            detail = String(localized: "Over these nights you slept about as much as you needed.")
        case .tonight(let minutes):
            headline = String(localized: "About \(durationText(ledger.magnitudeMin)) behind on sleep")
            detail = String(localized: "Sleep about \(durationText(Double(minutes))) longer tonight to clear it. Sleep you missed on recent nights still counts here, but each older night counts for less.")
        case .severalNights:
            headline = String(localized: "About \(durationText(ledger.magnitudeMin)) behind on sleep")
            detail = String(localized: "That is more than one night can repay. Go to bed about an hour earlier for the next few nights. Sleep you missed on recent nights still counts here, but each older night counts for less.")
        }
        return VStack(alignment: .leading, spacing: NoopMetrics.space4) {
            Text(headline)
                .font(StrandFont.rounded(19))
                .foregroundStyle(debtBalanceColor(ledger))
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            debtDeltaBars(ledger)
            Text("Each bar is one night: up when you slept more than you needed, down when you slept less.")
                .font(StrandFont.caption)
                .foregroundStyle(StrandPalette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Text(ledger.nightCount == 1 ? String(localized: "1 night counted.")
                                        : String(localized: "\(ledger.nightCount) nights counted."))
                .font(StrandFont.caption)
                .foregroundStyle(StrandPalette.textTertiary)
        }
    }

    /// The diverging per-night delta strip: each night a bar from the centre line — up
    /// (accent) for a surplus, down (rose) for a deficit — scaled to the largest |delta|.
    @ViewBuilder
    private func debtDeltaBars(_ ledger: SleepDebtLedger) -> some View {
        let deltas = ledger.nights.map { $0.deltaMin }
        let scale = max(deltas.map { abs($0) }.max() ?? 1, 1)
        GeometryReader { geo in
            let n = max(deltas.count, 1)
            let slot = geo.size.width / CGFloat(n)
            let barW = max(2, slot * 0.6)
            let midY = geo.size.height / 2
            ZStack(alignment: .topLeading) {
                // Centre (zero) line.
                Rectangle()
                    .fill(StrandPalette.hairline)
                    .frame(height: 1)
                    .position(x: geo.size.width / 2, y: midY)
                ForEach(Array(deltas.enumerated()), id: \.offset) { i, d in
                    let frac = CGFloat(abs(d) / scale)
                    let h = max(2, frac * (midY - 2))
                    let x = slot * CGFloat(i) + slot / 2
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(d >= 0 ? StrandPalette.accent : StrandPalette.metricRose)
                        .frame(width: barW, height: h)
                        // Surplus grows upward from the centre, deficit downward.
                        .position(x: x, y: d >= 0 ? midY - h / 2 : midY + h / 2)
                }
            }
        }
        .frame(height: 56)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Per-night sleep balance: \(ledger.nightCount) nights, net \(debtSigned(ledger.balanceMin))")
    }

    // MARK: - Sleep-debt ledger formatting (verbatim lift of the ledger-only SleepView helpers)


    /// The same headline formatter, but for an arbitrary (interpolated) magnitude so `CountUpText` can
    /// render a coherent string on every frame as the number ticks up. The on-target deadband check
    /// uses the LIVE magnitude `m` so the headline crosses from "On target" to "≈…" mid-count exactly
    /// once, matching the final reading. Final-value identical to `debtHeadline(_:)`.
    private func debtHeadline(forMagnitudeMin m: Double, ledger: SleepDebtLedger) -> String {
        if m < SleepDebt.onTargetBandMin { return String(localized: "On target") }
        return "≈\(durationText(m))"
    }

    /// Short tag under/beside the headline: DEBT / ON TARGET.
    private func debtTag(_ ledger: SleepDebtLedger) -> String {
        if ledger.magnitudeMin < SleepDebt.onTargetBandMin { return String(localized: "balanced") }
        return ledger.isDebt ? String(localized: "sleep debt") : String(localized: "balanced")
    }

    /// Plain-English read of the current actionable estimate.
    private func debtRead(_ ledger: SleepDebtLedger) -> String {
        let nights = ledger.nightCount
        let span = nights == 1
            ? String(localized: "the last night")
            : String(localized: "the last \(nights) nights")
        if ledger.magnitudeMin < SleepDebt.onTargetBandMin {
            return String(localized: "You've effectively met your current sleep need across \(span).")
        }
        let mag = durationText(ledger.magnitudeMin)
        if ledger.isDebt {
            return String(localized: "Add about \(mag) to your base sleep target tonight. Meeting that complete sleep need clears the displayed debt; recent shortfalls carry forward at a reduced weight.")
        }
        return String(localized: "You've effectively met your current sleep need across \(span).")
    }

    /// Color the balance by size: balanced → positive green, modest debt → warning,
    /// heavier debt → critical.
    private func debtBalanceColor(_ ledger: SleepDebtLedger) -> Color {
        if ledger.magnitudeMin < SleepDebt.onTargetBandMin || !ledger.isDebt {
            return StrandPalette.statusPositive
        }
        // A debt: amber up to ~3 h accumulated, red beyond.
        return ledger.magnitudeMin < 180 ? StrandPalette.statusWarning : StrandPalette.statusCritical
    }

    /// Signed "+1h 20m" / "−2h 10m" / "0m" balance string.
    private func debtSigned(_ minutes: Double) -> String {
        if abs(minutes) < 1 { return String(localized: "0m") }
        let sign = minutes >= 0 ? "+" : "−"
        return "\(sign)\(durationText(abs(minutes)))"
    }

    /// Minutes → "Xm" / "Yh Zm" (verbatim of `SleepView.durationText`). Kept local to the card so it
    /// renders identically whether hosted in Today or shown in the Sleep tab.
    private func durationText(_ minutes: Double) -> String {
        let m = Swift.max(0, Int(minutes.rounded()))
        if m < 60 { return String(localized: "\(m)m") }
        return String(localized: "\(m / 60)h \(m % 60)m")
    }
}
