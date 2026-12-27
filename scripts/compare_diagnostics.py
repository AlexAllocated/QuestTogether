#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Inspect copied QT support reports offline. Never infer a shared identity from a label."""
import argparse
from pathlib import Path
import re


class Report:
    def __init__(self, text):
        text = text.strip().replace("\r\n", "\n")
        rows = text.split("\n")
        footer = re.fullmatch(r"END-QT/1 lines=(\d+) bytesBeforeEnd=(\d+)", rows[-1])
        if (not footer or rows[0] != "QT-SUPPORT/1" or int(footer[1]) != len(rows)
                or int(footer[2]) != len(("\n".join(rows[:-1]) + "\n").encode())
                or not re.fullmatch(r"omitted=\d+", rows[-2])):
            raise ValueError("Incomplete report. Copy the entire selection including the END-QT line.")
        self.fields = {}
        self.events = []
        for row in rows[1:-1]:
            if row.startswith(("test;", "before;")):
                parts = row.split(";")
                if len(parts) != 10:
                    raise ValueError("Malformed timeline.")
                self.events.append(parts)
            else:
                key, sep, value = row.partition("=")
                if not sep or (key in self.fields and key != "symptom"):
                    raise ValueError("Malformed or duplicate field.")
                self.fields[key] = value
        columns = self.fields.get("remoteFields", "").split(",")
        for label in "BCDE":
            prefix = "peer." + label + "."
            if prefix + "remoteValues" in self.fields:
                data = self.fields[prefix + "remoteValues"].split(",")
                if len(data) != len(columns) or any(not re.fullmatch(r"-|[0-9]{1,6}", v) for v in data):
                    raise ValueError("Incomplete participant results.")
                for key, value in zip(columns, data):
                    self.fields[prefix + "remote." + key] = value
        self.token = self.fields.get("test", "")
        self.label = self.fields.get("local", "")
        if not re.fullmatch("[a-f0-9]{16}", self.token) or self.label not in list("ABCDE"):
            raise ValueError("Invalid test or participant label.")

    def peer(self, label):
        prefix = "peer." + label + "."
        return {k[len(prefix):]: v for k, v in self.fields.items() if k.startswith(prefix)}

    def first_gap(self, peer):
        # Packet ordinals are scoped to this temporary exchange. Clocks are local.
        # Compare the two traces only when both have retained the relevant interval.
        if (self.fields["omitted"] != "0" or peer.fields["omitted"] != "0"
                or self.fields.get("after.witness", "unknown") == "unknown"
                or peer.fields.get("after.witness", "unknown") == "unknown"):
            return
        packets = {}
        for phase, at, who, code, op, route, seq, _, _, _ in peer.events:
            if phase == "test" and who == self.label and seq.isdigit():
                packets.setdefault((op, route, seq), set()).add(code)
        # Use matching packets as bookends in the sender's own clock.
        # The helper may have finished long before the initiator timed out.
        overlap = [float(row[1]) for row in self.events
                   if row[0] == "test" and row[2] == peer.label and row[3] == "send"
                   and (row[4], row[5], row[6]) in packets]
        start, end = (min(overlap), max(overlap)) if overlap else (None, None)
        for phase, at, who, code, op, route, seq, result, _, _ in sorted(
                self.events, key=lambda row: float(row[1])):
            if (phase != "test" or code != "send" or who != peer.label or not seq.isdigit()
                    or op not in ("QCMP", "QCRS", "QDIA") or route not in ("WHISPER", "PARTY", "INSTANCE_CHAT")):
                continue
            tags = packets.get((op, route, seq), set())
            if "processed" in tags:
                continue
            where = f"{op} {route} packet {seq}"
            if "part" in tags:
                return where + " assembled only in part"
            if tags - {"witness"}:
                return where + " reached the handler but was not accepted"
            if "witness" in tags:
                return where + " reached the independent listener only"
            if result == "0" and start is not None and start < float(at) < end:
                return where + " submitted but absent from the overlapping peer trace"

    def summary(self):
        f = self.fields
        if f["omitted"] != "0":
            yield "Some detail was omitted by the report size limit."
        if f.get("outcome") != "complete":
            yield "The test ended early."
        stages = (
            ("enabled", "false", "QT disabled"),
            ("setupPending", "true", "Setup incomplete"),
            ("registration.prefix", "failed", "Prefix registration failed"),
            ("prefixCheck", "false", "Prefix absent"),
            ("registration.event", "failed", "Event registration failed"),
            ("listener", "false", "Listener absent"),
            ("restricted.chat", "true", "Messaging restriction observed"),
            ("incomplete", "true", "Incomplete roster"),
            ("duplicateIdentity", "true", "Ambiguous identity"),
        )
        for field, value, msg in stages:
            if f.get("before." + field) == value:
                yield msg
        for field in ("ingress", "identity", "policy", "roster", "decode", "unexpected", "revision_mismatch",
                      "row_unreadable", "refresh_failed", "conflict", "objective_mismatch"):
            if int(f.get("before.count." + field, 0)) > 0:
                yield "Earlier observation: " + field
        if int(f.get("before.view.viewOrphanedLoads", 0)):
            yield "A Loading column had no live request."
        for key, result in sorted(f.items()):
            if key.startswith("check.") and result in ("unknown", "failed", "warning"):
                yield f"{key[6:]} check: {result}"
        if f.get("after.observerFailed") == "true":
            yield "Native observer unavailable."
        elif f.get("after.witness") == "0" and any(self.peer(k).get("state") not in (None, "idle") for k in "ABCDE"):
            yield "Independent listener saw no party packets from selected clients."
        elif f.get("after.witness", "").isdigit() and f.get("after.handler") == "0":
            yield "Native listener saw messages but QT's handler did not."
        for label in "ABCDE":
            peer = self.peer(label)
            if peer.get("state") == "complete":
                detail = "no objective available" if peer.get("objective") == "skipped" else "objective received"
                yield f"Link {label}: all echoes and fresh summary received, {detail}."
            if peer.get("state") in ("unconfirmed", "unreachable", "interrupted", "decline", "stop", "partial"):
                yield "Link " + label + ": " + peer["state"]
            if peer.get("state") in ("partial", "unconfirmed"):
                if peer.get("summary") != "1":
                    yield f"Link {label}: fresh quest summary not installed."
                elif peer.get("objective") not in ("1", "skipped"):
                    yield f"Link {label}: fresh objective read not confirmed."
                for stage in ("party", "whisper", "bulk"):
                    if peer.get(stage) != "1":
                        yield f"Link {label}: {stage} echo not confirmed."
            for step in ("inviteG", "inviteW", "partyG", "whisperW", "bulkG", "resultW", "ackW"):
                if peer.get(step) in ("failed", "rejected"):
                    yield "Link " + label + ": local submission failed for " + step


def direction(left, right):
    """First missing stage for each route. Compare logical events, never client clocks."""
    local, other = left.peer(right.label), right.peer(left.label)
    if not local or not other:
        return
    prefix = f"{left.label} -> {right.label}: "
    if local.get("state") in ("decline", "stop", "idle") or other.get("state") in ("decline", "stop", "idle"):
        yield prefix + "No cooperative test completed."
        return
    gap = left.first_gap(right)
    if gap:
        yield prefix + "first trace gap at " + gap
    for step, route in (("party", "G"), ("whisper", "W"), ("bulk", "G")):
        if local.get(step) == "1":
            continue
        if local.get(step + route) != "accepted":
            stage = "native submission not confirmed"
        elif other.get(step + "Received") != "1":
            stage = "submitted, peer processing not observed"
        elif other.get(step + "OK" + route) != "accepted":
            stage = "peer received, reply submission not confirmed"
        else:
            stage = "peer replied, return path not confirmed"
        yield prefix + step + " — " + stage
    if local.get("summary") != "1":
        yield prefix + "fresh quest summary not installed"
    elif local.get("objective") not in ("1", "skipped"):
        yield prefix + "summary installed, objective read not confirmed"
    elif local.get("pql") == "loading" or local.get("pot") == "Loading":
        yield prefix + "display showed Loading before a successful read. Inspect the view transitions."


def compare(reports):
    for i, report in enumerate(reports, 1):
        yield f"Report {i} ({report.label})"
        yield from report.summary()
        for label in "BCDE":
            facts = report.peer(label)
            for key, value, description in (
                ("prefix", "0", "missing prefix"), ("listener", "0", "missing event listener"),
                ("rosterIncomplete", "1", "incomplete roster"), ("duplicateIdentity", "1", "ambiguous identity"),
                ("chatLocked", "1", "messaging restriction"),
            ):
                if facts.get("remote." + key) == value:
                    yield f"{label}: helper reported {description}."
            for code in ("response_capacity", "target_mismatch", "request_mismatch", "objective_mismatch",
                         "invalid_entry", "invalid_objective", "missing_objectives", "revision_mismatch"):
                count = facts.get("remote." + code, "-")
                if count.isdigit() and int(count) > 0:
                    yield f"{label}: helper observed {code} ({count} since login)."
            if "remote.summary" in facts and facts["remote.summary"] != "1":
                yield f"{label}: helper could not confirm a fresh quest summary."
            elif "remote.objective" in facts and facts["remote.objective"] not in ("1", "2"):
                yield f"{label}: helper did not confirm objective data."
            for key in ("party", "whisper", "bulk"):
                if "remote." + key in facts and facts["remote." + key] != "1":
                    yield f"{label}: helper saw no {key} echo."
    if len(reports) > 1 and len({r.token for r in reports}) != 1:
        yield "Independent sessions. Compare local stages only. Labels and times are not shared."
        for field in ("version.addon", "version.build", "protocol", "registration.prefix", "registration.event",
                      "route", "rosterSize", "regional", "incomplete", "option.sharingAudience", "restricted.chat",
                      "sync.members", "sync.refreshFailures", "view.viewRemoteLoading", "view.viewOrphanedLoads"):
            values = [r.fields.get("before." + field, "?") for r in reports]
            if len(set(values)) > 1:
                yield "First differing baseline field: " + field
                break
    for i, a in enumerate(reports):
        for b in reports[i + 1:]:
            if a.token == b.token and a.label != b.label and "A" in (a.label, b.label):
                yield from direction(a, b)
                yield from direction(b, a)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reports", nargs="+", type=Path)
    args = parser.parse_args()
    try:
        reports = [Report(path.read_text(encoding="utf-8-sig")) for path in args.reports]
        for observation in compare(reports):
            print(observation)
    except (ValueError, OSError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
