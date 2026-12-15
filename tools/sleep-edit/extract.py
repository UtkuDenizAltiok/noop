"""Compile the production edit and Charge methods in isolation without loading a real user profile."""
from pathlib import Path
import re

source = Path("Strand/Data/IntelligenceEngine.swift").read_text()


def method(name):
    # Match the entire member through its closing brace at member indentation. Fail on any ambiguity.
    matches = re.findall(r"^    (?:private )?(?:static )?func " + re.escape(name) + r".*?^    }$",
                         source, re.MULTILINE | re.DOTALL)
    if len(matches) != 1:
        raise SystemExit(f"Review probe after engine change: {name}")
    return matches[0].replace("private func ", "func ", 1)


print("""import Foundation
import StrandAnalytics
import WhoopStore

// Fixed context in both arms. Never read or change user defaults.
enum SleepNeed { static func currentHours() -> Double { 8 } }
enum SleepRegularity { static let consistency: Double? = nil }
struct EngineProbe {""")
for prefix in ("sleepEditedDaily(", "recomputeRecoveryDaily(", "recomputeRecovery(", "recomputeSkinTempDev("):
    print(method(prefix))
print("}\nextension DailyMetric {")
for prefix in ("with(totalSleepMin ", "with(recovery "):
    print(method(prefix))
print("}")
