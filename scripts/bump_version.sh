#!/usr/bin/env bash
set -euo pipefail

usage() {
	echo "Usage: $0 <major|minor|patch> [stable|beta|alpha] [--check] [--reuse-notes] [--local-only]"
	echo "--check validates the planned release without writes, network, commits, or tags."
	echo "--reuse-notes explicitly repeats the current published notes for this release only."
	echo "--local-only prepares the release commit and tag without contacting or pushing a remote."
	exit 1
}

if [[ $# -lt 1 ]]; then
	usage
fi

bump_type="$1"
if [[ "$bump_type" != "major" && "$bump_type" != "minor" && "$bump_type" != "patch" ]]; then
	usage
fi

shift
release_channel="stable"
if [[ $# -gt 0 && "$1" != --* ]]; then
	release_channel="$1"
	shift
fi
if [[ "$release_channel" != "stable" && "$release_channel" != "beta" && "$release_channel" != "alpha" ]]; then
	usage
fi
check_only=false
reuse_notes=false
local_only=false
while [[ $# -gt 0 ]]; do
	case "$1" in
		--check) [[ "$check_only" == false ]] || usage; check_only=true ;;
		--reuse-notes) [[ "$reuse_notes" == false ]] || usage; reuse_notes=true ;;
		--local-only) [[ "$local_only" == false ]] || usage; local_only=true ;;
		*) usage ;;
	esac
	shift
done

repo_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$repo_root" ]]; then
	echo "Error: not inside a git repository."
	exit 1
fi
cd "$repo_root"

toc_file="QuestTogether.toc"
if [[ ! -f "$toc_file" ]]; then
	echo "Error: $toc_file not found at repo root."
	exit 1
fi

# These are the only paths included in the release commit below. Reject other
# local work before validation, network access, or writes, so a successful tag
# cannot silently omit the implementation described by its authored notes.
release_files=("$toc_file" release_notes.json ReleaseNotes.lua)
if [[ -f QuestTogether_Tests.toc ]]; then
	release_files+=(QuestTogether_Tests.toc)
	release_files+=(QuestTogether_Tests/QuestTogether_Tests.toc)
fi
if [[ -f release_notes/context.json ]]; then
	release_files+=(release_notes/context.json)
fi
if [[ -f changelogs/localized_revisions.json ]]; then
	release_files+=(changelogs/localized_revisions.json)
fi
if [[ "$reuse_notes" == true || -f release_notes_reuse.json ]]; then
	release_files+=(release_notes_reuse.json)
fi
if grep -Eq '^[[:space:]]*ReleaseNotesHistory\.lua[[:space:]]*$' "$toc_file"; then
	release_files+=(ReleaseNotesHistory.lua changelogs/release_dates.json)
fi
if grep -Eq '^[[:space:]]*LocalizedReleaseNotes\.lua[[:space:]]*$' "$toc_file"; then
	release_files+=(LocalizedReleaseNotes.lua)
	for notes_locale in deDE frFR esES esMX ptBR ruRU itIT koKR zhCN zhTW; do
		release_files+=("release_notes/${notes_locale}.json")
	done
fi
if [[ -f scripts/changelogs.py ]]; then
	release_files+=(CHANGELOG.md changelogs/history.json)
	for notes_locale in deDE frFR esES esMX ptBR ruRU itIT koKR zhCN zhTW; do
		release_files+=("changelogs/${notes_locale}.md")
	done
fi
python3 - "${release_files[@]}" <<'PY'
import os
import subprocess
import sys

allowed = {os.fsencode(path) for path in sys.argv[1:]}
changed = set()
for arguments in (
    ["diff", "--numstat", "--no-renames", "--no-ext-diff", "--ignore-submodules=none", "-z"],
    ["diff", "--cached", "--numstat", "--no-renames", "--no-ext-diff", "--ignore-submodules=none", "-z"],
    ["ls-files", "--others", "--exclude-standard", "-z"],
):
    # git diff may refresh cached stat data even with optional locks disabled.
    # A preflight must leave the index bytes unchanged as well as the worktree.
    # numstat checks contents instead of reporting unchanged files with stale
    # stat metadata. With renames disabled each NUL record has two count fields.
    result = subprocess.run(["git", "-c", "diff.autoRefreshIndex=false", *arguments], stdout=subprocess.PIPE, check=True,
                            env={**os.environ, "GIT_OPTIONAL_LOCKS": "0"})
    for record in filter(None, result.stdout.split(b"\0")):
        changed.add(record.split(b"\t", 2)[2] if arguments[0] == "diff" else record)
unexpected = changed - allowed
if unexpected:
    print("Error: non-release changes must be committed before releasing:", file=sys.stderr)
    for path in sorted(unexpected):
        print("  " + repr(os.fsdecode(path)), file=sys.stderr)
    print("Only declared release-note and generated changelog files may have local changes.", file=sys.stderr)
    sys.exit(1)
PY

# Validate the authored files before any repository mutation or remote access.
python3 scripts/check_release_notes.py --check
if [[ -f QuestTogether_Tests.toc ]]; then python3 scripts/package.py --check-source-companion; fi
toc_version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc_file" | head -n 1)"
notes_baseline_ref="refs/tags/v${toc_version}"
if ! git rev-parse -q --verify "${notes_baseline_ref}^{commit}" >/dev/null; then
	echo "Error: release-note baseline v${toc_version} is missing. Fetch full history and tags before releasing."
	exit 1
fi

current_branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ -z "$current_branch" || "$current_branch" == "HEAD" ]]; then
	echo "Error: a release must be prepared on a branch."
	exit 1
fi

latest_stable_tag="$(git tag --list | awk '/^v[0-9]+\.[0-9]+\.[0-9]+$/' | sort -V | tail -n 1)"
stable_base_version_source=""
stable_base_version=""

if [[ -n "$latest_stable_tag" ]]; then
	stable_base_version="${latest_stable_tag#v}"
	stable_base_version_source="git tag ${latest_stable_tag}"
else
	toc_version="$(sed -n 's/^## Version:[[:space:]]*//p' "$toc_file" | head -n 1)"
	if [[ -z "$toc_version" ]]; then
		echo "Error: could not find a stable vX.Y.Z tag and could not find '## Version:' in $toc_file."
		exit 1
	fi
	if [[ "$toc_version" =~ ^([0-9]+\.[0-9]+\.[0-9]+)(-(alpha|beta)\.[0-9]+)?$ ]]; then
		stable_base_version="${BASH_REMATCH[1]}"
		stable_base_version_source="${toc_file}"
	else
		echo "Error: version '$toc_version' from ${toc_file} is not in x.y.z[-alpha.N|-beta.N] format."
		exit 1
	fi
fi

if [[ ! "$stable_base_version" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
	echo "Error: base version '$stable_base_version' is not in x.y.z format."
	exit 1
fi

major="${BASH_REMATCH[1]}"
minor="${BASH_REMATCH[2]}"
patch="${BASH_REMATCH[3]}"

case "$bump_type" in
major)
	major=$((major + 1))
	minor=0
	patch=0
	;;
minor)
	minor=$((minor + 1))
	patch=0
	;;
	patch)
		patch=$((patch + 1))
		;;
esac

target_base_version="${major}.${minor}.${patch}"
new_version=""
new_tag=""

if [[ "$release_channel" == "stable" ]]; then
	new_version="${target_base_version}"
	new_tag="v${new_version}"
else
	channel_max="$(git tag --list "v${target_base_version}-${release_channel}.*" \
		| sed -n "s/^v${target_base_version}-${release_channel}\.\([0-9][0-9]*\)$/\1/p" \
		| sort -n \
		| tail -n 1)"
	if [[ -n "$channel_max" ]]; then
		channel_next=$((channel_max + 1))
	else
		channel_next=1
	fi
	new_version="${target_base_version}-${release_channel}.${channel_next}"
	new_tag="v${new_version}"
fi

if git rev-parse -q --verify "refs/tags/${new_tag}" >/dev/null; then
	echo "Error: local tag '${new_tag}' already exists."
	exit 1
fi

# Release-film adopters require approval before any version writes.
if [[ -f release_film/approval.json ]] || grep -Fxq "ReleaseFilmData.lua" "$toc_file"; then
	python3 scripts/release_film.py check-deploy "$new_version"
fi
notes_reuse_args=()
if [[ "$reuse_notes" == true ]]; then
	notes_reuse_args=(--reuse-notes-for "$new_version")
fi
python3 scripts/check_release_notes.py --check --baseline-ref "$notes_baseline_ref" "${notes_reuse_args[@]}"

echo "Stable base version: ${stable_base_version} (from ${stable_base_version_source})"
echo "Release channel: ${release_channel}"
echo "Bump type: ${bump_type}"
echo "Target base version: ${target_base_version}"
echo "New version: ${new_version}"

if [[ "$check_only" == true ]]; then
	echo "Release preflight passed; no files, refs, or remotes changed."
	exit 0
fi

if [[ "$local_only" == false ]]; then
	remote_tag="$(git ls-remote --tags origin "refs/tags/${new_tag}")"
	if [[ -n "$remote_tag" ]]; then
		echo "Error: remote tag '${new_tag}' already exists on origin."
		exit 1
	fi
fi

toc_files=("$toc_file")
if [[ -f QuestTogether_Tests.toc ]]; then toc_files+=(QuestTogether_Tests.toc); fi
for manifest_file in "${toc_files[@]}"; do
echo "Updating ${manifest_file} to version ${new_version}..."
tmp_file="$(mktemp)"
awk -v version="${new_version}" '
BEGIN { updated = 0 }
/^## Version:[[:space:]]*/ && updated == 0 {
	print "## Version: " version
	updated = 1
	next
}
{ print }
END {
	if (updated == 0) {
		exit 1
	}
}
' "$manifest_file" > "$tmp_file"
mv "$tmp_file" "$manifest_file"
done

if [[ -f QuestTogether_Tests.toc ]]; then python3 scripts/package.py --write-source-companion; fi
python3 scripts/check_release_notes.py --write --set-version "$new_version" --baseline-ref "$notes_baseline_ref" "${notes_reuse_args[@]}"
python3 scripts/check_release_notes.py --check --baseline-ref "$notes_baseline_ref"

echo "Committing release files: ${release_files[*]}..."
git add -- "${release_files[@]}"
if git diff --cached --quiet -- "$toc_file"; then
	echo "Error: ${toc_file} did not change; nothing to commit."
	exit 1
fi
git commit -m "Bump version to ${new_version}" -- "${release_files[@]}"

release_commit="$(git rev-parse --short HEAD)"
if [[ "$local_only" == true ]]; then
	git tag -a "${new_tag}" -m "Release ${new_tag}" HEAD
	echo "Prepared local release ${new_tag} at ${release_commit}; no remote was contacted."
	exit 0
fi
echo "Pushing commit ${release_commit} to origin/${current_branch}..."
git push origin "${current_branch}"

echo "Tagging ${release_commit} as ${new_tag}..."
git tag -a "${new_tag}" -m "Release ${new_tag}" HEAD

echo "Pushing tag ${new_tag} to origin..."
git push origin "${new_tag}"

echo "Done."
echo "Committed: ${release_commit}"
echo "Commit pushed: origin/${current_branch}"
echo "Tag pushed: ${new_tag}"
echo "Updated files: ${release_files[*]}"
