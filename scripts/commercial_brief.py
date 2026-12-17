"""Print a recording brief from scene facts and local game terms, independently per market."""
import argparse
import json
from pathlib import Path

LOCALES = Path(__file__).resolve().parent / "commercial_locales"


def brief(locale):
    terms = json.loads((LOCALES / f"{locale}.json").read_text(encoding="utf-8"))["spells"]
    # The recording script, translated captions and English advertising copy
    # deliberately stay out of the writer's input. Spell names identify what is on F.
    return {
        "market": locale,
        "direction": (LOCALES / "README.md").read_text(encoding="utf-8").strip(),
        "gameTerms": terms,
        "assignments": [
            {"form": "base", "key": "F", "spell": terms["rejuvenation"]},
            {"form": "base", "key": "Shift + F", "spell": terms["healingTouch"]},
            {"form": terms["bearForm"], "key": "F", "spell": terms["maul"]},
        ],
        "deliverables": [
            "Write a conversation and short on-screen headlines in this market's idiom.",
            "Write the local mock disclaimer. Use the last line to land the joke.",
            "After recording, mark actual take timings and caption spellings of spoken keys.",
        ],
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("locale", choices=sorted(p.stem for p in LOCALES.glob("*.json")))
    print(json.dumps(brief(parser.parse_args().locale), ensure_ascii=False, indent=2))
