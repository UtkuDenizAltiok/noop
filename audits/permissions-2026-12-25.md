# Permission and outdoor workout review

25 December 2026 · iPhone 443 and Mac 200. [Source](https://github.com/UtkuDenizAltiok/noop/commit/a1b60c4a3).

## What the wearer can expect

| Action | Notifications or location |
| --- | --- |
| Continue through setup | Moves forward without asking for notifications. A separate button opens the system choice if unanswered. |
| Open the app, reconnect, or re-arm an existing alarm | Uses permission already granted for the iPhone backup. These actions cannot ask for it. |
| Enable alerts or edit an enabled alarm | The system can ask about notifications. The strap alarm and the phone notification have separate delivery paths. |
| Start or resume a distance workout | May ask for location to record a route. Declining still permits the workout to record heart rate and effort. |
| Reopen an active route | Already authorized tracking can resume. There is no new permission request. |
| Reopen a paused route | The route stays paused. No location manager is created until Resume. |
| Run hosted Mac tests | A test scene skips normal app startup. Workout tests use synthetic positions and a separate store. The collector test runs without a Bluetooth central. |

Apple recommends [asking for notification permission in context](https://developer.apple.com/documentation/usernotifications/asking-permission-to-use-notifications)
and [requesting location for the activity that needs it](https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services).
The [timestamp on a location](https://developer.apple.com/documentation/corelocation/cllocationmanager/location) matters because a reported position can be old.
NOOP checks it before deciding whether a new point can be joined to a saved route.

## Reproduced without live services

With an injected client, four workout tests failed before the repair. A restored paused workout could
start the location client and ask for access. Active restoration could also ask without a new action.
Resuming after End could restart updates. Short routes could be lost during a pause, before the next
25-point save. An older first fix could discard the saved beginning of a route.

The new cases cover granted, unanswered and denied permission, interrupted routes, pause, resume,
stop and stale or duplicate positions. Pausing writes only outstanding points. Restoration reads the
saved route without clearing and rewriting it. A synthetic two-point route stays approximately 22 m
long when older and duplicate samples are interleaved. The speed and accuracy limits remain unchanged.
There was no change to physical strap commands, scoring methods or the Android application.

- [Workout tests](https://github.com/UtkuDenizAltiok/noop/blob/a1b60c4a3/StrandTests/WorkoutPermissionTests.swift) exercise the recorder and the hosted test launch.
- [Notification tests](https://github.com/UtkuDenizAltiok/noop/blob/a1b60c4a3/StrandTests/NotificationPermissionTests.swift) check SwiftUI wiring in source. Both checks failed before the change.
- The permission content was rendered with three simulated system states at narrow and wider widths
  on macOS, outside the scrolling container. The system prompt and a physical route were not exercised.
- All four strings in the packaged apps matched the source in English and nine translations.
  Both Release executables were checked for the absence of the hosted test switch and test fixtures.
- A separate build verification check covers partial output, a failed suite, an interrupted command
  and a nonzero runner exit after a success message. The earlier script accepted all four. The revised
  script rejected each and accepted the successful control.

## Checks for this release

The Swift suites passed 646 storage tests, 2,187 analytics tests, 326 import tests and 2,515 Mac app tests.
All 127 tests of the cross-platform rules passed. The full verification run therefore had 5,801 passes.
Two optional Xiaomi checks lacked an export and the Apple archive protection check requires iOS.
Four more synthetic cleanup tests cover a preview, preservation of unrelated files, mismatched workspaces,
links and busy build tools.

## Limits

These tests establish behavior for given inputs. They cannot establish real GPS accuracy, actual delivery
of a notification or a connection to a particular band. A one-off timeout of an Apple simulator service
is insufficient to attribute a crash to application code. If a widget issue repeats, check the process,
launch environment, termination reason and stack before changing the widget. See
[Apple's watchdog guidance](https://developer.apple.com/documentation/xcode/addressing-watchdog-terminations).
