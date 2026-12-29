# Building a reactive feature

Start at the live TOC. `Core/Bootstrap.lua` creates the namespace. `Core/Runtime.lua` adapts the host clock and collects definitions. Each `Features/<Name>/Feature.lua` declares direct inputs and registers a `start(scope, host)` function. `Core/Lifecycle.lua` starts the graph when the host is ready. Dependencies start first. Cleanup runs in reverse order.

## Follow a working example

In QuestTogether follow `Quests/Feature.lua` → `QuestLog/Feature.lua`. A successful snapshot commit publishes a revision. A selector reads that revision and the quest log requests a paint only when open. `Focus` consumes the same source. A closed view can release its own interest without cancelling the party cache.

In ChocolateBars follow `Devices/Feature.lua` and `Spells/Feature.lua` → `HUD/Feature.lua`. The committed enabled flag controls the active HUD. Two cooldown events before a drain cause one targeted effect. Range work owns one deadline while relevant assignments or a flyout are visible.

## Add a feature

From the addon root, run `python3 scripts/new_feature.py ExampleFeature`. For a consumer, append `--depends Quests Party` in QT or `--depends Devices Spells` in ChocolateBars. The generator checks the graph, creates the entry point with a private boolean store, writer and reader, then registers it before lifecycle startup. It refuses an existing directory. Replace the example boolean with a real input. Keep the implementation in the entry until a separate `State.lua`, `Selectors.lua`, `Effects.lua` or `View.lua` would make ownership clearer. Register each new file once.

1. Handle input in the owning feature. Validate native values in an adapter. Commit related state together with `f.runtime:Batch(function() … end)`. A store setter returns false on an unchanged value. Use a scalar revision for an existing large index, advancing it only after the transaction succeeds. Never expose a writable backing table.
2. Derive a value once per revision with `f:Select("Owner", "topic", project)`. Listen with `f:On("Owner", "topic", fn)`. Declare every direct source. Signal from its writer with `f:Changed("topic")` when there is no scalar store. Publish specific changes rather than invalidating the entire UI.
3. Use `f:At(key, absoluteSeconds, fn)` for the earliest deadline and `f:After(key, delaySeconds, fn)` to replace a deadline. The effect receives its scope and the sampled time. Use `f:Cancel(key)` on early retirement. A callback scheduled during a drain runs on a subsequent turn. A notification chain cannot revisit a listener. Keep long work resumable.
4. The scheduler owns its jobs and subscriptions. Use `f:Own(cleanup)` for additional resources such as borrowed callbacks, handles and methods on the host. Check session or profile identity before committing external replies. Preserve immediate restrictions, input and revocations even if a view updates later.
5. Keep provider integrations, database migrations and rendering separate. Put shared visual controls under `UI/Components` and theme data under `UI/Themes`. No feature reaches into another addon's runtime.

## Party state and views

Party owns summary replacement, entry changes and detail installation in \`Features/Party/QuestState.lua\`. Treat the record returned by \`GetPartyQuestSyncMember\` as borrowed. Use the owner's commands for changes. A summary revision covers ownership, title, readiness and shareability. The separate per-quest detail revision covers counters. A counter notification never certifies a whole quest log.

Use \`AcquirePartyQuestProgress\` and \`ReleasePartyQuestProgress\` with a view-owned lifetime. Render via \`GetPartyQuestEvidence\` so expiry, recovery and readiness agree between the log and tracker. A changed counter queues the affected member and quest. A changed layout, ownership or session requires a full render. An unmounted view must leave the party's background interest intact.

Only a group peer advertising support gets batched background requests. Interactive reads retain their own lane. Request and reply carry a matching summary revision. The sender reads each native counter and stores at most one bounded encoding per quest for the lifetime of that revision. A short unchanged marker requires an exact match older than or equal to the request's lowest certified counter version. Missing or changed rows use full data. Unreturned rows remain eligible. Recheck generation, event order, membership and view interest before applying results.

## Review and test

Run `python3 scripts/check_features.py` and `python3 scripts/test_features.py`. The release validator runs both checks. The policy lists named state owners, audited native calls and the bounded frame work that must remain synchronous. Checks combine declarations with Lua 5.1 bytecode for undeclared globals, simple record aliases, member queries and direct writes. Review indirect table escapes and dynamic dispatch by hand. Add new platform globals to the policy only after verifying the adapter and a negative test.

Prove the effect occurs on a real change, coalesces under a burst, stops on hide or disable and ignores a callback from an earlier lifetime. Exercise a second instance. Use the private packaging tools after manifest changes. See [performance measurements](PERFORMANCE.md) for repeatable workloads and the limits of offline evidence.
