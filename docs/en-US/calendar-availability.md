---
title: Availability intervals
permalink: /en-US/calendar-availability.html
related_al_page: 50104, Calendar Availability List (ListPart)
updated: 01. jan. 2027
---

# Availability intervals

Availability intervals are configured in the **Availability Intervals** part of Calendar Setup. Add a row for each weekday and time range you want represented in the calendar.

## Interval fields

- **Description** identifies the interval.
- **Day Of Week** selects the weekday.
- **All Day** marks an all-day interval; otherwise enter **Start Time** and **End Time**.
- **Valid From** is required. **Valid Until** is optional.
- **Recurrence Interval** repeats the weekday interval every specified number of weeks.
- **Available** controls whether the interval is shown as available or unavailable.

An end date can't be earlier than the start date. For a timed interval, the end time must be later than the start time; overnight intervals aren't supported.

The calendar displays availability alongside tasks. Task saves are checked against the configured intervals. See [Calendar Setup](index.html?src=calendar-setup.md&view=article) for the parent calendar settings.
