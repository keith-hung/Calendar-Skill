---
name: outlook-calendar
description: "Read Outlook calendar events via ICS subscription. Use when user asks about meetings, schedule, calendar, appointments, or availability."
---

# Outlook Calendar Reader

## Overview

This skill reads calendar events from Outlook via ICS subscription URL.

## When to Use

- User asks about today's meetings or schedule
- User asks about upcoming events
- User wants to check availability
- User asks "What's on my calendar?"

## ICS URL Configuration

**ICS URL**: `<YOUR_ICS_URL_HERE>`

> ⚠️ **Setup Required**: Replace `<YOUR_ICS_URL_HERE>` above with your actual ICS URL.
>
> **How to get your ICS URL:**
> 1. Open [Outlook Web](https://outlook.office365.com)
> 2. Go to Calendar → Settings (gear icon) → View all Outlook settings
> 3. Calendar → Shared calendars → Publish a calendar
> 4. Select calendar and permissions → Publish → Copy ICS link

## Execution Steps

1. **Read Config**: Get ICS URL from the configuration section above
   - If still showing placeholder, guide user to complete the setup
2. **Fetch ICS**: Use WebFetch to retrieve the ICS URL
3. **Parse Events**: Extract VEVENT blocks from the ICS content
4. **Identify Event Types**:
   - Has `RRULE` line → Recurring event (needs expansion)
   - No `RRULE` line → Single event (use DTSTART directly)
5. **Extract Fields** for each event:
   - `SUMMARY` → Event title
   - `DTSTART` → Start time (convert from UTC if needed, Taiwan timezone is UTC+8)
   - `DTEND` → End time
   - `RRULE` → Recurrence rule (if present)
   - `LOCATION` → Location (if present)
   - `DESCRIPTION` → Description (if present)
   - `STATUS` → Status (CONFIRMED, TENTATIVE, CANCELLED)
6. **Expand Recurring Events**: Use Python to expand RRULE (see below)
7. **Filter**: Based on user's request (today, this week, specific date)
8. **Format Output**: Present as a readable table

## Recurring Events (RRULE) Handling

### Identify Recurring Events

A VEVENT with `RRULE` is a recurring event:

```
BEGIN:VEVENT
DTSTART:20250103T020000Z
RRULE:FREQ=WEEKLY;INTERVAL=2;BYDAY=FR   ← This line = recurring
SUMMARY:Biweekly Meeting
END:VEVENT
```

### Common RRULE Parameters

| Parameter | Meaning | Example |
|-----------|---------|---------|
| `FREQ` | Frequency | DAILY, WEEKLY, MONTHLY, YEARLY |
| `INTERVAL` | Every N periods | 2 = every 2 weeks |
| `BYDAY` | Day of week | MO, TU, WE, TH, FR, SA, SU |
| `UNTIL` | End date | 20251231T235959Z |
| `COUNT` | Total occurrences | 10 |

### Expand RRULE with Python

Use inline Python with `dateutil` (pre-installed on macOS) to expand recurring events:

```bash
python3 -c "
from dateutil.rrule import rrulestr
from dateutil.parser import parse
from datetime import datetime, timedelta

# Input: DTSTART and RRULE from ICS
dtstart = parse('20250103T100000')
rrule_str = 'RRULE:FREQ=WEEKLY;INTERVAL=2;BYDAY=FR'
event_duration = timedelta(hours=2)  # from DTEND - DTSTART

# Query range (e.g., December 2025)
range_start = datetime(2025, 12, 1)
range_end = datetime(2025, 12, 31, 23, 59, 59)

# Expand
rule = rrulestr(rrule_str, dtstart=dtstart)
for dt in rule.between(range_start, range_end, inc=True):
    end = dt + event_duration
    print(f'{dt.strftime(\"%Y-%m-%d %H:%M\")}-{end.strftime(\"%H:%M\")}')
"
```

### Processing Flow

```
Fetch ICS
    ↓
Split into VEVENTs
    ↓
┌─────────────────────────────────┐
│ For each VEVENT:                │
│  ├─ Has RRULE? → Expand to range│
│  └─ No RRULE?  → Use as-is      │
└─────────────────────────────────┘
    ↓
Merge all events
    ↓
Sort by datetime
    ↓
Output table
```

## Date/Time Handling

- ICS uses format: `YYYYMMDDTHHMMSSZ` (UTC) or `YYYYMMDD` (all-day)
- Always convert to Taiwan timezone (UTC+8) for display
- Use `date` command to get current date if needed

## Output Format

Present results as a table:

| Time | Event | Location |
|------|-------|----------|
| 09:00-10:00 | Weekly Standup | Meeting Room A |
| 14:00-15:00 | 1:1 with Manager | Teams |

## Example Queries

- "What meetings do I have today?"
- "Show my calendar for this week"
- "Am I free tomorrow afternoon?"
- "What's on my schedule for 12/5?"

## Error Handling

- If ICS URL shows placeholder: Guide user to edit this file and configure their ICS URL
- If WebFetch fails: Check if ICS URL is valid and accessible
- If no events found: Confirm the date range and calendar permissions
- If parsing fails: ICS format may be non-standard, report the raw content
