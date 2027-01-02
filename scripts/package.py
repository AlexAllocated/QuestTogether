#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# See LICENSING.md for scope and preserved third-party notices.
"""Build and verify a deterministic installation from the live TOC and asset rules."""
from __future__ import annotations
import argparse
import math
import fnmatch
import hashlib
import io
import json
import release_film
from pathlib import Path, PurePosixPath
import re
import subprocess
import zipfile

ADDON = "QuestTogether"
TEST_ADDON = "QuestTogether_Tests"
TEST_BINDINGS = b"<Bindings>\n</Bindings>\n"
SOURCE_TEST_TOC = TEST_ADDON + "/" + TEST_ADDON + ".toc"
TEST_UNMARKED = {"scripts/test_bootstrap.lua", "scripts/test_complete.lua", "Libs/libchev/SelfTests.lua"}
MANIFEST = "package-manifest.json"
FLAVORS = ("forever", "retail-classic")
# Runtime screenshots, current commercial media, editable sources and notices.
# Includes the 4:3 commercial tile sheets and localized stereo audio seek entries.
LEGACY_MAX_BYTES = 190 * 1024 * 1024
REGIONAL_PICTURE_MAX_BYTES = 225 * 1024 * 1024
SINGLE_AUDIO_MAX_FILES = 2820
MAX_BYTES = 280 * 1024 * 1024
MAX_FILES = 5800
ASSETS = ("Media/**/*.tga", "Media/ChocolateBarsWindows.blp", "Media/*.tga", "Media/Audio/**/*.ogg", "Media/Audio/manifest.json", "Media/Audio/NOTICE.txt", "Media/QuestTogetherTipIcon.png", "Media/ReleaseNotes/*.png", "changelogs/*.md")
LEGACY_DOCUMENTS = ("Bindings.xml", "Libs/Ed25519/README.md", "Libs/libchev/manifest.json",
             "Libs/libchev/LICENSE", "CHANGELOG.md", "CURSEFORGE_DESCRIPTION.md",
             "CLIENT_COMPATIBILITY.md", "GAMEPAD.md", "logo.png")
PROJECT_LICENSE = "GPL-3.0-only"
SOURCE_REPOSITORY = "https://github.com/AlexAllocated/QuestTogether"
# Complete unmodified https://www.gnu.org/licenses/gpl-3.0.txt, including appendix.
GPL_TEXT_SHA256 = "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
LEGAL_DOCUMENTS = ("LICENSE", "LICENSES/MIT.txt", "LICENSING.md", "NOTICE",
                   "SOURCE.md", "CONTRIBUTING.md", "Libs/libchev/LICENSE",
                   "Libs/Ed25519/README.md", "Media/Audio/NOTICE.txt")
EDITABLE_ASSETS = ("logo.svg", "Media/README.md", "scripts/build_audio.py",
                   "scripts/build_chat_icon.py", "scripts/build_chocolatebars_themes.py", "scripts/build_compare_scroll.py",
                   "scripts/build_focus_ring.py", "scripts/build_news_commercial.py", "scripts/build_commercial_art.py", "scripts/build_commercial_controls.py", "scripts/build_commercial_film.py",
                   "scripts/build_minimap_buttons.py",
                   "scripts/build_minimap_icon.py",
                   "scripts/build_panel_corners.py", "scripts/build_party_icons.py",
                   "Media/ChatBubbleIcon.svg", "Media/DeveloperGear.svg",
                   "Media/FocusFollower.svg", "Media/QuestChain.svg", "Media/PanelCornerBorder.svg",
                   "Media/PanelCornerFill.svg", "Media/PartyBadge.svg",
                   "Media/PartyHighlight.svg", "Media/PartyLeader.svg",
                   "Media/PartyWaypoint.svg", "Media/QuestCompareScroll.svg",
                   "Media/QuestTogetherDeveloperIcon.svg",
                   "Media/QuestTogetherDeveloperPartnerIcon.svg",
                   "Media/QuestTogetherTipIcon.svg", "Media/QuestTogetherVIPIcon.svg",
                   "Media/QuestTogetherVIPPartnerIcon.svg", "Media/VIPStar.svg")
SOURCE_PATTERNS = ("Media/*.svg", "Media/**/*.svg")
DOCUMENTS = tuple(dict.fromkeys(LEGACY_DOCUMENTS + LEGAL_DOCUMENTS + EDITABLE_ASSETS + ("QUEST_CHAINS.md",)))

class PackageError(ValueError):
    pass


def safe_path(name):
    path = PurePosixPath(name)
    if not name or "\\" in name or path.is_absolute() or any(p in ("", ".", "..") for p in name.split("/")):
        raise PackageError("unsafe package path: " + name)
    return name


def toc_entries(text):
    entries = [safe_path(line.strip().replace("\\", "/")) for line in text.splitlines()
               if line.strip() and not line.lstrip().startswith("#")]
    if len({p.casefold() for p in entries}) != len(entries):
        raise PackageError("duplicate live manifest entry")
    if any(not p.endswith(".lua") or (p.startswith("scripts/") and not
            (p.startswith("scripts/regression_") or p in ("scripts/ui_fixture.lua", "scripts/network_fixture.lua", "scripts/test_bootstrap.lua", "scripts/test_complete.lua"))) for p in entries):
        raise PackageError("TOC contains an unsupported or offline-only file")
    return entries


def version_from_toc(text):
    versions = re.findall(r"^## Version: ([^\r\n]+)$", text, re.M)
    if len(versions) != 1 or not re.fullmatch(r"\d+\.\d+\.\d+(?:-(?:alpha|beta)\.\d+)?", versions[0]):
        raise PackageError("TOC must have one valid version")
    return versions[0]


def digest(data):
    return hashlib.sha256(data).hexdigest()


def source_companion_files(test_toc, read):
    """The source packager moves this thin directory beside the main addon.

    Sibling-relative TOC entries reuse the main addon's files, including the
    intact pinned vendor tree. Legal notices are copied intact, never QA code.
    """
    lines = ["# Generated by scripts/package.py --write-source-companion; do not edit."]
    for line in test_toc.splitlines():
        if line.strip() and not line.lstrip().startswith("#"):
            line = "..\\" + ADDON + "\\" + safe_path(line.strip().replace("\\", "/")).replace("/", "\\")
        lines.append(line)
    files = {SOURCE_TEST_TOC: ("\n".join(lines) + "\n").encode("utf-8"),
             TEST_ADDON + "/Bindings.xml": TEST_BINDINGS}
    files.update({TEST_ADDON + "/" + name: read(name) for name in LEGAL_DOCUMENTS})
    return files


def check_source_companion(read, test_toc):
    for name, expected in source_companion_files(test_toc, read).items():
        if read(name) != expected:
            raise PackageError("stale source companion: run scripts/package.py --write-source-companion (" + name + ")")


def flavor_toc(text, flavor):
    """Limit distribution metadata without changing runtime code or dependencies."""
    if flavor not in FLAVORS:
        raise PackageError("unknown distribution flavor")
    groups = dict(re.findall(r"^## Interface-([^:]+): ([^\r\n]+)$", text, re.M))
    if "Camelot" not in groups or "Mainline" not in groups:
        raise PackageError("distribution requires explicit Forever and Retail interface metadata")
    chosen = {name: values for name, values in groups.items()
              if (name == "Camelot") == (flavor == "forever")}
    values = [value.strip() for group in chosen.values() for value in group.split(",")]
    all_values = re.findall(r"^## Interface: ([^\r\n]+)$", text, re.M)
    if len(all_values) != 1 or set(v.strip() for v in all_values[0].split(",")) != {
            v.strip() for group in groups.values() for v in group.split(",")}:
        raise PackageError("base and client-specific interface metadata disagree")
    if not values or any(not value.isdigit() for value in values):
        raise PackageError("invalid distribution interface metadata")
    text = re.sub(r"^## Interface: [^\r\n]+$", "## Interface: " + ", ".join(values), text, flags=re.M)
    return re.sub(r"^## Interface-([^:]+): [^\r\n]+\n",
                  lambda match: match[0] if match[1] in chosen else "", text, flags=re.M)


def current_commercial_assets(read):
    """Resolve just the sheets and seek files used by the installed player."""
    media = "Media/LoginAnnouncements/"
    if "NewsCommercialPictureData.lua" in toc_entries(read("QuestTogether.toc").decode()):
        director = read("NewsCommercialPictureData.lua").decode()
        pages = re.findall(r'\{"(Region[0-9a-f]{16})",\d+,\d+\}', director)
        if not pages or len(set(pages)) != len(pages):
            raise PackageError("commercial has missing or duplicate regional picture sheets")
        names = {media + "Regional/" + name + ".blp" for name in (*pages, "TearEdge", "TearMask")}
        names.add(media + "CableScanlines.blp")
    else:
        film = read("NewsCommercialFilm.lua").decode()
        prefix = re.search(r'prefix="(Cable[0-9a-f]+)"', film)[1]
        cell, sheet = map(int, re.search(r'cell=(\d+),sheet=(\d+)', film).groups())
        per_page = (sheet // cell) ** 2
        pages = set()
        for row in re.findall(r'^  \{([\d,]+)\},', film, re.M):
            pages.update(int(slot) // per_page for slot in row.split(",")[1::2])
        if not pages:
            raise PackageError("commercial manifest has no picture tiles")
        names = {media + prefix + f"{page:03}.blp" for page in pages}
        names.update((media + prefix + "Poster.blp", media + "CableScanlines.blp"))
    audio = read("NewsCommercialAudio.lua").decode()
    bank = media + "CommercialAudio/"
    if "prefixes =" in audio:
        prefixes = dict(re.findall(r'^\s*([a-z]{2}[A-Z]{2}) = "([0-9a-f]{12}-)",$', audio, re.M))
        captions = read("NewsCommercialCaptions.lua").decode()
        languages = set(re.findall(r'^\s*([a-z]{2}[A-Z]{2}) = \{$', captions, re.M))
        if "enUS" not in languages or prefixes.keys() != languages:
            raise PackageError("commercial soundtracks and caption languages disagree")
        scores = [bank + locale + "/" + prefix for locale, prefix in prefixes.items()]
    else:
        scores = [bank + re.search(r'prefix = "([0-9a-f]+-)"', audio)[1]]
    tick_rate = re.search(r'ticksPerSecond = (\d+)', audio)
    ticks = math.ceil(float(re.search(r'duration = ([\d.]+)', audio)[1]) * (int(tick_rate[1]) if tick_rate else 4))
    levels = re.search(r'levels = (\d+)', audio)
    for score in scores:
        mixes = [score + f"{n}-" for n in range(1, int(levels[1]) + 1)] if levels else [score]
        for mix in mixes:
            names.add(mix + "CommercialScore.ogg")
            names.update(mix + f"{tick:03}.ogg" for tick in range(1, ticks))
    return names


def payloads(root, ref=None, flavor=None):
    root = Path(root).resolve()
    commit = None
    if ref:
        commit = subprocess.check_output(["git", "rev-parse", "--verify", ref + "^{commit}"], cwd=root, text=True).strip()
        tree = subprocess.check_output(["git", "ls-tree", "-r", "-z", commit], cwd=root)
        entries = {}
        for record in tree.rstrip(b"\0").split(b"\0"):
            metadata, name = record.split(b"\t", 1)
            mode, kind, oid = metadata.split()
            entries[name.decode("utf-8", errors="surrogateescape")] = (mode, kind, oid)
        # A release has thousands of seek clips. Keep one Git object reader open.
        with subprocess.Popen(["git", "cat-file", "--batch"], cwd=root, stdin=subprocess.PIPE,
                              stdout=subprocess.PIPE) as blobs:
            def read(name):
                info = entries.get(name)
                if not info or info[:2] != (b"100644", b"blob"):
                    raise PackageError("package input must be a regular data file: " + name)
                blobs.stdin.write(info[2] + b"\n")
                blobs.stdin.flush()
                header = blobs.stdout.readline().split()
                if len(header) != 3 or header[:2] != [info[2], b"blob"]:
                    raise PackageError("cannot read Git object for " + name)
                size = int(header[2])
                content = blobs.stdout.read(size)
                if len(content) != size or blobs.stdout.read(1) != b"\n":
                    raise PackageError("incomplete Git object for " + name)
                return content
            try:
                return collect_payloads(root, entries, read, commit, flavor)
            finally:
                blobs.stdin.close()
    names = [str(p.relative_to(root)) for pattern in ASSETS + SOURCE_PATTERNS for p in root.glob(pattern)]
    def read(name):
        path = root / name
        if path.is_symlink() or not path.is_file() or root not in path.resolve().parents:
            raise PackageError("missing or linked package input: " + name)
        return path.read_bytes()
    return collect_payloads(root, names, read, None, flavor)


def collect_payloads(root, names, read, commit, flavor):
    toc = read(ADDON + ".toc")
    text = toc.decode("utf-8")
    version = version_from_toc(text)
    validate_license_metadata(text)
    dependency = json.loads(read("Libs/libchev/manifest.json"))
    if dependency.get("schema") != 1 or not re.fullmatch(r"[a-f0-9]{40}", dependency.get("revision", "")):
        raise PackageError("invalid pinned library manifest")
    selected = set(toc_entries(text)) | set(DOCUMENTS) | {ADDON + ".toc"}
    # The pinned library stays intact on disk; SelfTests is no longer executed by
    # the main TOC. The optional companion reuses its private library instance.
    selected.update("Libs/libchev/" + safe_path(name) for name in dependency["files"])
    selected.update(safe_path(name) for name in names if any(fnmatch.fnmatchcase(name, pattern) for pattern in ASSETS + SOURCE_PATTERNS))
    # Film atlases also match the broad art glob. Only ship the current receipt.
    selected = {name for name in selected if not name.startswith(release_film.MEDIA + "/")}
    if release_film.DATA in selected:
        selected.update(release_film.media_names(read))
    if "Libs/libchev/PortfolioFilms.lua" in selected:
        from portfolio_media import portfolio_files
        selected.update(portfolio_files(read))
    if "LoginAnnouncementArt.lua" in selected:
        # Past releases used the original flavor tour, with different generations
        # of film atlases and audio. Keep their original package selection.
        for pattern in ("FlavorTour*.blp", "MilkUnwrap*.blp", "Cable*.blp", "*.ogg", "CommercialAudio/*.ogg"):
            pattern = "Media/LoginAnnouncements/" + pattern
            candidates = names if commit else (str(path.relative_to(root)) for path in root.glob(pattern))
            selected.update(safe_path(name) for name in candidates if fnmatch.fnmatchcase(name, pattern))
    elif {"NewsCommercialFilm.lua", "NewsCommercialPictureData.lua"} & selected:
        selected.update(current_commercial_assets(read))

    data = {ADDON + "/" + name: read(name) for name in sorted(selected)}
    validate_license_text(data[ADDON + "/LICENSE"])
    test_toc_name = TEST_ADDON + ".toc"
    if (commit and test_toc_name in names) or (not commit and (root / test_toc_name).is_file()):
        test_toc = read(test_toc_name)
        test_entries = validate_test_manifest(test_toc.decode("utf-8"), text)
        validate_license_metadata(test_toc.decode("utf-8"))
        check_source_companion(read, test_toc.decode("utf-8"))
        for name in test_entries:
            value = read(name)
            validate_test_completion(name, value)
            data[TEST_ADDON + "/" + name] = value
        data[TEST_ADDON + "/" + test_toc_name] = test_toc
        # Keep native binding discovery stable without defining any commands.
        data[TEST_ADDON + "/Bindings.xml"] = TEST_BINDINGS
        for name in LEGAL_DOCUMENTS:
            data[TEST_ADDON + "/" + name] = read(name)
    for name, expected in dependency["files"].items():
        key = ADDON + "/Libs/libchev/" + safe_path(name)
        if key not in data or digest(data[key]) != expected:
            raise PackageError("vendored library differs from its pinned manifest: " + key)
    if flavor is not None:
        for addon in (ADDON, TEST_ADDON):
            key = addon + "/" + addon + ".toc"
            if key in data:
                data[key] = flavor_toc(data[key].decode("utf-8"), flavor).encode("utf-8")
    package_manifest = {"schema": 3, "addon": ADDON, "version": version, "sourceCommit": commit,
                        "license": PROJECT_LICENSE, "sourceRepository": SOURCE_REPOSITORY,
                        "sourceUrl": SOURCE_REPOSITORY + "/tree/" + commit if commit else None,
                        "files": {name: digest(value) for name, value in data.items()}}
    if flavor is not None:
        package_manifest["distribution"] = flavor
    data[ADDON + "/" + MANIFEST] = (json.dumps(package_manifest, sort_keys=True, indent=2) + "\n").encode()
    return version, data


def validate_license_metadata(toc):
    if re.findall(r"^## X-License: ([^\r\n]+)$", toc, re.M) != [PROJECT_LICENSE]:
        raise PackageError("TOC must declare exactly one GPL-3.0-only license")


def validate_license_text(data):
    if digest(data) != GPL_TEXT_SHA256:
        raise PackageError("package must include the complete unmodified GNU GPL version 3 text")


def validate_test_manifest(test, main):
    if version_from_toc(test) != version_from_toc(main):
        raise PackageError("test companion version differs from main addon")
    interfaces = lambda text: re.findall(r"^## Interface[^\r\n]*$", text, re.M)
    if interfaces(test) != interfaces(main):
        raise PackageError("test companion client interfaces differ from main addon")
    if not re.search(r"^## LoadOnDemand: 1$", test, re.M) or not re.search(r"^## RequiredDeps: QuestTogether$", test, re.M):
        raise PackageError("test companion must be on-demand and depend on QuestTogether")
    entries = toc_entries(test)
    if not entries or entries[0] != "scripts/test_bootstrap.lua" or entries[-1] != "scripts/test_complete.lua":
        raise PackageError("test companion is missing its namespace or completion marker")
    if any(p not in ("Tests.lua", "Libs/libchev/SelfTests.lua") and not p.startswith("scripts/") for p in entries):
        raise PackageError("test companion cannot reload production modules")
    if set(entries) & set(toc_entries(main)):
        raise PackageError("test companion must not load during normal startup")
    counts = re.findall(r"^## X-QT-TestModules: (\d+)$", test, re.M)
    if len(counts) != 1 or int(counts[0]) != len(set(entries) - TEST_UNMARKED):
        raise PackageError("test companion completion count differs from its manifest")
    return entries


def validate_test_completion(name, data):
    if name not in TEST_UNMARKED:
        marker = '_G.QuestTogether:RecordTestModule("' + name + '")'
        if not data.decode("utf-8").rstrip().endswith(marker):
            raise PackageError("test module must end with its completion marker: " + name)


def verify_archive(data, expected=None):
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            entries = archive.infolist()
            byte_limit, file_limit = MAX_BYTES, MAX_FILES
            if not any(e.filename.startswith("QuestTogether/Media/LoginAnnouncements/CommercialAudio/enUS/") for e in entries):
                historical = REGIONAL_PICTURE_MAX_BYTES if "QuestTogether/NewsCommercialPictureData.lua" in archive.namelist() else LEGACY_MAX_BYTES
                byte_limit, file_limit = min(byte_limit, historical), min(file_limit, SINGLE_AUDIO_MAX_FILES)
            if len(entries) > file_limit or sum(p.file_size for p in entries) > byte_limit:
                raise PackageError("archive exceeds package limits")
            names = set()
            for entry in entries:
                safe_path(entry.filename)
                if not entry.filename.startswith((ADDON + "/", TEST_ADDON + "/")) or entry.filename.casefold() in names:
                    raise PackageError("archive has an unexpected root or duplicate path")
                if entry.flag_bits & 1 or (entry.external_attr >> 16) & 0o170000 == 0o120000:
                    raise PackageError("archive contains encrypted or linked entries")
                names.add(entry.filename.casefold())
            for name in names:
                if any("/".join(name.split("/")[:i]) in names for i in range(1, len(name.split("/")))):
                    raise PackageError("archive has a file/directory path collision")
            manifest_path = ADDON + "/" + MANIFEST
            manifest = json.loads(archive.read(manifest_path))
            schema = manifest.get("schema")
            if schema not in (1, 2, 3) or manifest.get("addon") != ADDON or not isinstance(manifest.get("files"), dict):
                raise PackageError("invalid package manifest")
            hashes = manifest["files"]
            for name in hashes: safe_path(name)
            install_hashes = {ADDON + "/" + p: h for p, h in hashes.items()} if schema == 1 else hashes
            if set(archive.namelist()) != set(install_hashes) | {manifest_path}:
                raise PackageError("archive contents differ from package manifest")
            contents = {p: archive.read(p) for p in install_hashes}
            if any(digest(contents[p]) != h for p, h in install_hashes.items()):
                raise PackageError("package content hash mismatch")
            toc = contents[ADDON + "/" + ADDON + ".toc"].decode("utf-8")
            if version_from_toc(toc) != manifest.get("version") or not {ADDON + "/" + p for p in toc_entries(toc)} <= set(contents):
                raise PackageError("package version or live load manifest mismatch")
            if "distribution" in manifest:
                flavor = manifest["distribution"]
                groups = dict(re.findall(r"^## Interface-([^:]+): ([^\r\n]+)$", toc, re.M))
                if (flavor not in FLAVORS or not groups
                        or (flavor == "forever" and set(groups) != {"Camelot"})
                        or (flavor == "retail-classic" and ("Camelot" in groups or "Mainline" not in groups))):
                    raise PackageError("package client metadata differs from distribution")
                base = re.findall(r"^## Interface: ([^\r\n]+)$", toc, re.M)
                declared = {v.strip() for values in groups.values() for v in values.split(",")}
                if len(base) != 1 or set(v.strip() for v in base[0].split(",")) != declared:
                    raise PackageError("package base interface differs from client metadata")
            documents = DOCUMENTS if schema == 3 else LEGACY_DOCUMENTS
            if not {ADDON + "/" + p for p in documents} <= set(contents):
                raise PackageError("package is missing mandatory assets or licenses")
            if schema == 3:
                validate_license_metadata(toc)
                validate_license_text(contents[ADDON + "/LICENSE"])
                commit = manifest.get("sourceCommit")
                if commit is not None and (not isinstance(commit, str) or not re.fullmatch(r"[a-f0-9]{40}", commit)):
                    raise PackageError("invalid package source commit")
                source_url = SOURCE_REPOSITORY + "/tree/" + commit if commit else None
                if (manifest.get("license") != PROJECT_LICENSE
                        or manifest.get("sourceRepository") != SOURCE_REPOSITORY
                        or manifest.get("sourceUrl") != source_url):
                    raise PackageError("invalid package license or source metadata")
            test_files = {p for p in contents if p.startswith(TEST_ADDON + "/")}
            if test_files:
                test_path = TEST_ADDON + "/" + TEST_ADDON + ".toc"
                bindings_path = TEST_ADDON + "/Bindings.xml"
                test_entries = validate_test_manifest(contents[test_path].decode("utf-8"), toc)
                legal_files = {TEST_ADDON + "/" + p for p in LEGAL_DOCUMENTS} if schema == 3 else set()
                if test_files != {TEST_ADDON + "/" + p for p in test_entries} | {test_path, bindings_path} | legal_files:
                    raise PackageError("test companion contents differ from its manifest")
                if schema == 3:
                    validate_license_metadata(contents[test_path].decode("utf-8"))
                    for name in LEGAL_DOCUMENTS:
                        if contents[TEST_ADDON + "/" + name] != contents[ADDON + "/" + name]:
                            raise PackageError("test companion legal notice differs from main addon: " + name)
                if contents[bindings_path] != TEST_BINDINGS:
                    raise PackageError("test companion must not define keybindings")
                for name in test_entries:
                    validate_test_completion(name, contents[TEST_ADDON + "/" + name])
            dependency = json.loads(contents[ADDON + "/Libs/libchev/manifest.json"])
            if any(digest(contents[ADDON + "/Libs/libchev/" + safe_path(p)]) != h for p, h in dependency["files"].items()):
                raise PackageError("package vendored library does not match its pin")
            if expected is not None and dict(contents, **{manifest_path: archive.read(manifest_path)}) != expected:
                raise PackageError("archive differs from source payloads")
            return manifest
    except (zipfile.BadZipFile, KeyError, TypeError, UnicodeError, json.JSONDecodeError, RuntimeError) as error:
        raise PackageError("invalid installation archive: " + str(error)) from error


def package(root, output, ref=None, flavor=None):
    version, contents = payloads(root, ref, flavor)
    stream = io.BytesIO()
    with zipfile.ZipFile(stream, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name, data in sorted(contents.items()):
            entry = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            entry.compress_type, entry.create_system = zipfile.ZIP_DEFLATED, 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data, compresslevel=9)
    data = stream.getvalue()
    verify_archive(data, contents)
    output = Path(output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(data)
    output.with_suffix(".sha256").write_text(digest(data) + "  " + output.name + "\n")
    return version, len(contents), digest(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--ref", help="Build exactly this git tag/commit, ignoring working-tree files")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--flavor", choices=FLAVORS, help="Limit client metadata for a CurseForge distribution")
    companion = parser.add_mutually_exclusive_group()
    companion.add_argument("--write-source-companion", action="store_true", help="Regenerate thin CurseForge companion manifests and notices")
    companion.add_argument("--check-source-companion", action="store_true", help="Check thin CurseForge companion manifests and notices without writes")
    args = parser.parse_args()
    if args.write_source_companion or args.check_source_companion:
        if args.ref or args.output or args.flavor:
            parser.error("source companion commands use the working tree and cannot take --ref or --output")
        test_toc = (args.root / (TEST_ADDON + ".toc")).read_text()
        read = lambda name: (args.root / name).read_bytes()
        validate_test_manifest(test_toc, (args.root / (ADDON + ".toc")).read_text())
        if args.write_source_companion:
            for name, value in source_companion_files(test_toc, read).items():
                path = args.root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(value)
        check_source_companion(read, test_toc)
        print("Source companion manifests and legal notices are current.")
        return
    if not args.output:
        parser.error("--output is required when building an archive")
    version, count, sha = package(args.root, args.output, args.ref, args.flavor)
    print(f"{ADDON} {version}: {count} verified files; SHA256 {sha}")

if __name__ == "__main__":
    main()
