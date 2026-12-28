# Troubleshooting QuestTogether

Run `/qt diagnostics`, its alias `/qt diag`, or **Troubleshoot** from the QT
button menu. Open it while the symptom is still visible if possible. Keep
playing on the same character until the report is copied. The wizard keeps
the last completed or interrupted test in memory until reload or logout.

## Party members stuck on Loading

1. Choose **Party members aren't syncing**. Optionally select the symptoms
   you recognize. Check the names on this screen, including players with
   unknown QT status. An unknown status can itself be a symptom.
2. Choose **Invite selected players**. Each person can choose **Help** or
   **No thanks**. The consenting helper's client runs the tests automatically.
   Choose **Continue on my own** for a local report without invitations.
3. Choose **Copy report**, press Ctrl+C or Command+C, then paste the whole
   selection into a private text file. The report ends with `END-QT/1`.
   No report is uploaded. To retrieve it again, reopen the wizard and choose
   **Previous report**.

When the helper has a receipt, the initiator's copy contains both sides'
connection results. When an invitation or receipt fails, get a copy from
each side. Helpers can copy their own report. Anyone who never got an
invitation can run `/qt diagnostics` independently. Older clients may lack
the wizard. Update both installations before expecting cooperative checks.

The selected names are local UI labels. Normal game routing uses character
names to address party members. The exported report uses A for the initiator,
B through E for helpers and a temporary random test token. The same letters
in a different test have no identity relationship. The wizard excludes raw
logs, error text, profile and account identifiers, GUIDs, names, chat, quest
text, personal notes, map coordinates and persistent identity hashes.
Developer tools such as `/qt dump`, `/qt diagnostics cursor` and quest-specific
diagnostics are separate. Their contents may identify players.

## Interpreting a report

Use Python 3 from the repo root. One combined report works on its own.

```sh
python3 scripts/compare_diagnostics.py initiator.txt
python3 scripts/compare_diagnostics.py initiator.txt helper.txt
```

The reader checks line and UTF-8 byte counts after normalizing Windows line
endings. A missing footer or count mismatch means the paste is incomplete.
`omitted` counts whole rows deliberately excluded to keep the copy below
32 KiB. This is independent of `historyDropped`, which counts activity outside
the rolling buffer. Missing observations alone cannot prove packet loss.

- `before.` is captured when opening the wizard or receiving an invitation.
  `during.` and `after.` store changes relative to that baseline. `fault.`
  identifies a collector that failed without including exception text.
- `peer.B.` records the local view of link B. The initiating report lists
  `remoteFields` once and uses the same column order for each
  `peer.B.remoteValues` row. The helper sends only this bounded numeric
  subset by addon whisper. A dash means unavailable. Booleans use 1 and 0.
  An objective result of 2 means there was no suitable retrieval to test.
- `before;` and `test;` timeline fields in order are phase, relative seconds,
  peer label, event, operation, distribution, packet ordinal, value, total
  parts and detail code. Timestamps belong to one client. Match packet
  ordinals only within the same test, operation, route and direction.
- Inspect registration and roster first. Follow native send results, the
  independent listener, handler admission, decoding, fragment assembly,
  installation and the recorded PQL/POT display states. A successful local
  submission alone says nothing about remote processing. Separate sessions
  can reveal conflicting setup or roster state without matched packets.

## Ownership and limits

LibChev owns the reusable controls, copy surface, progress accounting,
isolated collectors, value filtering and report size limits. Each embedding
addon has a private namespace. See LibChev's `docs/DEBUG_CONTRACT.md`.
QT owns the translated pages in `Features/Diagnostics/DiagnosticWizard.lua`, its schema and
bounded recent history in `Features/Diagnostics/DiagnosticEvidence.lua`, and the consent,
participant, timing and cleanup rules in `Features/Diagnostics/DiagnosticSession.lua`.

QT invites only eligible current party members. Each client handles one
wizard session at a time. Invitations are staggered within a 60-second
window. Each accepted link gets up to 60 seconds of active testing.
The current group route (party or instance), direct addon whisper, synthetic
fragmented data, fresh log summary and objective checks use QT's normal
limits and policies. A helper reports delivery only upon acknowledgment.
Consent expires. Roster, character, world or profile changes can interrupt
the session. Finish early retains partial evidence. A four-second frame
sample runs for performance and full scans.

## Live rehearsal

Use two game clients with current QT and at least one quest with objectives
on each. Try ordinary party and instance groups separately. Verify a single
Help click, combined results, receipt, report readback and matching tokens.
Repeat with a decline, an unavailable client, combat during a test and an
early finish. Verify the prior report, all four themes, window scale,
controller selection and Back, scrolling, and reduced motion. Offline clients
model routing and timeouts but cannot prove actual Blizzard delivery,
protected UI behavior or clipboard operation.
