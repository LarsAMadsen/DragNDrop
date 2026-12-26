# Calendar control add-in

AL owns the calendar, tasks, availability rules, validation, and audit records. The browser-native control add-in receives a versioned JSON snapshot and sends JSON action payloads back through the `CalendarAction` event.

On opening, the calendar uses its `Default View` setting (Day, Week, or Month) and the system's current date, rather than the Business Central Work Date.

## JSON event contract (v1)

- Request: `{"action":"navigate","view":"Week","startDate":"YYYY-MM-DD","endDate":"YYYY-MM-DD"}`.
- Task create/update includes `description`, `startDate`, `startTime`, `endDate`, `endTime`, `allDay`, `priority` (`Low`, `Normal`, `High`, `Urgent`), `allowOverlap`, `recurrenceType` (`None`, `Daily`, `Weekly`, `Monthly`), `recurrenceInterval`, `recurrenceUntil`, and `timeZoneId`.
- Task-specific requests include `entryNo`; recurring occurrence changes include `occurrenceDate` and use `updateOccurrence` or `cancelOccurrence`.
- Snapshot contains `version`, `calendarNo`, current view/range, calendar presentation settings, expanded task occurrences, and expanded availability intervals.

All external JSON values must be parsed and validated by AL. The UI is not a security or business-rule boundary.

## Installed sample data

On installation in each company, the install codeunits create a `DEFAULT` calendar with a Monday-to-Friday availability schedule and sample tasks for the current week. The sample tasks include an all-day task, a weekly recurring task, and timed tasks with different priorities. Existing calendars, availability entries for those weekdays, and sample tasks with the same descriptions are left unchanged.

## Calendar role center

The `Calendar User` profile opens the Calendar Role Center. Its cue tiles drill down to all, today's, upcoming, or recurring calendar tasks. The navigation also links to calendars and audit history; availability is managed from a calendar card.
