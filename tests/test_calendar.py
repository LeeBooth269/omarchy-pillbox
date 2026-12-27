# Run with: python3 tests/test_calendar.py
import os
import sys
import unittest
from datetime import datetime, timezone

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import next_event as cal

NOW = datetime(2026, 12, 26, 12, 0, tzinfo=timezone.utc)


def ics(*lines):
    return "\r\n".join(["BEGIN:VCALENDAR", "BEGIN:VEVENT", *lines, "END:VEVENT", "END:VCALENDAR"])


def start(*lines):
    found = cal.soonest([ics(*lines)], NOW)
    return found and datetime.fromtimestamp(found["start"], timezone.utc).strftime("%m-%d %H:%M")


class Calendar(unittest.TestCase):
    def test_single(self):
        self.assertEqual(start("DTSTART:20261227T150000Z", "SUMMARY:Dentist"), "12-27 15:00")
        self.assertEqual(start("DTSTART:20261201T150000Z"), {})

    def test_zone(self):
        self.assertEqual(start("DTSTART;TZID=America/New_York:20261227T100000"), "12-27 15:00")

    def test_weekly_with_exception_and_alarm(self):
        lines = ["DTSTART:20261207T090000Z", "RRULE:FREQ=WEEKLY;BYDAY=MO,TH", "EXDATE:20261228T090000Z",
                 "BEGIN:VALARM", "SUMMARY:alarm", "END:VALARM"]
        self.assertEqual(start(*lines), "12-31 09:00")

    def test_count_used_up(self):
        self.assertEqual(start("DTSTART:20261201T090000Z", "RRULE:FREQ=DAILY;COUNT=3"), {})

    def test_cancelled_and_junk(self):
        self.assertEqual(start("DTSTART:20261227T150000Z", "STATUS:CANCELLED"), {})
        self.assertEqual(cal.soonest(["not a calendar"], NOW), {})

    def test_range(self):
        lo = datetime(2026, 12, 1, tzinfo=timezone.utc)
        hi = datetime(2027, 1, 1, tzinfo=timezone.utc)
        weekly = ics("DTSTART:20261207T090000Z", "RRULE:FREQ=WEEKLY;BYDAY=MO", "EXDATE:20261221T090000Z", "SUMMARY:Standup")
        found = cal.between([weekly, ics("DTSTART:20270105T090000Z", "SUMMARY:Later"), ics("DTSTART:20261215T000000Z", "SUMMARY:x")], lo, hi)
        days = [datetime.fromtimestamp(e["start"], timezone.utc).strftime("%d") for e in found]
        self.assertEqual(days, ["07", "14", "15", "28"])
        self.assertEqual(found[0]["title"], "Standup")
        self.assertEqual(cal.between(["junk"], lo, hi), [])

    def test_range_all_day_and_count(self):
        lo = datetime(2026, 12, 10, tzinfo=timezone.utc)
        hi = datetime(2026, 12, 20, tzinfo=timezone.utc)
        found = cal.between([ics("DTSTART;VALUE=DATE:20261212", "SUMMARY:Day off"), ics("DTSTART:20261201T090000Z", "RRULE:FREQ=DAILY;COUNT=3")], lo, hi)
        self.assertEqual([e["title"] for e in found], ["Day off"])


if __name__ == "__main__":
    unittest.main()
