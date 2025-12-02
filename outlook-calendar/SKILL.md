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
Split into VEVENTs (BEGIN:VEVENT ... END:VEVENT)
    ↓
┌─────────────────────────────────────────────────┐
│ For each VEVENT:                                │
│  1. Parse DTSTART (use robust regex method)     │
│     └─ If parse fails → Log warning, skip event │
│  2. Parse DTEND                                 │
│  3. Calculate duration (DTEND - DTSTART)        │
│  4. Extract SUMMARY, LOCATION, etc.             │
│  5. Check for RRULE:                            │
│     ├─ Has RRULE → Expand to query date range   │
│     └─ No RRULE → Single event, check if in range│
└─────────────────────────────────────────────────┘
    ↓
Merge all events (single + expanded recurring)
    ↓
Sort by datetime
    ↓
Output table
```

> ⚠️ **Critical**: Do NOT skip entire VEVENT if one field fails. Always try to parse DTSTART and RRULE even if other fields have issues.

## Date/Time Handling

### DTSTART Formats (Critical)

Outlook ICS uses **3 different DTSTART formats**. Must handle all:

| Format | Example | Timezone |
|--------|---------|----------|
| UTC | `DTSTART:20251211T060000Z` | UTC (convert +8) |
| With TZID | `DTSTART;TZID=Taipei Standard Time:20250424T103000` | Local time |
| All-day | `DTSTART;VALUE=DATE:20251225` | Date only |

### Parsing DTSTART (Robust Method)

Use regex to extract datetime, ignoring TZID prefix:

```python
import re
from datetime import datetime, timedelta

def parse_ics_datetime(dt_line):
    """Parse DTSTART/DTEND from ICS, handling all Outlook formats."""
    if not dt_line:
        return None

    # Extract datetime portion using regex
    match = re.search(r'(\d{8}T?\d{0,6}Z?)', dt_line)
    if not match:
        return None

    dt_str = match.group(1)
    try:
        if 'T' in dt_str:
            if dt_str.endswith('Z'):
                # UTC format: convert to Taipei (UTC+8)
                dt = datetime.strptime(dt_str, '%Y%m%dT%H%M%SZ')
                dt = dt + timedelta(hours=8)
            else:
                # Local time (TZID format): use as-is
                dt = datetime.strptime(dt_str, '%Y%m%dT%H%M%S')
        else:
            # All-day event
            dt = datetime.strptime(dt_str, '%Y%m%d')
        return dt
    except ValueError:
        return None
```

### Timezone Rules

- `Z` suffix = UTC → Add 8 hours for Taiwan
- `TZID=Taipei Standard Time` = Already local → Use as-is
- No timezone = Assume local time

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

## Prerequisites Check

### Check dateutil Installation

macOS does **not** include `python-dateutil` by default. Check and install if needed:

```bash
# Check if dateutil is available
python3 -c "from dateutil.rrule import rrulestr; print('OK')" 2>/dev/null || echo "NOT INSTALLED"

# Install if missing
pip3 install python-dateutil
```

### Fallback Without dateutil

If dateutil is unavailable, use manual RRULE expansion (limited support):

```python
# Simple weekly recurrence without dateutil
from datetime import datetime, timedelta

def expand_weekly(dtstart, interval, byday, range_start, range_end):
    """Expand weekly RRULE without dateutil (basic implementation)."""
    day_map = {'MO': 0, 'TU': 1, 'WE': 2, 'TH': 3, 'FR': 4, 'SA': 5, 'SU': 6}
    target_days = [day_map[d] for d in byday.split(',')]

    results = []
    current = range_start
    while current <= range_end:
        if current.weekday() in target_days and current >= dtstart:
            week_diff = (current - dtstart).days // 7
            if week_diff % interval == 0:
                results.append(current)
        current += timedelta(days=1)
    return results
```

## Debugging

### Quick Verification Commands

Before parsing, verify ICS content:

```bash
# Count total VEVENTs
grep -c "BEGIN:VEVENT" calendar.ics

# Count recurring events (has RRULE)
grep -c "RRULE:" calendar.ics

# List all recurring event titles
grep -B10 "RRULE:" calendar.ics | grep "SUMMARY:" | sed 's/SUMMARY://'

# Check DTSTART formats in use
grep "DTSTART" calendar.ics | head -20
```

### Validate Parsing Results

After parsing, compare counts:

| Check | Command | Expected |
|-------|---------|----------|
| Total VEVENTs | `grep -c "BEGIN:VEVENT"` | N |
| With RRULE | `grep -c "RRULE:"` | R |
| Single events | N - R | S |
| Parsed events | (your result) | Should be ≥ N |

If parsed < N, some events were skipped due to parsing errors.

## Error Handling

- If ICS URL shows placeholder: Guide user to edit this file and configure their ICS URL
- If WebFetch fails: Check if ICS URL is valid and accessible
- If no events found: Confirm the date range and calendar permissions
- If parsing fails: ICS format may be non-standard, report the raw content
- If event count mismatch: Check DTSTART format parsing (see Debugging section)
