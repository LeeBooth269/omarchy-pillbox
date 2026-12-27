#!/usr/bin/env python3
"""Print the next event from the calendars listed in the file given as argv[1].

Each line is an https:// .ics address or a local path; # starts a comment.
Output: {"title": str, "start": unix seconds, "allDay": bool} or {}.
With `range <from> <to>` (unix seconds) after the file: a list of every event in that span.
Handles DAILY, WEEKLY (with BYDAY), MONTHLY and YEARLY repeats with INTERVAL,
COUNT, UNTIL and EXDATE. Moved single occurrences and rules such as
"second Tuesday of the month" are not handled.
"""
import json
import os
import re
import sys
import urllib.request
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo

LIMIT = 8 * 1024 * 1024
DAYS = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]


def unfold(text):
    return re.sub(r"\r?\n[ \t]", "", text).splitlines()


def when(params, value):
    """Return (aware datetime, all_day)."""
    local = datetime.now().astimezone().tzinfo
    if len(value) == 8:
        return datetime.strptime(value, "%Y%m%d").replace(tzinfo=local), True
    if value.endswith("Z"):
        return datetime.strptime(value, "%Y%m%dT%H%M%SZ").replace(tzinfo=timezone.utc), False
    zone = local
    found = re.search(r'TZID="?([^;:"]+)', params)
    if found:
        try:
            zone = ZoneInfo(found.group(1))
        except Exception:
            pass
    return datetime.strptime(value, "%Y%m%dT%H%M%S").replace(tzinfo=zone), False


def events(text):
    current = None
    nested = 0
    for line in unfold(text):
        if line == "BEGIN:VEVENT":
            current, nested = {"exdate": []}, 0
        elif current is None:
            continue
        elif line.startswith("BEGIN:"):
            nested += 1
        elif line == "END:VEVENT":
            yield current
            current = None
        elif line.startswith("END:"):
            nested -= 1
        elif not nested and ":" in line:
            head, value = re.match(r'((?:[^:"]|"[^"]*")*):(.*)', line).groups()
            name, _, params = head.partition(";")
            if name == "DTSTART":
                current["start"] = when(params, value)
            elif name == "SUMMARY":
                current["title"] = re.sub(r"\\([,;\\])", r"\1", value).replace("\\n", " ")
            elif name == "RRULE":
                current["rule"] = dict(p.split("=", 1) for p in value.split(";") if "=" in p)
            elif name == "EXDATE":
                current["exdate"] += [when(params, v)[0] for v in value.split(",")]
            elif name == "STATUS":
                current["status"] = value


def add_months(d, months):
    y, m = divmod(d.month - 1 + months, 12)
    try:
        return d.replace(year=d.year + y, month=m + 1)
    except ValueError:  # e.g. the 31st in a month without one
        return None


def occurrences(start, rule):
    if not rule:
        yield start
        return
    freq = rule.get("FREQ")
    step = max(1, int(rule.get("INTERVAL", 1)))
    for n in range(20000):
        if freq == "DAILY":
            yield start + timedelta(days=n * step)
        elif freq == "WEEKLY":
            monday = start - timedelta(days=start.weekday()) + timedelta(weeks=n * step)
            wanted = [DAYS.index(d) for d in rule.get("BYDAY", DAYS[start.weekday()]).split(",") if d in DAYS]
            for day in sorted(wanted):
                d = monday + timedelta(days=day)
                if d >= start:
                    yield d
        elif freq in ("MONTHLY", "YEARLY"):
            d = add_months(start, n * step * (12 if freq == "YEARLY" else 1))
            if d:
                yield d
        else:
            yield start
            return


def next_of(event, now):
    if "start" not in event or event.get("status") == "CANCELLED":
        return None
    start, all_day = event["start"]
    rule = event.get("rule")
    count = int(rule.get("COUNT", 0)) if rule else 0
    until = when("", rule["UNTIL"])[0] if rule and "UNTIL" in rule else None
    for n, d in enumerate(occurrences(start, rule)):
        if (count and n >= count) or (until and d > until):
            break
        if d in event["exdate"]:
            continue
        # An all-day event stays "next" for the whole day.
        if d + (timedelta(days=1) if all_day else timedelta()) > now:
            return d, all_day
    return None


def within(event, lo, hi):
    """Every occurrence of an event that touches [lo, hi), as (start, all_day)."""
    if "start" not in event or event.get("status") == "CANCELLED":
        return []
    start, all_day = event["start"]
    rule = event.get("rule")
    count = int(rule.get("COUNT", 0)) if rule else 0
    until = when("", rule["UNTIL"])[0] if rule and "UNTIL" in rule else None
    found = []
    for n, d in enumerate(occurrences(start, rule)):
        if (count and n >= count) or (until and d > until) or d >= hi or len(found) >= 60:
            break
        if d in event["exdate"]:
            continue
        if d + (timedelta(days=1) if all_day else timedelta()) > lo:
            found.append((d, all_day))
    return found


def between(texts, lo, hi):
    out = []
    for text in texts:
        for event in events(text):
            try:
                for d, all_day in within(event, lo, hi):
                    out.append({"title": event.get("title", "")[:120], "start": int(d.timestamp()), "allDay": all_day})
            except (ValueError, OverflowError):
                continue
    return sorted(out, key=lambda e: e["start"])[:300]


def soonest(texts, now):
    best = None
    for text in texts:
        for event in events(text):
            try:
                found = next_of(event, now)
            except (ValueError, OverflowError):
                continue
            if found and (best is None or found[0] < best[0]):
                best = (found[0], found[1], event.get("title", ""))
    if not best:
        return {}
    return {"title": best[2][:120], "start": int(best[0].timestamp()), "allDay": best[1]}


def read(source):
    if source.startswith("https://"):
        with urllib.request.urlopen(source, timeout=15) as reply:
            data = reply.read(LIMIT)
    else:
        with open(os.path.expanduser(source), "rb") as handle:
            data = handle.read(LIMIT)
    return data.decode("utf-8", "replace")


def main():
    texts = []
    try:
        with open(sys.argv[1]) as handle:
            sources = [s.strip() for s in handle if s.strip() and not s.startswith("#")]
    except OSError:
        sources = []
    for source in sources[:10]:
        try:
            texts.append(read(source))
        except Exception as error:  # the address may be secret, so it is not printed
            print(f"calendar unreadable: {type(error).__name__}", file=sys.stderr)
    if len(sys.argv) == 5 and sys.argv[2] == "range":
        lo = datetime.fromtimestamp(int(sys.argv[3]), timezone.utc)
        hi = datetime.fromtimestamp(int(sys.argv[4]), timezone.utc)
        print(json.dumps(between(texts, lo, hi)))
        return
    print(json.dumps(soonest(texts, datetime.now(timezone.utc))))


if __name__ == "__main__":
    main()
