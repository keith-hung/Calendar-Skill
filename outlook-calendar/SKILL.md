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
4. **Extract Fields** for each event:
   - `SUMMARY` → Event title
   - `DTSTART` → Start time (convert from UTC if needed, Taiwan timezone is UTC+8)
   - `DTEND` → End time
   - `LOCATION` → Location (if present)
   - `DESCRIPTION` → Description (if present)
   - `STATUS` → Status (CONFIRMED, TENTATIVE, CANCELLED)
5. **Filter**: Based on user's request (today, this week, specific date)
6. **Format Output**: Present as a readable table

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
