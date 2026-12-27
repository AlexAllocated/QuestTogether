#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
import unittest

from compare_diagnostics import Report, compare


def sample(label, data, token="0123456789abcdef", omitted=0):
    head = f"QT-SUPPORT/1\ntest={token}\nlocal={label}\noutcome=complete\n{data}\nomitted={omitted}\n"
    return head + f"END-QT/1 lines={len(head.splitlines()) + 1} bytesBeforeEnd={len(head.encode())}"


class SupportTest(unittest.TestCase):
    def test_windows_copy_and_incomplete_paste(self):
        text = sample("A", "check.network=pass")
        Report(text.replace("\n", "\r\n") + "\r\n")
        for bad in (text[:-1], text[1:], text.replace("network", "net"), text + "\nextra"):
            with self.assertRaises(ValueError):
                Report(bad)

    def test_same_exchange(self):
        a = sample("A", "peer.B.state=partial\npeer.B.whisperW=accepted\nafter.witness=1\n"
                        "test;3.2;B;send;QDIA;WHISPER;7;0;unknown;nativeResult0")
        b = sample("B", "peer.A.state=partial\nafter.witness=2\n"
                        "test;1.11;A;witness;QDIA;WHISPER;7;1;1;unknown")
        lines = "\n".join(compare([Report(a), Report(b)]))
        self.assertIn("packet 7 reached the independent listener only", lines)
        self.assertIn("whisper — submitted, peer processing not observed", lines)

    def test_different_capture_windows(self):
        head = "after.witness=2\n"
        a = Report(sample("A", head + "\n".join(
            f"test;{n};B;send;QDIA;PARTY;{n};0;unknown;nativeResult0" for n in range(1, 6))))
        b = Report(sample("B", head + "\n".join(
            f"test;{n};A;processed;QDIA;PARTY;{n};1;1;unknown" for n in (2, 3))))
        self.assertIsNone(a.first_gap(b))
        b.events[1][6] = "4"
        self.assertIn("packet 3 submitted", a.first_gap(b))

    def test_unpaired_no_guess(self):
        a = sample("A", "peer.B.state=unreachable\nbefore.registration.prefix=failed")
        b = sample("B", "peer.A.state=partial\nbefore.registration.prefix=registered", "1"*16)
        lines = "\n".join(compare([Report(a), Report(b)]))
        self.assertIn("Independent sessions", lines)
        self.assertIn("First differing baseline field: registration.prefix", lines)
        self.assertNotIn("->", lines)

    def test_combined_registration_and_completed_link(self):
        text = sample("A", "peer.B.state=complete\npeer.B.objective=1\n"
                      "remoteFields=prefix,listener,chatLocked\npeer.B.remoteValues=1,0,1")
        lines = "\n".join(compare([Report(text)]))
        self.assertIn("fresh summary received, objective received", lines)
        self.assertIn("missing event listener", lines)
        self.assertIn("messaging restriction", lines)

    def test_single_combined_report(self):
        text = sample("A", "remoteFields=bulk,summary,objective\npeer.B.remoteValues=-,1,2", omitted=12)
        lines = "\n".join(compare([Report(text)]))
        self.assertIn("no bulk echo", lines)
        self.assertIn("omitted", lines)
        self.assertNotIn("did not confirm objective", lines)


if __name__ == "__main__":
    unittest.main()
