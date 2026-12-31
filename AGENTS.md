# QuestTogether contributor instructions

## Release film review

For each major or minor series, create a new playful short about the actual changes. Follow `RELEASING.md` and canonical LibChev's `docs/RELEASE_FILMS.md`. Before producing any new art, audio, animation or video, write the complete dialogue and scene directions in `release_film/script.md` and show Chev the draft. Run `python3 scripts/release_film.py draft`. Wait for explicit approval of that script, then run `python3 scripts/release_film.py approve-script <script-id>`. Repeat for script changes. Check the approved version with `python3 scripts/release_film.py check-script X.Y.0` before production. Render with `python3 scripts/deploy.py --film-preview`, share the exact MP4 and wait for Chev to approve that cut before running `--approve-film`. Publishing permission and film approval are separate. Retain one current runtime film, keep earlier notes and carry the film forward on patches. Keep the approved MP4 in the ignored review directory for the deployment worker. For each stable X.Y.0 release, verify the approved video in every localized Discord changelog channel before posting any written notes. Never include the MP4 in the game ZIP or repost it on patches.

## Player tips before publication

Before every release, including patches and prereleases, compare the actual changes since the previous release with `Features/Windows/Hints.lua`. Look for useful shortcuts, easily missed options and advice that has gone stale. Add or revise tips where useful, preserve existing IDs, localize all eleven languages and test the rotation. Skip filler. Follow `RELEASING.md` to record the review with `--tip-review updated` or `--tip-review unchanged`. Explain the decision briefly in the release handoff.

## Release-note authoring

- Author English and every supported language with the local subscription
  workflow in `scripts/author_release_notes.py`, or directly in the active Codex
  subscription session. The automated workflow uses `codex exec` and defaults to
  `gpt-6.1-sol`. It must verify saved ChatGPT login authentication and fail instead
  of falling back to API-key authentication. Do not call a paid model API, use
  API credentials, or copy login credentials to a remote runner for release-note
  preparation.
- Read the release's actual code and commit evidence. Establish the approved
  player-facing facts, prerequisites, defaults and limits first. Write each
  language independently from those facts and the relevant localized UI labels;
  do not translate finished English prose line by line. Review each language for
  natural wording and factual parity. Section topics must align; sentence order
  and bullet counts may differ.
- Follow `RELEASING.md`: the local authoring command exports context, writes
  `facts.json`, authors all eleven locales independently and reviews them. Manual
  authoring can export context with `prepare_release_notes.py context`. Use
  `finalize` to validate the complete reviewed draft before replacing canonical
  notes. Render Lua and Markdown with `check_release_notes.py --write`; preserve
  the existing release checks.
- Preserve authored history, approved English corrections, localized revision
  records, dates and illustrations. Historical changes use that release's exact
  tags and approved scope. Never import later features or reset corrected notes
  to older tag wording.
- Local automated authoring sends eligible code evidence, facts and locale
  terminology to Codex and uses the saved ChatGPT subscription. Deterministic
  context export, finalization and validation are offline. Start an authorized
  deployment with `scripts/deploy.py`; it runs validation, packaging and
  publication locally in sequence through `scripts/release.py` in a detached
  user service and an isolated checkout, so work can continue in the source
  checkout. Use the deployment's local status/logs and explicit resume command;
  do not add GitHub Actions workflows or wait for remote validation. The local
  `scripts/validate_release.py` checks the exact release tag before publication.
  The local publisher uploads separate Forever and Retail/Classic files to
  CurseForge; the old single-file packaging webhook stays disabled. Only Forever
  declares the required QuestieDB download relation. Do not poll CurseForge
  review or validate its remote content. Publishing consumes
  reviewed canonical notes; authoring notes alone does not authorize a release.

Use the active session for UI catalog wording as well. The optional UI translation
API utility is separate paid tooling and is not part of the release-note workflow.

## Runtime architecture

- Never enable or disable a feature by comparing the WoW client version, build
  number, or interface number. Use the actual required API capabilities and
  security/ownership contract. Version/build values are diagnostics only.
- Client-family distinctions are permitted where data or behavior actually
  differs. Provider dataset validation and wire-protocol compatibility are not
  client-version gates and must remain explicit.
- Keep restriction gates as narrow as the evidence supports. A documented API
  rule, reproduced taint problem, or actually inaccessible value can justify a
  guard; a hypothetical risk cannot justify disabling otherwise working
  features. Fix the specific failing operation instead of broadly deferring
  unrelated work. Do not equate a visible window with a native restriction.
- Runtime state has one owner and is initialized once per instance. Getters
  must not repair or migrate unrelated state. SavedVariables migrations belong
  exclusively at profile/database boundaries.
- Keep native access behind guarded adapters. Required QT dependencies must be
  explicit; do not silently skip missing mandatory services.
- Preserve the native security, cancellation, privacy and freshness contracts
  when refactoring. Tests and previews own their state and must never inherit
  live mutable state or replace Blizzard APIs in game.

- QT warnings and errors belong in the bounded debug log, never automatic chat
  output or error popups. Record caught failures through the diagnostic helpers;
  do not forward them to the native error handler. Keep ordinary announcements,
  help, and action confirmations separate from diagnostics.

## Building reactive features

- Start with `docs/FEATURES.md`. Use `python3 scripts/new_feature.py Name --depends Owner` for a new feature. Keep its entry in `Features/Name/Feature.lua` and declare direct dependencies there. Add only the state, selector, effect or view files it actually needs. Register them in the TOC.
- Each state item has one writer. Use a private store and expose commands and read-only projections. Publish a changed topic from its owner. Subscribe to direct inputs and repaint just the affected controls. Keep configuration changes atomic. Preserve the synchronous boundaries for native input, secure actions, privacy and cancellation.
- Use the embedded LibChev runtime for subscriptions and deferred work. Use a stable job key, the earliest relevant deadline and an explicit wake when work appears. Park when inactive. Bind external resources to the feature lifetime with `Own`. Never add an independent ticker, a blanket refresh pass or a client-build gate.
- Put new native access in `Native/` and capability-check it. Update `scripts/feature_policy.json` for new owned state. Document and test any necessary new driver exception with its precise start and stop conditions. Never increase a count simply to get a check to pass.
- Run `python3 scripts/check_features.py` and `python3 scripts/test_features.py` as part of local validation. Exercise the affected feature, cancellation, isolated instances, profile changes, and a repeated-event workload. Verify packaging and keep live results separate.
- Make shared runtime changes in canonical LibChev first, test them and vendor the same immutable commit into each consumer. Keep the namespace, store, clock and callback lifetimes local to each addon.
