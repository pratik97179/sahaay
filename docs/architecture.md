# Sahaay — Architecture

## Purpose

This document defines architectural constraints for Sahaay.

Before changing or extending the architecture, inspect the existing repository and follow sound established patterns unless there is a concrete reason to change them.

## Architectural goals

- Keep the application local-first, reliable, and testable.
- Separate product behavior from Flutter widgets, platform APIs, and persistence details.
- Keep feature-specific logic owned by its feature.
- Isolate cross-cutting capabilities behind narrow contracts.
- Avoid unnecessary layers, abstractions, and dependencies.

## Logical layers

Use these logical boundaries where they provide value. Do not create empty folders or boilerplate solely to match this list.

### Presentation

Owns screens, widgets, navigation integration, and presentation state.

- Renders application state and forwards user actions.
- Must not own persistence, recurrence calculations, or notification scheduling rules.
- Must not depend directly on concrete infrastructure implementations.

### Application

Owns use cases and workflows that coordinate domain behavior and infrastructure contracts.

- Coordinates operations such as creating a medicine with reminders or updating a reminder.
- Defines application-level orchestration and error handling.
- Must not contain widget-specific behavior.

### Domain

Owns product concepts, invariants, and deterministic business rules.

- Models medicines, reminders, and recurrence schedules.
- Enforces rules such as reminder ownership and independent reminder configuration.
- Contains no Flutter, platform, database, or notification-plugin dependencies.
- Keeps recurrence and date calculations deterministic and independently testable.

### Infrastructure

Implements persistence, notification delivery, photo storage, and platform-specific integrations.

- Implements contracts owned by the appropriate inner layer.
- Keeps plugin and platform details behind narrow adapters.
- Does not decide product behavior or bypass domain invariants.

## Feature boundaries

Organize code around product capabilities rather than placing all files of the same technical type in one global directory.

Potential feature ownership includes:

- Medicines: medicine details, photo reference, and medicine lifecycle.
- Reminders: reminder configuration, independent management, and recurrence behavior.
- Prints: the person's own record that a reminder's dose was taken on a day, and the Today and History views that read them.
- Notifications: platform delivery and notification interaction integration.
- Garden: each day's flower, kept from the reminders and prints; the garden screen that shows a month, and the gardens of earlier months.

Treat these as starting boundaries, not mandatory packages. Adjust them to the repository and actual use cases.

A feature must not reach into another feature's internal implementation. When coordination is needed, use an application workflow or an explicit contract.

## Cross-cutting capabilities

Cross-cutting code may include persistence coordination, notification scheduling coordination, logging, and shared error handling.

- Keep each capability focused and give it a clear owner.
- Do not use a global service locator as a substitute for explicit dependencies.
- Avoid a shared “common” module that becomes a home for unrelated logic.
- Share code only when the behavior and ownership are genuinely shared.

## Contracts and dependencies

- Define contracts at boundaries where they enable isolation, substitution, or meaningful testing.
- Do not create an interface for every class.
- Keep dependency direction inward: presentation → application → domain.
- Infrastructure may depend on inner-layer contracts and implement them; inner layers must not depend on infrastructure.
- Compose concrete implementations at the application's composition boundary.
- Make dependencies explicit and avoid hidden global state.

## Navigation

Navigation is a cross-cutting module in `lib/core/navigation/` (ADR 0002). Its rules are built so that several people can add screens at once without editing the same file, and so that a mistake fails at launch or at the check, not on some later tap.

- **One contract.** Widgets move between screens only through `AppNavigator.of(context)`: `open`, `replace`, `reset`, `back` and `overlay`. The contract is small and does not grow when screens are added.
- **Destinations are a feature's navigation contract.** Each screen is a `final class` extending `Destination`, holding only the values it needs, in its feature's `<feature>_destinations.dart`. Another feature opens it by importing that file and nothing else of the feature.
- **Screens are registered next to their feature.** `<feature>_screens.dart` lists a `ScreenRoute` per destination: its path part under its parent, its parent destination type, how its values go into and come out of the location, and the page it builds. Places another feature fills (a medicine's reminders) are parameters of the list, filled by the app.
- **The app composes, once per feature.** `lib/app/app_screens.dart` has one line per feature. Adding a screen never touches it.
- **Checked at launch.** The screen table rejects a duplicate destination, a missing or looping parent, a misplaced `/`, two siblings on one path, a value name used twice, and a destination whose values don't match its placeholders. Fixed paths are ordered before values among siblings automatically.
- **One transition.** Every screen is a page with the theme's screen change (`docs/design-system.md`, Motion). No screen builds its own route or transition. A see-through layer that animates itself, such as the lifted note, uses `AppNavigator.overlay`.
- **Back is one widget.** Every screen's "‹ …" is `BackLink`.
- **Enforced.** `tool/check_navigation.sh` runs with analyze. Outside `lib/core/navigation/` it rejects go_router, Flutter's `Navigator`, page routes, dialog and sheet helpers, destinations outside `*_destinations.dart`, screen routes outside `*_screens.dart`, and one feature importing another's `*_screens.dart`.
- **A screen not built yet** gets its destination, its `ScreenRoute` and an empty page in one small change first. After that, people working on its widgets each edit only their own files.

## Persistence and local data

- All product data remains on-device.
- Keep persistence mapping separate from domain behavior.
- Preserve medicine/reminder ownership and independent reminder configuration.
- Deleting a medicine must remove its associated reminders, their prints, and its photo. Deleting a reminder removes its prints.
- A print is stored only from the person's own action, only for today, and never removed except with its reminder; nothing in the app creates one on its own.
- The garden keeps one row per day: its flower, or none when it had no reminders. Today's row follows every change to the reminders and today's prints; an earlier day's row is written once, when it is first missing, and never changes. Missing days are filled from the day after the last kept day, or from the first of the month when that is later, so the end of a month the app wasn't opened on is kept too. The flower comes from the share of the day's reminders that are printed, leaving out paused ones; the share itself is never stored or shown.
- Handle photo files and database records consistently; avoid leaving orphaned files or references.
- Persist enough schedule information to deterministically reconstruct future notifications.
- Do not add cloud sync, accounts, or backup/restore without a product-scope change.

## Reminder scheduling and notifications

- Treat recurrence calculation as deterministic domain behavior.
- Keep platform notification APIs behind an infrastructure boundary.
- Keep notification scheduling coordination separate from recurrence calculation and presentation.
- Ensure edits, pauses, resumes, and deletions affect only the selected reminder, except when deleting a medicine and its associated data.
- Prevent notifications before a reminder's start date or after its end date.
- Make notification identifiers and rescheduling behavior stable and testable.
- Do not infer that a notification was seen or that a medicine was taken. A dose counts as taken only when the person makes a print.
- Prints never change a reminder's schedule or its notifications.
- A reminder either notifies or rings as an alarm. On Android an alarm uses its own channel: the phone's alarm sound on the alarm volume, repeating until stopped, shown full screen over the lock screen. On iOS 26 and later it is an AlarmKit alarm, scheduled through the app's `sahaay/alarms` channel: it sounds over silent mode and Focus, with the system's alarm screen and stop button; daily and weekly alarms repeat on their weekdays, and others ring once and are scheduled again at the next sync. Before iOS 26 it arrives as a time-sensitive notification. Syncing replaces only pending notifications and alarms, never one already showing or ringing. Stopping an alarm only silences it and syncs again; it never makes a print.

When a selected monthly or yearly date doesn't exist in a month, the reminder fires on that month's last day. The clamping doesn't carry over to later months. This is domain behavior: implement and test it there.

## Testing

- Unit-test domain rules and recurrence calculations without Flutter or platform dependencies.
- Test application workflows using controllable contract implementations.
- Test persistence mapping and repository behavior independently.
- Test notification scheduling through a controllable adapter rather than relying on real notification delivery.
- Cover date boundaries, recurrence edge cases, and independent reminder operations.
- Add widget or integration tests where they verify meaningful user flows or platform integration.

## Technology decisions

Do not select or introduce a state-management library, database, routing package, dependency-injection framework, or notification plugin based only on this document.

First inspect the current project, identify its constraints, and verify current stable Flutter/Dart guidance. Record consequential technology choices and their rationale in a separate architecture decision record when needed.
