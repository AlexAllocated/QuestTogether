# QuestTogether architecture

Start with the [feature guide](docs/FEATURES.md) and [performance review](docs/PERFORMANCE.md). The live TOC is the load manifest. Each `Features/<Name>/Feature.lua` is the entry point for one lifetime and its subscriptions. Domain files in that directory implement the commands, projections, external effects and views.

## Runtime contract

1. `Core/Bootstrap.lua` composes one instance. `Native/` owns guarded adapters. `Core/EventHandlers.lua` and public entry points deliver native, network and user inputs to the appropriate owner. Registration stays side-effect free until startup.
2. Validate input and commit through the owner. Settings transactions revoke access synchronously. Quest commits publish the new snapshot revision. The party owns remote data for as long as membership permits. Closing a view releases only its subscriptions.
3. The private LibChev runtime coalesces keyed work and schedules affected consumers in dependency order. New work queued from a callback runs on a later drain. A listener reached twice on the same notification path cannot repeat indefinitely. Step budgets are cooperative. Long native operations cannot be preempted.
4. `Core/Runtime.lua` arms a cancellable native timer for distant deadlines and a frame callback for near deadlines, frame sampling or active geometry. Without a cancellable timer it checks the clock on a frame callback. `WatchFeature` registers a named effect with a next-deadline function or an external reconciliation interval. A nil deadline parks the effect until `WakeFeature`. A guard alone skips the body and leaves the schedule intact.
5. Stop cancels pending timers, jobs and subscriptions. Scope cleanup restores owned UI and unregisters external resources in reverse order. World, session and request generations independently guard late replies. The host retains public API compatibility. Mutable addon-level indices used by existing services are internal to their declared owner.

| Feature | Input and ownership | Visible effect or retirement |
| --- | --- | --- |
| Settings | Validated profile and effective policy changes | Revoke first, publish affected topics together |
| Network | Session, ingress, mesh interests, requests and transport credit | Resume unfinished work, retire unavailable routes and expire ownership |
| Party | Roster, quest summaries, objective entries, refresh deadlines | Reuse cached data for both quest views and invalidate on membership change |
| Quests | Local log snapshot, chains and starter items | Publish a committed revision and track native data deadlines |
| QuestItems | Carried bags, quest membership and character-local item associations | Rescan changed bags, check settled removals and invalidate stale reviews |
| QuestLog | Snapshot, party progress and view lifetime | Queue a render only for an active comparison |
| Focus | Shared quest data, follow intent and tracker geometry | Reuse tracker rows, follow visible blocks and retire borrowed tooltip state |
| Locations | Position, visibility evidence, presence and stream leases | Bound discovery, publish eligible position changes and prune expired data |
| Maps | Location, roster and settings changes | Separate membership checks from active pin geometry and hover work |
| Announcements | Quest and network signals | Order the announcement channel and resolve pending loot |
| Nameplates | Unit lifecycle, quest and appearance changes | Update affected unit presentations and release reused plates |
| Audio | Preferences and playback or thank-you triggers | Process pending work and clear it on stop |
| Windows | Tooltip visibility and owned UI lifetimes | Arm chat tooltip updates on link entry and stop on departure |
| Controller | Navigation policy and map or tracker context | Refresh relevant surfaces and retire unavailable controls |
| Diagnostics | Opt-in session and aggregate metrics | Sample during a test and stop on results or cancellation |

`scripts/check_features.py` enforces the graph and the explicit exceptions in `scripts/feature_policy.json`. The existing safety checks in `scripts/check_architecture.py` cover additional addon-specific boundaries. The sections below describe the domain contracts these owners preserve.

## Ownership

| Component | Owns | Does not own |
| --- | --- | --- |
| Core / Lifecycle / EventHandlers | Addon composition, initialization, event routing and quest lifecycle orchestration | Native adapter implementations, profile effects, live classification caches |
| NativeAccess / NativeQuestValues / NativeChat / NativeUnits / NativeQuests / NativeMap / NativeUI | Shared guarded access and domain-specific native adapters | Feature state, policy or client-version admission |
| HotPathState | One complete transient store per instance, explicit resets and retained cleanup handles | Profile migration, legacy aliases or getter-time repair |
| SettingsCatalog | Defaults, value validation and shared setting descriptions | Profile persistence, widgets or effects |
| Settings / SettingsEffects | Profile storage and migrations, validated atomic edits, ordered revocation and effect dispatch | Duplicated option definitions or widget construction |
| Presets / PresetWindow | Ordinary option bundles, account first-run/default selection and an owned chooser | Runtime feature policy keyed to preset names or profile reset |
| FeatureOptions | Shared presentation and sharing predicates, public-channel retirement | Preset-specific runtime behavior or another network controller |
| Core/Runtime | Feature lifetimes, deadlines, cancellation and budget accounting | Individual feature caches or wire codecs |
| Audio | Cue catalog, per-profile sound preferences, bounded suppression and QT-owned playback handles | Shared game sound settings, other addons' sounds or a delayed notification queue |
| AutoThanks / AutoThanksNative | Readable local buff observations, bounded gratitude delay/cooldowns and directed native emotes | Network-triggered reactions, target selection, combat-log access or foreign aura storage |
| QuestItems / ReviewPages | Compare item IDs to native quest evidence, observed removals and compatible Forever QuestieDB records. Keep associations for up to 256 quests per character. Treat the bag quest-item marker as a scan hint. Reserve “In use” for an identified active quest. Build the Forever item index once per runtime when quest items appear, in slices of up to 40 quests, even if the item record already names a quest. Reclassify cached stacks on completion. | Only a direct confirmation can submit a single stack. Re-read the entire current log and compare the reviewed slot, GUID, link, count and quest evidence. Never retry deletion or accept a native confirmation. |
| QuestStarterItems / QuestStarterItemsNative | Explicit self-loot observations, bounded bag-data retries and native quest-starter classification | Inventory-change announcements, quest acceptance or a maintained item database |
| DataBroker | Optional toolbar launcher registration, copied display fields and click routing | A bundled library, display-owned frames or another minimap button |
| HotPathRuntime | Explicit timing, work classes, owner cancellation and restriction gates | Quest or presentation policy |
| QuestObservations | Quest-log acquisition, confirmed classifications, complete snapshot publication | Area entry/exit history or announcements |
| TaskArea | Reducing observations into world/bonus area state and announcement diffs | Native quest-log/classification reads |
| PeerState | Observation source, sample time, lifetime, field/epoch admission and commit | Domain payloads, private coordinates, presentation |
| PeerLifecycle | Reasons for departure, expiry and ignore retirement; invoking domain hooks | Editing another feature's internal tables |
| CommunicationCoordinator | Typed submissions, request correlation, audiences, policy checks, source revisions, cancellation and session fences | Feature consent decisions, native sends, arbitrary serialization |
| CommsProtocol | Operation catalog, bounded schemas, route declarations, envelope and length-prefixed codecs | Feature scheduling loops or domain caches |
| Transport | Single native adapter, bounded queue, fairness, pacing, native outcomes and exactly-once tickets | Geographic policy, remote delivery guarantees or feature authorization |
| CommsTransfer | Shared fragmentation, atomic assembly, bounded repair, retained response replay and aggregate payload budget | Domain snapshot installation or diagnostic consent |
| GeographicComms / NearbyStreams | Current/viewed interests, subscriptions, discovery policy and owned state/movement producers | Another native queue or rewriting received feature caches |
| QuestCompareCommunication / PingCommunication | Domain request premises and response construction | Wire encoding, fragment pumps or independent timers |
| DeveloperAnnouncements | Signed developer subscriptions, diagnostic consent, mirror audiences and paced private location publication | Normal announcement filters, private location storage or a separate transport |
| PartyQuestSync | Small-party lifetime, atomic quest-list snapshots, exact revisions, lifecycle replay and paced background interests | Window visibility, native sends or independent timers |
| PartyQuestProgress | Party-owned remote objective snapshots, ordered announcement deltas, per-peer detail requests and shared PQL/HUD subscriptions | Display filtering, independent polling, or assuming objective indices match across players |
| QuestProgressStyle | Shared rounded detail sections and objective progress bars for PQL and HUD | Quest state, requests, or window lifecycle |
| QuestFocusWindow / QuestFocusTooltip / QuestFocusPresentation / QuestFocusEditMode | Party Objective Tracker HUD, native focus/tooltip observation, local detail reads, owned Edit Mode controls and revert baseline | Blizzard tracker rows, shared native layout registries or a separate objective cache |
| PartyFocusIndicators | Clickable class-colored party-focus dots and hover tips beside native quest buttons; bounded read-only block lookup and owned overlay geometry | Native tracker scripts, text, pools or layout; another focus store or network request |
| QuestCompare | Atomic party log assembly, local snapshots and negotiated revision reuse | Native UI mutation or independent transport pumps |
| QuestChainProviders | Optional public QuestieDB/native adapters, scheduled relationship indexing, on-demand metadata and atomic generation-scoped snapshots | Provider internals, copied databases, active-log evidence or eligibility policy |
| QuestChains | Derived graphs, distinct relationship semantics, partial/cycle state and evidence-based prerequisite evaluation | Native/provider reads during rendering, active-log membership or guaranteed availability |
| QuestCompareChains | View-owned chain lifetime, group identities, spoiler-safe cached rows/actions and chain history interests | Certified active-log entries, another window/input engine or native waypoint ownership |
| QuestChainGiver | View-owned temporary starter-location preview through the existing map overlay pool | Saved user waypoints, quest focus, following or provider reads |
| QuestCompletion | Bounded visible/chain-owned character-history interests, evidence age and completed/absent classification | Account-wide completion, full history broadcasts or static quest relationships |
| QuestSharingResults | Exact native share-result matching and recent per-player explanations | Guessing which quest a native result belongs to |
| QuestComparePresenter / QuestCompareInteraction / QuestCompareWindow | Shared stateless PQL presentation methods, column geometry and owned rendering | Live-state fallback in previews or global key bindings |
| NameplateAccess / NameplateQuests / NameplateDecorations / PersonalBubbles / AnnouncementBubbles / Nameplates | Guarded frame access, quest evidence, decorations, personal placement, playback and lifecycle reconciliation in separate facets | Fixed startup guesses, duplicate transient stores or native-frame state |
| PartyFocusController | Manual and automatic party-leader following, missing-quest fallback and confirmation policy | Party networking, persistence policy or preview fixtures |
| PartyNavigation / QuestComparePreview | Live/preview adapters, persistence and ownership of native focus | Copies of the following state machine or repair of another controller's fields |
| QuestCompareChainPreview | Read-only real log and provider adapters, private asynchronous chain sample and simulated teammate evidence | Live PQL/provider state, native focus/follow/waypoints, saved completion or simulated packets |
| Hints | Local tip catalog, capability eligibility, account-wide no-repeat pool, startup display and whitelisted navigation links | Network announcements or implicit setting changes |
| PlayerNotes | Private full-name annotations and their owned editor | Peer state, profile copies, diagnostics or network payloads |
| RecentCompanions | Bounded private history from actual group membership and its owned list | Nearby discovery, online status, profile copies or network payloads |
| ObjectiveAnnouncements | Bounded local objective burst aggregation before publication | Remote-event rewriting, native quest reads or a separate timer |
| PlayerDetails | Active hover interests, metadata refresh and roster fetch coordination | Tooltip drawing or an independent timer |
| PlayerPhases | Short-lived native phase evidence and bounded experimental nearby comparisons | Target mutation, arbitrary-name targetability guesses or inferred mismatches from absent units |
| PlayerPresence | Player recognition, bounded version/tooltip records, partner stream acceptance and retirement | Native nameplate mutation or transport-envelope ordering |
| PlayerPlates | Plate visibility decisions using accepted presence evidence | Network record ownership or partner message handling |
| PartyVisuals | Shared party identity, validated rosters, partial membership evidence and freshness-aware member lookup | Tooltip-specific membership inference or manufacturing peer presence |
| Keybindings | Fixed player actions delegated to existing feature operations | Key assignment, binding overrides, native input state |
| OwnedUI | Guarded owned-region access and a durable cleanup queue | Permission to modify Blizzard-owned frames |
| HUDEditDialog | Shared owned Edit Mode selection artwork and settings shell, native slider wiring, layout and theme | Feature selection, values or revert policy |
| WindowController / WindowLayout / WindowTheme | Window visibility and dismissal, geometry, chrome respectively | Quest-specific dialogs or protocol sessions |
| QuestDetails | Bounded copies of native quest-tooltip text and an owned reader session | Native tooltip mutation, quest selection, or peer requests |
| QuestDialogs | Focus/share-related presentation and callbacks | Window geometry rules |
| PlayerTooltipPresenter | Shared player tooltip content and measurement | Map projection or marker allocation |
| MapOverlayPool | Surface attachment, marker reuse, retirement and shared focus shading | Player/waypoint content, route or visibility policy |
| MapLocationPresentation | Projected world-map clustering/expansion and temporary player selection | Accepted observations, consent, location sampling or native map mutation |
| MapOverlayControls | Saved world-map overlay visibility, owned toggle and legend | Sharing, subscriptions, minimap visibility or accepted observations |
| LocationPins / PartyWaypointPins | Domain-specific pin placement, visuals and actions | A second tooltip renderer or marker pool lifecycle |

## Data and time contracts

- Quest-focus following retains its per-character target when the followed
  player selects a quest absent from the local log. It exposes a waiting status
  without opening a modal or changing current navigation. The shared controller
  rechecks ownership on its existing runtime cadence and on fresh peer focus,
  then applies the current shared quest without another Follow action. Reload
  recovery still requires fresh peer data; departure, ignore, raid conversion
  and disable clear intent, and explicit navigation keeps its existing
  confirmation policy. While waiting, native quest pickup/turn-in selection
  changes establish a new local baseline without cancelling follow intent; the
  same applies when the previous focus is no longer in the local quest log.
  A manual native focus change remains selected while the stop-follow dialog is
  pending. Follow application pauses until the choice is resolved: acceptance
  keeps the selection and stops following; cancellation resumes the latest
  eligible peer focus. Superseded choices cannot change a newer selection.
  Newly accepted quests carry bounded, quest-specific correlation tickets.
  Matching one pickup consumes only its own ticket; other pickups retain their
  original deadlines. A readable native sample can match that exact quest even
  when a coalesced tracking event preceded the changed value. Unrelated choices,
  consumed tickets, and explicit QT focus actions retain confirmation behavior.
- PQL and POT subscribe to party-owned quest data. Small parties bootstrap and
  conditionally refresh quest lists every 30 seconds without an open window.
  Background detail acquisition progressively warms every member's log; visible
  quests take priority, then unsampled quests (shared quests first). Background
  repair has a 120-second cadence; visible detail uses 30 seconds, with a five-second
  minimum between attempts. The Party feature owns the next refresh deadline.
  Background summary/history/detail requests serialize per peer and party detail
  starts are paced to at most two per second. Explicit Refresh replaces a pending
  summary and can pass other pending reads, with repeated refreshes coalesced to
  at most one full request per peer every five seconds. Native accepted/already-on-
  quest share results use this same refresh path without inferring a quest ID.
  Accepted data stays visible while the header shows Loading for that refresh.
  A QCMP scheduling hint puts background requests and replies in the background
  traffic class; the coordinator applies it within protocol 3.
  Closing or changing views only detaches their callbacks. Pending requests and
  accepted data survive; departure, ignore, profile/world changes and disable
  retire the party lifetime. Up to four remote logs of 100 quests are warmed;
  objective storage is capped at 128 records per peer. Detached extra records
  expire after 120 idle seconds once any pending request has settled. Raids and
  comparisons outside the small party retain on-demand fetching.
  Comparison requests, deferred response preparation and receiver callbacks
  retain their originating profile and cannot resume under a replacement profile.
  Refresh failures retain accepted data rather than reverting to Loading.
  Incoming announcements update cached rows before chat
  filters or delayed title rendering. Ordering is per sender/objective with quest
  lifecycle barriers. Events observed during a snapshot transfer are replayed over
  its baseline so a delayed reply cannot roll progress backward. Changed objective
  wording retires unverified sibling rows until a detail snapshot repairs them;
  indices are never matched across different players or languages.
  A complete summary fences overlapping detail replies while retaining accepted
  objective progress when summary fields are unchanged, and announcements
  received during summary assembly are replayed before installation is exposed.
  Shared detail rows fall back to certified quest status when there are no
  objective counters; an empty list never establishes readiness or completion.
  Their separate `questStatus` also drives each POT member header's status
  artwork. Known readiness survives pending objective-detail requests; pooled
  objective rows never inherit member icons. Native atlas selection/fallback
  is shared with PQL through `QuestProgressStyle`.
- The Party Objective Tracker has one profile-owned display mode: hidden, focused quest,
  hovered quest (default), or focus and hover. The combined mode follows local
  native quest focus (including party-follow changes), temporarily previewing a
  hovered Blizzard tracker quest through
  bounded read-only mouse/ancestor inspection. Hover never changes native focus;
  leaving falls back to focus or hides when neither exists. Local quest-log
  events refresh its own objectives without remote
  polling. Geometry is profile-owned under `windowLayouts.questFocus`. Its height is a
  maximum (600 by default): the managed placement frame retains that size while
  a top-anchored content panel shrinks to its rows outside Edit Mode. Overflow
  scrolls at the maximum; automatic shrink never writes saved geometry. Default
  placement samples Blizzard tracker and outer NineSlice geometry read-only and anchors QT to its
  inward-facing top corner without an additional gap. The profile option
  `questTrackerSnapToBlizzard` defaults on. While enabled, corner resizing is
  disabled; size sliders remain available. Dragging away disables snapping and
  restores corner resizing. Enabling snap replaces
  the manual position; disabling it allows dragging from the current location.
  Save/Revert include this option, and Reset restores docking. No anchors or state are written onto Blizzard frames. Opacity
  affects the backgrounds, with faint player sections retained at zero and text
  staying opaque with contrast suited to transparency. Player sections retain their
  class-colored fill at a constant 25% opacity, independently of the background
  slider. The optional solo-visibility rule uses actual group membership, defaults
  on, and never hides the Edit Mode preview. Its checkbox in Groups & Sharing
  and its Edit Mode checkbox read and write the same profile option. HUD Edit Mode
  shows an owned placement preview; selecting it opens the same themed settings
  shell as the personal bubble, with display mode/width/height/opacity controls and
  Save/Revert/Reset actions. Changes apply automatically. Save/revert
  baselines remain QT-owned, and temporary native Edit Mode hides preserve them.
  No rows, pools or settings are injected into Blizzard's objective tracker.
  Already-received progress uses the unblocked `quest_focus_presentation` work
  class: the renderer checks every owned region, uses the cached title and
  updates text/layout even during combat. Window creation, scrollbar controls
  and Edit Mode wait for their normal safe boundary; native reads depend on
  actual data accessibility. Local
  announcements enter that same progress reducer before local chat/bubbles;
  a later quest-log read repairs the rest of the local snapshot.
  `QuestFocusPresentation` owns eased movement, fades and delayed hover dismissal.
  The managed root keeps the saved focus geometry; only its visible child panel
  moves beside the hovered block, top-aligned on its left like the native tooltip,
  with a right-side fallback and screen clamping. Focus snapping applies
  only to focus/both modes. Hover replaces the exact matching, accessible native
  quest/campaign tooltip regardless of snapping; item and reward tooltips stay
  untouched. Mouse and controller hover use the same current block geometry.
  Read-only active-block hit testing includes noninteractive objectives while
  excluding native focus and item buttons and their children. Background-only
  hit testing never reads through another window. Switching to a non-hover mode rebuilds a previously suppressed native tooltip
  through its header handler only if that exact quest/header is still hovered
  and no other tooltip has claimed the display. Stale tooltip contents are never shown. Native enter events schedule a fresh read; the runtime
  observer reconciles leaving. Focus changes retire old model interests immediately
  but retain the old pixels until faded, then render the current model and fade in.
  Hover transitions move the same panel, returning to the focus position on leave
  or fading out after a short delay when no focus is available. Reduced motion and
  Edit Mode use immediate presentation. Disable/profile changes retire animations.
  Hover panels do not capture mouse input; static panels retain scrolling.

- Native tracker party-focus markers use `GetPartyQuestFocusID` for up to four
  other members of the current small party, independent of following and POT
  visibility. `Focus` samples those rows and refreshes geometry;
  the marker view reacquires visible native quest blocks through the read-only
  `GetExistingBlock` lookup. Each member gets a clickable class-colored dot to
  the left of Blizzard's quest-focus button, with a tooltip identifying whose
  focus it represents. Members sharing a quest form a spaced horizontal row.
  Unfollowed members use a thick class-colored ring with a transparent center;
  the followed member uses a filled circle in the same class color.
  A class-colored chain link replaces the ring for a member following the local player, using
  the shared navigation query and its existing ordering, expiry and membership
  rules. Matching quest IDs alone never establish a follow relationship. The chain
  occupies the same slot and hover/click target, without shifting nearby markers.
  It takes visual precedence if a transient snapshot contains both follow directions.
  The owned frames are parented to UIParent and positioned
  with sanitized coordinates; they never alter native layout, pooling or
  gamepad navigation. Clicks request a follow confirmation; the user can save a
  per-profile preference to skip it. Delayed clicks and dialog choices recheck
  identity, membership and lifetime. Hidden, recycled, sliding
  or unreadable native rows and retired focus observations hide their markers.
  Focus dots, follow rings and chains track the native row's strata and frame
  level so ordinary windows can cover them. Their separate hover tooltips and
  focus confirmation dialogs remain on their appropriate overlay layers.
  POT stays on the LOW strata behind ordinary windows and tooltips. Quest-hover
  docking avoids overlap through placement rather than raising its display layer.

- Recent companions are recorded only from the sanitized current group roster,
  including non-QT members. The private `db.global.recentCompanions` store is
  scoped by client, region and naming model, plus realm on non-regional clients; it retains at most 100 entries
  for 90 days. Leaving a group stamps the previous roster before replacement.
  Departure stamps require the exact roster observed in this enabled world
  lifetime; re-entry reads the native roster again, never renewing a stale one.
  Profiles do not copy the history, and neither network nor diagnostic payloads
  include it. Removing an entry suppresses re-recording until that member leaves
  the current group. The list does not imply that someone is currently online.
- Local objective increments have one fixed half-second deadline per quest
  lifetime and objective identity. The newest captured event replaces the older
  pending one before all outputs (wire, local chat, bubbles and non-QT party chat).
  Finished objectives and quest milestones flush in order; removal, stage changes,
  profile changes, world departure and disable retire obsolete work. The shared
  owner-bound scheduler handles the deadline; unknown objective facts publish
  immediately rather than guessing how to combine them. Sender wording stays intact.
- World-map clusters are formed after projection within 24 UI pixels, with stable
  player membership. Clustering is enabled by default and can be disabled in Player
  Locations without affecting sharing or discovery. Hovering a cluster shows up to six
  cached player rows through the shared tooltip renderer, including individual status
  icons and party groups from the shared party query. Clicking opens the smallest
  native map that geographically contains every member, including overlapping
  city/zone maps, without changing canvas magnification. At the
  deepest shared map, clicking expands up to 12 player
  dots with the existing player tooltip and actions. Large clusters page with the
  mouse wheel over the count marker.
  Individual player tooltips use the same white party outline, badge and total
  count around known roster members; solo players have no party decoration.
  Groups larger than five show the leader and the hovered player, once each,
  within that outline while retaining the group's total count.
  Summary-only and unknown party evidence remains labeled until a roster is known.
  Moving player markers keep updating beneath a stationary pointer while their
  tooltip remains open at its original position. A separate hover identity keeps
  pooled pins from changing the tooltip's subject; cluster summaries retain the
  acquired members and remove anyone no longer eligible for display. Moving the
  pointer away, closing/changing the map or losing visibility ends the hover.
  Secure minimap targeting still requires the actual marker under the pointer;
  a retained tooltip never preserves an old click target or cluster click hint.
  Its independent secure button mirrors the marker or menu row's display layer
  so an overlying window also covers the invisible click target.
  Retiring that button uses native object-specific protected-function permission,
  independently of the policy against new actions. The synchronous restriction
  event retires it before activation where permitted; combat retains its secure
  hide driver. A denied native cleanup is retried without a stale logical owner.
  Nearby phase decoration first uses readable native identity and explicit phase
  evidence from target, mouseover, focus, nameplate and current-group units. Each
  one-second scan replaces this local evidence; it expires after two seconds and
  does not require a peer reply. Known native results avoid redundant comparison
  requests and take precedence over older peer observations. Only actual visible
  players enter shared visibility samples. Missing or restricted native units do
  not imply a different phase. The existing experimental NPC comparison remains
  the fallback, with its uncertainty distinguished in the player tooltip.
  A navigation click automatically expands an identical cluster on the destination
  map. Its two-second intent is consumed once and is cancelled by membership,
  map, profile or enabled-lifetime changes; split clusters remain individual dots.
  Hovering a world-map player, cluster or shared waypoint shades the map while
  keeping the marker hosts and their children above the shade. The shared overlay
  owner fades unrelated markers separately; focused markers retain full opacity.
  Player focus includes visible party
  members. Hover shading never stacks with the expanded-cluster shade; leaving a
  marker restores the existing expansion emphasis, if any. Minimap hovers do not
  shade the world map.
  Expansion owns only a cluster identity, page and geometry signature; positions are
  display offsets connected to accepted coordinates, never new location observations.
  Hiding/changing the map, geometry or membership, disabling clustering, profile changes
  and Find on Map retire expansion. Minimap pins remain individual.
  The Maps feature follows world-map canvas geometry each frame. Same-map
  zoom and pan only reposition admitted player and waypoint markers; peer queries,
  clustering and communication retain their sampling cadence. Map-level changes
  rebuild the map overlays immediately, and unavailable geometry hides old markers
  until the new map is readable. Marker sizes and clipping remain in viewport pixels.
  Existing minimap player dots also follow the viewer's position and facing each
  frame, including peers without stream leases and authorized private dots. This
  pass rechecks visibility and freshness, reuses fixed world-coordinate conversions,
  and leaves membership, tooltips and network sampling on their normal cadence.
  Pure cached projection needs no repeated native restriction poll; each native
  write retains a fresh guard and the pass rechecks policy after callbacks. A
  failed write retires the presentation rather than caching uncommitted geometry.
  Stationary stream samples reuse a private immutable presentation row only while
  their base observation, metadata, coordinates and sample time still match.
  Stream interpolation never changes baseline freshness or sharing consent.
  The world-map QT button toggles all QT player and waypoint overlays together.
  Its per-profile preference defaults on and does not affect the minimap, sharing,
  filters or discovery. Hovering the button shows the map legend without changing
  map shading or marker emphasis.
  Location age never changes marker brightness. Normal source-freshness expiry
  still removes old observations; dimming reflects interaction state only.
  Find on Map and left-clicking a world-map dot share one 60-second green selection
  at the player's actual location, outside its cluster. A new selection replaces
  the previous one; right-click menus leave it unchanged. Left-click opens the
  deepest containing map, or the player menu when already there. Selection survives
  viewed-map changes but closing the map retires it. Find may temporarily reveal an
  otherwise filtered non-LFQP player and restore overlay visibility, but never changes
  saved player filters or sharing preferences, revives expired coordinates or reveals
  a hidden diagnostic location. Clicking a visible dot preserves its visibility rules,
  including developer-only diagnostic rows, through the existing visible-row query.
  Own-party positions remain native. `PartyMapRoster` reads a bounded current
  native roster without persisting coordinates or claiming QT presence.
  `PartyMapPins` uses a QT-owned bare `UnitPositionFrame` for world-map class dots,
  verified VIP stars and developer gears, including members without QT. The
  engine positions these units; no additional position loop or network request
  is introduced. This separate passive overlay does not cluster party members
  or replace map input. Hover identity is revalidated against the native token.
  Check map visibility and a nonempty roster before observing the native group
  pin, so solo play needs no hook on that pin.
  `PartyMapNative` alone suppresses/restores native party/raid artwork through
  the primitive-only secure appearance delegate, never a shared provider table.
  It requires the readable, trusted secure appearance delegate; clients without
  that capability retain native markers. Native visibility settings, the self arrow and minimap remain
  unchanged. The existing runtime and shared owned-UI cleanup own refresh and
  restoration, including disable, restriction and roster-token reuse. Unknown
  capabilities/incomplete rosters retain native markers; delegate failure stops
  further takeover until reload. The provider, map canvas, unit-position secure
  delegate/XML and map API contracts were source-compared and are unchanged in
  70938. Basic replacement, tooltip and overlay-off restoration passed live on
  70888; 70938 behavior, live combat and map transitions remain required
  acceptance checks. Profile replacement, restriction, withdrawal,
  ignore and departure retire selection through normal presentation refresh.
- Developer map identity comes only from the existing signature-verified announcement
  lease, checked against the peer session, departure and expiry. Authenticating that
  public identity is independent of diagnostic consent; private requests and mirrored
  announcements remain consent-gated. Verified developers use a class-tinted gear with
  normal player interactions. Only the local developer can query fresh diagnostic
  location privacy for the shared tooltip; received presentation flags cannot grant
  a badge or reveal diagnostic-only status to ordinary clients.
- Private player notes live in `db.global.playerNotes`, separated by client
  project, region and naming model, then canonical full player identity. They
  survive profile/character changes. Neither diagnostic exports nor any
  communication record may include notes or unsaved editor drafts. Presentation
  escapes markup; the editor keeps the complete bounded note.
- A completed active-log snapshot proves absence from that log, not completion
  history. Comparisons show `Absent` as "Not in log" until character-specific
  history establishes `Completed` or `Missing`. Repeatable quests never become
  permanently satisfied from a past completion. Active `Have`/`Ready` entries
  take precedence, and `Completed` does not mean ready for turn-in. Optional
  history fields distinguish active-log snapshots from completion evidence. Queries cover at
  most 32 IDs per request and 100 combined visible/chain interests, with bounded native work;
  source sampling time limits history freshness to 60 seconds. Viewport changes
  limit pending requests but retain fresh accepted history for the comparison's
  bounded active quest union plus at most 100 extra chain context IDs, so sorting
  a completed quest offscreen cannot make it appear absent again. Chain interests
  include the selected node and necessary prerequisites. Closing/replacing the
  chain retires its interests without stopping ordinary party sync. Ownership,
  expiry and snapshot invalidation still retire that evidence.
- Quest-chain preparation separates provider relationships, active comparison
  snapshots, character completion and derived requirements. Forever uses only
  public composed contract-4 QuestieDB reads for the Forever flavor; Retail
  preserves native line membership without treating order as a prerequisite.
  Scheduled bounded indexing publishes atomically, and metadata/locations are
  requested on demand. Hover, layout and scrolling consume cached presentation
  input. Open/Refresh replaces provider generations; native Retail data events
  refresh current requests. Session, profile, member, history, chain-instance and
  provider fences reject retired callbacks and actions. Derived group identities
  and merge aliases are session-only and never enter SavedVariables.
  Search/filters/counts remain based on actual active quests. Spoiler policy is
  applied before row, action, tooltip and accessible text is produced. Partial
  graphs retain missing/cycle/frontier notices and expansion controls; only a
  complete verified linear path can report exact progress. Starter browsing
  creates only a temporary owned map marker; an explicit waypoint action uses
  existing navigation/confirmation policy. [QUEST_CHAINS.md](QUEST_CHAINS.md)
  documents the player-facing capability and evidence limits.
- Collapsing columns changes only session presentation. All members still
  participate in readiness, missing-quest and sharing calculations. Keyboard
  navigation follows opening/list-click focus and uses a temporary owned input child;
  edit focus, menus, outside clicks, restrictions and hiding retire that child.
- Native quest-sharing messages have recipient identities but no quest IDs.
  Their recent localized explanations are labeled as the player's latest share
  result. They never change a particular QT request to accepted. QT's own
  request responses may include an optional, validated failure reason code.
- Active player hovers immediately display cached metadata and register an
  interest. `Locations` renews or retries deduplicated metadata and
  full small-party roster requests; rendering does not pump requests. Hidden,
  replaced, ignored or departed hover targets retire the interest. Full rosters
  cover parties of up to five; raids retain the existing size-only summary.
  Transfer-aware request deadlines are authoritative for fragmented rosters.
  Interrupted hover metadata can retry after a short cancellation cooldown.
  Partial metadata with no accepted progress or correlated responder liveness
  for 90 seconds is retired before requesting a fresh snapshot; healthy
  transfers retain the original request and its absolute deadline.
- Player hovers, cluster grouping and party highlighting resolve membership
  through `GetPlayerPartyVisualInfo`. Direct observations retain their sender
  and sampling lifetime; a bounded membership index lets every confirmed
  member reuse the same validated roster. Partial known members remain
  distinct from a complete roster and do not suppress a needed roster fetch.
  Newer conflicting membership, departures, ignores and expiry retire the
  corresponding evidence; reading a roster never renews its source or creates
  QT presence for its members. A newer validated roster also disproves older
  overlapping membership reported by another party. Reload persistence uses
  the same resolved evidence, including solo and grouped-with-unknown-size facts.

- A native API wrapper validates foreign values before copying primitive data
  into addon-owned state. Unknown is distinct from explicit `false`, empty and
  removed. A partial quest scan never publishes rows or classification changes.
- `RebuildQuestSnapshotStore` is acquisition. Area refreshes use it at their
  faster cadence; a caller already holding a completed acquisition passes that
  observation into the reducer. Ordinary classification readers do not query
  native APIs. Acceptance, removal and completion may explicitly capture fresh
  classification at their event boundary. Completion captures stay with that
  quest lifetime. A complete scan retains departed classification briefly in a
  bounded, completion-only store; it cannot repopulate active state or survive
  reacquisition. Unknown fields may use that evidence, explicit false cannot.
- Each peer field passes an explicit observation through admission and commit.
  Arrival time does not rejuvenate the source's sample time. Public metadata,
  location, nearby movement, party navigation and developer diagnostics keep
  their own TTL and consent rules. Hidden diagnostic coordinates never become
  public location state. Every location-bearing observation preserves its source
  sample time. Missing coordinates are unknown, not a withdrawal. Pongs carry an
  explicit sharing flag; coordinates alone do not establish consent.
  Overlapping party facts retain raw source timestamps through projections and
  reload caching. Within one sender/session, source revisions resolve equal
  timestamps; receipt fractions and unrelated senders' counters cannot.
- Schedule work with a deliberate mode: `immediate`, `nextFrame`, `bounded` or
  `debounce`. A next-frame request cannot run inline or be made due by a flush.
  Bounded refreshes retain their original deadline under repeated events.
  Delayed callbacks validate owner, generation, identity and current consent.
  Nameplate identity generations are independent of presentation coalescing.
  Support-window maintenance explicitly uses the UI lifetime, which survives
  feature disable and wakes only while work is pending. It retains the same
  restriction and owner checks as enabled-runtime work.
- A send returning `queued` is admission, not delivery. Only native acceptance
  advances packet progression. Queued work retains an owner/currentness check;
  cancellation, departure, opt-out and world replacement retire it. Nearby
  movement can drop obsolete samples but shares native throttle/backoff.
  Action requests also recheck their premise at delivery: a join request still
  needs a solo requester, and a share request needs confirmed quest absence.
- PQL revisions certify an exact complete snapshot. They are negotiated;
  unchanged replies reuse only the matching validated baseline. Changed,
  missing, expired or incompatible baselines request full data. Manual Refresh
  is an explicit full refresh. Objective detail remains separately requested;
  any detail response that changes ownership or summary fields invalidates the
  certified revision before updating the member's displayed entry. Publish and
  retire member entries, revisions and sample times together through the shared
  snapshot helpers; installed entry maps are not mutated in place.
- Comparison response preparation shares one immutable local summary per quest
  generation, profile and world lifetime, with a one-second maximum reuse age.
  Foreground unconditional requests, including Manual Refresh, only reuse a
  capture from the current time tick, so native changes are sampled even before
  their quest events arrive. Simultaneous requests still share that capture;
  background and conditional requests may reuse it across ticks within the bound.
  Quest events invalidate it immediately; incomplete reads are shared only for
  the same tick and never become an empty certified log. Objective details remain
  fresh reads. Captured log indices are internal hints, revalidated against native
  quest identity before use; they never enter payloads or revision fingerprints.
  Selected-player share eligibility uses that peer's certified entry, independently
  of display filters and the default row owner. Continuing the same comparison
  preserves collapsed columns for surviving identities.
- Settings validate a whole edit before committing any key. `SetOptions` batches
  related changes and dispatches each affected service once. Profile activation
  uses the same effects, including themes, scale, privacy and navigation; it
  revokes old diagnostic request ownership even when both profiles allow it.
- Settings checkboxes derive their display bindings from the same boolean schema
  as edits, with initial and OnShow refreshes. There is no separate option-key
  allowlist to keep in sync. Refreshing controls never persists their values.
- Personal bubbles use the profile's `ownChatBubbleMode` (`always`, `solo`, `party`, or
  `hidden`) beneath the master `showChatBubbles` switch. The old hide-own boolean
  migrates before defaults are applied, including inactive and copied profiles.
  One visibility query covers local announcements, QT chat, playback and
  capability reporting. Conditional modes read native party/raid membership rather
  than waiting for QT peer discovery. Group changes retire a personal bubble when
  its mode becomes inapplicable, without replaying old progress when it is allowed again. Other players' bubbles, chat logs, publication
  and the Edit Mode placement preview keep their independent behavior.

Tips are local chat-log output. `OnLogin` schedules one through the shared UI work
lifetime after chat destinations are initialized; zoning and enabling do not draw
another. The profile's `showStartupTips` preference defaults on and is checked
before scheduling and again before printing; manual `/qt tip` and `/qt hint`
remain available when it is off. All draws share `db.global.hintPool`.
Stable IDs survive wording, language and profile changes. Only successfully printed
tips consume a draw; unsupported client features are excluded. Display adds the
QT tip logo with its gold bulb, gold localized label, and cream tip text centrally,
leaving catalog text reusable.
`HINTS.md` maps the 225-tip catalog to player-facing features. New catalog IDs
enter the existing unseen pool; settings/window links use a fixed navigation
whitelist and never apply settings. Retail and Forever chain guidance is gated
by client capability without querying providers during a tip draw.
Release-note tip examples carry a localized label and body in canonical notes;
the viewer calls the same hint formatter inside a separate chat-style card.
Web notes render that example as an illustrated blockquote; Discord uses the same
icon beside the localized tip label in a separate embed.

The in-game release-note catalog groups releases by major/minor series. Each
page starts with the earliest available release in that series and appends its
patches in version order, retaining each release's date, translation fallback,
tips and illustrations. History navigation selects series rather than individual
patches. Successfully opening the combined page acknowledges the latest notes
version; automatic presentation remains gated on a new major/minor series.
Canonical notes, web changelogs and Discord posts remain individual releases.
The in-game viewer's Presets footer button opens the normal chooser without
applying a bundle. It uses the same guarded owned-button/controller path as
Settings; footer labels determine the minimum width before fitting to the screen.

## Audio

`Features/Audio/Audio.lua` owns the only native QT audio adapters. Feature modules submit cue
keys at accepted transitions, never during repainting. All eight event cues are
enabled in new profiles. Existing per-event and master opt-outs are preserved;
quiet presets still disable the ordinary master option. A preview bypasses the event's enable
switch while respecting the addon lifetime, master switch, volumes and combat
mute preference.

Six original QT recordings provide a shared sound palette. Custom-file playback
has no portable per-call gain, so the asset builder renders 1–100% linear gain
variants. Runtime combines master and event percentages, selects the nearest
positive variant, and makes no native call for zero. Playback uses WoW's SFX
channel and remains subject to its mute/volume controls. QT never changes audio
CVars; native button sounds and existing emote audio remain owned by WoW.

Only one QT handle is retained. Per-cue cooldowns and the configurable minimum
interval suppress bursts; attention prompts can interrupt a lower-priority cue.
There is no notification backlog. Prompt identities suppress redraws, accepted
waypoint geometry suppresses heartbeats, and objective cues require fresh party
events. Older useful quest observations still update the domain cache silently.
Disable, profile changes and world departure retire audio state and stop only
QT's handle. Audio handles ongoing mute/lifetime checks.

Live tests detach audio state and use owned playback recorders. Production
adapters also refuse native play/stop calls while tests run. Package verification
includes every gain variant and its audio provenance notice/manifest. Offline
checks establish dispatch and isolation; actual listening in supported clients
is still required to assess audibility and sound quality.

## Communication generation 3

VIP cosmetics use a separate pinned issuer key in `VIPPublicKey.lua`.
`Features/Network/VIPIdentity.lua` owns account-wide activation storage, incremental certificate
and sender/session-bound proof verification, bounded identity caches, publication
and withdrawal. `Features/Windows/VIPWindow.lua` owns the contact/activation UI. Neither module
grants developer authority or changes diagnostic/location consent.
`Network` advances VIP work through the communication coordinator;
public `VIP` events use scoped mesh interests, the catalog, transport and
fragment assembly. Presentation queries `IsVerifiedVIP`, with developer artwork
taking precedence; minimap rendering never changes the shared proof. The identity
cache bounds distinct peers, replacing a peer's old eviction entry on renewal.
Relays may replay their latest authenticated VIP proof to a new or repaired
subscription while its original signed expiry and peer session remain valid.
The exact proof must still match the identity owner's current observation,
including withdrawals; an older active proof cannot replace a newer withdrawal.
Diagnostics expose aggregate proof health and renewal timing without identities
or certificate payloads. Private activation seeds live in the separate
`QuestTogetherVIP` SavedVariables root and are excluded from profile exports and
diagnostic snapshots.

`services/vip` is a separate Discord worker, not an addon runtime dependency.
It stores permanent Discord-ID grants and per-installation credentials in a
private SQLite ledger. Only the configured numeric owner may grant or issue for
another user; all command replies are ephemeral. The dedicated issuer key and
ledger must be preserved when moving hosts. See `services/vip/README.md`.

The only gameplay prefix is `QuestTogether3`, with generation 3 framing. Old
prefixes and framing are rejected without responses. Both Retail and Forever use
the same primary mesh design; communicating clients must upgrade together.
Existing signed credentials keep their dedicated signature domains and formats.
Signatures authenticate identities and requests; they do not encrypt replies.

`MeshNetwork` owns candidate addresses, correlated native-whisper handshakes,
neighbors, directory scans and scoped interest paths. These are routing records,
not accepted player observations. `MeshPublications` owns canonical SHA-512 public
bundles, retained owner copies, verification caches and quarantined relays.
Only its verified entry into `CommunicationCoordinator` can apply a relayed
record to the existing domain stores. A copied confirmation from another peer
is never authority for the claimed origin.

The global `QuestTogether` and regional `QuestTogether3Z<zone>` channels are
membership directories only. The global directory name is independent of the
`QuestTogether3` wire prefix; changing its name does not change protocol framing.
The former `QuestTogether3` global membership is retired on reload. Existing
protocol-3 clients can still meet through regional directories, social contacts
and remembered peers, but clients using different global directories do not
share that one discovery source. Display-list indices and native channel IDs remain distinct.
Membership is resolved by name. Announcements paces QT-last channel ordering
through a guarded native adapter: chat destinations are bound to channel names
before Blizzard's secure-dispatched reorder helper moves the full channel metadata.
QT never directly rewrites ChatTypeInfo. New directory joins wait ten seconds
after world entry, without consuming mesh retry backoff; existing memberships
remain usable. Active typing, visible channel configuration and restrictions defer
sorting. Hidden plain-text drafts keep their text and name-bound destination;
unparsed slash drafts still defer. A single private native transaction receipt
blocks further swaps while its outcome is uncertain. Recovery revalidates channel
identity, metadata and destinations, and can complete only the missing C swap
when the native helper has demonstrably exchanged metadata first. It never blindly
repeats the helper or rolls back. Transient failures retry; genuinely unsafe states
remain guarded. Channel events wake paced checks, including after late default
channels appear, and malformed enumeration cannot leave an old ordered diagnosis.
Directory selection is guarded, restored and deferred while unsafe. Missing,
suspended or incomplete directories are degraded discovery, not a reason to send
channel payloads. `Transport` does not admit the CHANNEL distribution. Bootstrap
also uses party/guild contacts, online character friends, compatible online WoW
characters on Battle.net, ordinary native chat sender fields, and friendly
visible players observed through target, mouseover or nameplate events. These
are untrusted candidate addresses, not QT presence, locations or identity badges.
Correlated native handshakes still gate neighbor admission; public records retain
their existing source-verification requirements.
Battle.net account identities, notes and chat contents are never harvested;
other games, projects, regions and offline accounts are excluded. Up to 64
confirmed public peers are saved for 24 hours per character/client/region.
Private diagnostics never supply saved seeds. A separate, equally scoped store
retains at most 512 failed-address records for 24 hours: canonical address,
failure time, backoff and bounded attempt count only. These records never create
candidates or accepted player observations. Load sanitization discards expired,
future-clock, ignored and malformed records and strips unexpected values;
world transitions, profile changes and reloads preserve valid negative evidence.
If combat interrupts selection restoration, one bounded cleanup record retains
channel names across graph resets. A native event retries it when safe, resolves
current display indices, and yields to a user's intervening selection.

A node keeps at most 512 candidates, 8 confirmed neighbors and 3 simultaneous
handshakes. Introductions carry at most 8 addresses, without establishing presence,
location, credentials or party membership. After three staggered initial probes,
an underfilled node probes every 4–6 seconds while transport and authentication
have spare capacity. Full or pressured nodes use the 20–30-second maintenance
cadence; unanswered candidates still wait 5–30 minutes. Three failed probes
exhaust a stale address's allowance until direct native chat, visibility or a
hello supplies new evidence, or its 24-hour recovery epoch expires. Repeated
saved seeds, introductions and cached roster rows cannot renew that allowance.
Fresh observations preserve active backoff. Only an accepted unanswered probe
or explicit native unavailable response contributes persisted failure evidence;
local suppression, queue expiry, restrictions and admission failures do not.
Reciprocal reservations
become eligible after one second, through the same scheduler and handshake limit.
Directory scans refresh every 5 minutes, processing 32 rows per paced tick and
1,500 per cycle.
Cycles share the row allowance across active directories and rotate both the
first directory and each directory's starting roster row. A large global roster
cannot permanently exclude zone rosters or members beyond its first 1,500 rows.
Geographically useful contacts coexist with randomly selected connecting contacts.
Replacement exploration is paced to at most once per 120 seconds and retains
all healthy edges while challenging a candidate. Only a correlated admitted
reply or fresh crossed native hello permits replacing the least-useful edge;
confirmed neighbors and reservations still occupy at most eight slots together.
An old queued admission intent gets a new challenge before any replacement.
Reciprocal reservations outrank waiting intents, which retain FIFO priority over
generic candidates. Discovery defers before reserving a slot while native
whisper-error suppression cannot safely distinguish addon traffic.
Friend-list scans share the 32-row runtime allowance with directories and guild
rosters, with at most 1,500 rows per contact scan and five game accounts per
Battle.net friend. Scans run every five minutes; friend-change events coalesce
to no more than one scan per 30 seconds. Chat and visibility events admit at
most 16 new candidates per ten seconds. Reciprocal reservations are served first;
every third probe then favors recently observed contacts. Within a tier, the
oldest attempt or original discovery time wins, with geographic/random ranking
breaking ties. Later sightings do not reset discovery time, and a continuous
stream of new strangers cannot indefinitely outrank an eligible retried contact.
All admission sources preserve active
failed-probe backoff and fresh contacts under capacity pressure. Once those
windows expire, the oldest eligible candidate can be replaced, so a full pool
cannot permanently exclude new contacts. Observing the same name never resets
its retry or refreshes accepted player data. Diagnostics expose counts and drops,
not names or message text.
Admission reserves slots for reciprocal handshakes before acknowledging them;
busy peers decline without offering unusable introductions. Reservations expire
and do not establish a confirmed edge or accepted player data.
Early interests from reserved peers may wait in a bounded holding area (three per
peer, 24 total). They establish no paths until the independent native challenge
confirms the same session; normal validation then runs again. Expiry, retirement
and runtime reset discard them.
A full recipient retains at most three declined native hello requests for up to
480 seconds, ordered by original arrival. Repeated requests do not renew their
expiry or priority. When capacity opens, the oldest eligible caller receives a
reciprocal reservation ahead of generic discovery. If the graph remains full,
the 120-second replacement opportunity challenges that caller while keeping its
existing edges. Fresh native reachability permits the reservation and replacement;
a correlated handshake is still required to confirm the edge. Ignore,
retirement, a subsequent failed attempt, or a new runtime lifetime cancels the
waiting request. This queue neither increases the eight-neighbor limit nor adds
extra rotations or a separate send path. Aggregate diagnostics expose its depth,
age, expiry, drops, and reservations.
Waiting for a local reservation slot does not classify a peer as unreachable or
apply failed-peer backoff. Handshake diagnostics distinguish confirmed, busy,
timed-out and failed submissions; a candidate retains its last bounded outcome
for explicit local troubleshooting.

Native whispers can be accepted locally and later produce a player-not-found
system notice. A bounded, UI-lifetime receipt ledger correlates the localized
notice with actual QT whisper attempts for 120 seconds. Ordinary whisper intent
keeps ambiguous notices visible for that same interval. Visibility does not
disable failure handling: a correlated unavailable address still receives the
send hold even when an ordinary whisper or missing filter hook keeps its notice
visible. Correlated failures retire only routing state, cancel that target's
queued whispers, and hold further sends for 60 seconds;
discovery retains its existing candidate backoff. An eligible native-origin
packet clears the send hold before replies, without renewing domain data or
discarding notice correlation. A failure arriving after a reply but before any
new attempt is logged and hidden without retiring the recovered address.
Native attempts reserve a receipt before calling the engine so synchronous
feedback can be matched. A definite unsent throttle restores the previous
receipt unless reentrant feedback superseded it; accepted, ambiguous and unknown
outcomes retain correlation. A native `TargetOffline` outcome applies the same
send hold directly, without depending on a later text notice. The
unavailable-peer cleanup matches known casing aliases of the complete native
address, retaining the realm or Forever surname when comparing identities. A
newly discovered casing alias inherits an existing candidate's backoff before
probing; direct reciprocal recovery can still establish reachability. The
128-target ledger never evicts a live receipt to send to another address: new
targets wait within the existing bounded queue until capacity returns or their
work expires. Sixteen receipt slots are reserved for non-mesh whispers so public
fanout cannot exhaust admission for targeted private requests. Existing targets
and party routes continue using the shared budget.
Best-effort world-departure whispers are recorded too; their notices can be
hidden without mutating retired routing. Receipts include transport identity and
generation; a late error from an earlier lifetime cannot cancel newly resumed
work. A new attempt to the same address retains the old lifetime's ambiguity
deadline without extending it, since text errors carry no packet ID.
World transitions, profile changes and disable retain recent receipts alongside
their passive ordinary-whisper observer. Receipts stop matching at their original
deadline and are pruned lazily; the observer schedules no new network work or
pump. Login installs this passive observer even for a disabled profile, preserving
ordinary whisper feedback if QT is enabled later without starting networking.
Explicit disposal invalidates old callback closures. Empty
chat boxes after slash-command parsing do not count as ordinary whisper intent.
The native send observer treats an omitted chat type as SAY, matching Blizzard's
API default; unreadable edit-box metadata remains unknown and fails open.
Chat filters suppress only correlated notices; failures remain counted in QT's
diagnostics. Missing hooks, unreadable values, and uncertain matches fail open.
The registered filter only classifies the notice and updates bounded local
counters. It never retires peers, cancels work or invokes diagnostic logging.
The native system-event handler separately applies guarded failure cleanup;
native `TargetOffline` results use the same guarded cleanup. A cleanup exception
therefore cannot prevent the filter from returning its suppression decision.
The receipt and send barrier survive cleanup failures, which remain counted.
Fixed `comms.whisperFilter` counters distinguish native-event classifications
from actual per-chat-frame filter invocations, suppression, pass-through and
errors. Reason buckets include ordinary-whisper exemptions, untracked/expired
addresses, missing support and inaccessible system messages; the latter cannot
be classified as whisper failures. A native-event `matched` count alone is not
proof that Blizzard invoked the filter or hid the message.
Speculative mesh whispers wait when filtering is unavailable, the localized
notice format cannot be matched, or unreadable ordinary-whisper metadata makes
attribution globally ambiguous. Registration/format recovery is checked at most
once every five seconds; queued work retains its normal expiry and consumes no
native budget while held. Intentional private and group communication continues.
Reports include only fixed counts, readiness gauges and guard duration, never
names or message contents. Blizzard can bypass addon filters for secret system messages
during chat lockdown, so correlation cannot guarantee suppression of a delayed
notice crossing that boundary.
The transport revalidates the native Chat restriction before spending send
budget, after currentness callbacks, and between packets. Queued work still
expires or cancels while paused and resumes under normal pacing when allowed;
direct/departure attempts return `restricted` without spending budget or recording
a native failure.
Ordinary combat alone does not block party or whisper traffic at this boundary.

Interests have 120-second leases renewed every 40 seconds with new immutable query
identities. Each query forwards once, to at most 3 neighbors with an 8-hop limit;
duplicate arrivals may provide alternate paths. The 32-lease limit remains shared.
Per-upstream fairness counts at most eight distinct requester/scope audiences,
with at most three immutable renewal generations per audience; renewals do not
consume new audience slots. Public payloads follow subscribed reverse paths.
Subscription sends use up to 30 seconds of queue lifetime, bounded by the
original lease, with at most three runtime-owned attempts per selected neighbor.
No retry rewrites a query's identity, scope, expiry or hop allowance.
Confirmed peers negotiate shared delivery through an optional handshake field;
the protocol-3 capability token and existing field IDs stay unchanged. A native
correlated reply establishes support for that neighbor session. Older protocol-3
peers continue receiving individual destination envelopes.
After validating an incoming reverse route and authenticating its author, a
shared-delivery client can consume the bundle for a matching local interest and
branch it to matching upstream subscriptions. Several subscribers through the
same capable neighbor receive one physical copy. Successful hop receipts are
reused by exact publication digest, directed link and neighbor session across
query renewals; pending or failed transfers are not delivery receipts. Every
branch consumes the incoming hop allowance, and source timestamps and expiry
never change. Locally requested scopes can supply common downstream demand
instead of forwarding another subscriber's identical scope request; demand that
loses this coverage resumes its bounded query path.
The origin, session, publication identity, source timestamps,
expiry, scope and payload remain unchanged across all hops. Ordinary unknown
bundles stay quarantined until their author directly confirms the exact digest
from its own retained public outbox, or they expire. Confirmations are batched;
exact verified copies and direct owner payloads avoid redundant authentication.
Confirmation exchanges allow up to 60 seconds for shared queues and hop recovery;
they never extend a publication's original expiry or its observation freshness.
Existing pinned-key DEVANN, authorized broadcast PING and VIP proofs use their
signed identity fields for ordering and expiry instead of unsigned outer fields.
Broadcast PING verification and forwarding do not require diagnostics consent.
The reply handler consumes the verifier's sanitized request, and creates a private
Pong only with current consent and the diagnostic generation captured at admission.
Opt-out preserves pending public signature checks while cancelling private work;
turning consent back on cannot revive those retired replies. Session shutdown
still cancels all verification and relay work.
Private replies, hidden locations, developer mirrors, party snapshots, focus and
waypoints never relay. There is no discovery or delivery guarantee across islands.
Renewed interests rotate destinations independently per requester and scope, with
at most 64 selection histories expiring after 120 seconds. An interest received
while an owner publication is hashing or sending waits for that exact publication
to become ready; cancellation and expiry still prevent replay.
New interests can also receive retained, authenticated foreign public STATE
bundles. Replay rotates interests and origins, binds each send to its installed
lease, and preserves the remaining hop allowance. The new recipient still needs
the author's own digest confirmation; a bridge's cached verification is not
transferable proof. Foreign events and private data are never offered through
this cache. Replacement and withdrawal retire obsolete replay work without
renewing any observation.
Replay waits for transfer completion rather than treating queue admission as
delivery. Failures retry with bounded backoff, retired lease callbacks cannot
finish a replacement lease, and already-confirmed shared-link copies do not
consume the next useful replay slot. Withdrawal fences also gate local
consumption when a previously relayed scope becomes locally relevant.
If fence capacity denies a mixed state bundle, local delivery can still apply
its authenticated location/presence clears with their original topic ordering;
positive records remain suppressed, and the denied bundle is never forwarded.
Verified withdrawals and retired sessions also retain bounded routing fences for
330 seconds, beyond the maximum public-bundle lifetime plus permitted clock skew.
These guard queued forwarding and delayed native copies even after the clear's
payload expires. Up to 128 fences reserve 512 bytes each inside the mesh memory
budget. Overflow uses a fixed 4 KiB table of expiring name-hash deny buckets;
collisions only suppress additional sources. If that metadata cannot be reserved,
cached foreign forwarding pauses conservatively. Live fences are never evicted
to admit old state, and aggregate diagnostics expose this pressure.

Developer announcement subscriptions use the separate `QTDEVFEED2` signature
domain, binding sender, request identity, issue time, action, session and target.
Local developer identity plus a private signer starts the subscription;
`devlogall` remains only a presentation filter. All clients publish a compact
public `HELLO` on startup/re-entry. A developer publishes
`DEVANN` globally, renews every 90 seconds, and coalesces arrivals into reoffers
no more often than ten seconds. Reoffers reuse the signed record and envelope;
verified request identities suppress repeated crypto work. Authentication owns
subscription replay admission, allowing a previously capacity-rejected offer or
an offer after a local profile/session reset to be retried. A lease ends 240
seconds after its signed issue time, never 240 seconds after delayed receipt.

Only clients allowing developer diagnostics add whisper audiences to ANN/LVL.
They reuse the original sanitized payload and envelope, including public location
sharing restrictions. Public/group and private copies deduplicate as one event.
The same verified subscription receives separate `DLOC` snapshots, initially
after a short jitter and then every 30–45 seconds, including while stationary.
These private state records can only use a live consent-bound whisper route;
they cannot be embedded in public state or ordinary announcements. The developer
retains issued offers for their lease so renewal does not reject in-flight data.
DeveloperDiagnostics applies normal peer session, sequence and source-time fences.
Publicly shared coordinates refresh ordinary location state; hidden coordinates
remain only in its separate 512-player private store and expire after 120 seconds
from sampling. Unavailable or newly public samples clear the prior private dot.
No manual ping or `devlogall` display setting is needed for this feed.
Consent, ignore, profile replacement, departure and session shutdown fence queued
copies and delayed authentication. Signature verification rechecks peer departure
ordering before installing a lease. This does not provide historical replay or
messages from clients in disconnected networks or older unsupported versions.

Mirrors use the existing background class and budgets, at most four outstanding
copies and four subscribed developer recipients per client, shared by announcement
mirrors and location snapshots. Receiver processing allows 32 developer datagrams/second, burst 16 and at most eight per frame before
the ordinary ingress limits. At most eight incoming mirror assemblies (4 KiB
each) leave capacity for normal traffic. These are QT processing policies, not
claims about server limits or guaranteed delivery. Extra copies can expire or
drop under load; bounded counters report queue outcomes and receiver drops.

Features submit owned records through `Publish`, `Emit`, `Request` and `Respond`.
The catalog supplies semantics, priority, lifetime, size bounds and legal routes.
Producers attach an owner and currentness predicate; they never encode a payload
only to decode it again for scheduling or privacy. A logical submission preserves
one envelope identity across audience fan-out. Native sender identity is
authoritative; conflicting payload identities are rejected.

`Network` advances communication on ingress, submission, available credit,
retry or expiry. Authentication and unfinished budget slices can wake the next
frame. A 200 ms upper bound reconciles mesh and outstanding request state.
Credit-starved queues retain a send deadline. Native submission rechecks
current policy and eligibility. Geographic interest policy retains at
most the current and viewed zone subscriptions, with four-second view dwell.
Both zones advertise mesh interests and supply directory membership. Public
state coalesces into windows of at least 5 seconds; events become eligible
immediately and can expire under congestion. Slower global baselines preserve
progressive background coverage and original per-field source freshness.
Their public bundles remain available for 300 seconds, spanning the ordinary
150–210-second renewal interval. Public movement includes the small QTVR
version/count record using its original source time and revision; it cannot
renew quest or party counts.
The shared version store orders this evidence independently from full QTVR
statistics and accepts correlated native handshake versions without inventing
presence. Cached locations retain independently expiring version evidence across
reloads; restoring either does not establish live presence or badges.
Nearby streams keep four leases, with
replaceable per-recipient samples that expire after two seconds. UI settings and
presentation consumers do not drive network progression.

Inbound processing has a separate per-frame ceiling: 96 datagrams/24 KiB total,
with public traffic limited to 64 datagrams/16 KiB. The reserve admits actual
party traffic and peers with live targeted requests. Cheap admission checks run
before decoding; the runtime alone resets the allowance. There is no unbounded
receive queue or accumulated idle credit. Excess packets are counted and dropped;
ordinary state renewal and bounded request/transfer recovery remain responsible
for repair. Generated timestamp IDs use fixed-point decimal formatting because
Forever's integer format conversions are 32-bit.

The shared scheduler uses QT policy limits, not claims about Blizzard limits:

| Limit | Value |
| --- | --- |
| Byte rate / burst | 800 bytes/s / 1,600 bytes, charging prefix and estimated overhead |
| Packet rate / burst | 4 packets/s / 4 packets |
| Queue / control reserve | 96 datagrams / 16 slots |
| Weighted class rotation | control 1, events 1, active state 3, bulk 2, background 1 |
| Native attempts per frame | 2 |
| Outgoing / incoming transfers | 16 / 64, with reserved incoming party/targeted capacity |
| Aggregate retained payload / object | 512 KiB / 128 KiB |
| Fragments per object / datagram | 1,024 / 255 bytes |

Buckets start empty on world entry. Class rotation also rotates destinations and
transfers and borrows unused capacity. A selected ready turn earns byte credit
before smaller packets can spend it. Mesh traffic has its own class/destination
rotation and appears as one stable flow to the shared scheduler. Waiting for the
mesh sub-budget does not block private traffic. `AddonMessageThrottle` pauses the prefix
for one second and reduces its packet rate to one/second. Thirty seconds of
successful active traffic recovers 0.5/second, capped at four; idle time earns no
rate recovery. `ChannelThrottle` is an ambiguous native outcome and is not
resubmitted automatically. Native acceptance never claims remote delivery.
Tickets settle exactly once, including replacement, cancellation and expiry.
Hard native send failures are logged in QT diagnostics without invoking WoW's
global error handler or installed bug catchers. Repeated failures are limited to one report per fixed
route/result bucket per minute; every attempt remains counted. Normal throttle
backoff and ambiguous results are not reported as definite send failures. A
rejected request ends its loading state without waiting for a remote timeout.
Directory refusal notices update bounded discovery diagnostics. They never
produce channel-send retries or global error popups. Mesh traffic, including
fragment control and origin confirmations, has a sub-budget of 2 packets/s and
400 bytes/s within the unchanged shared budget (burst 2 packets/400 bytes).
At most 24 queued mesh packets and 8 outgoing mesh transfers (at most 6 for
replaceable state) leave capacity for actual party and private work. Public
bundles are at most 8 KiB; retained mesh payloads reserve up
to 128 KiB inside the existing 512 KiB aggregate transfer/cache ceiling. Routing
history is bounded and expires. Diagnostics report counts, ages, hash time,
authentication latency, queue bytes and outcomes without names or payload text.
Location diagnostics distinguish current and restored public records, map-eligible
records and missing version evidence. Eligibility counts are not literal rendered
map-pin counts. Routing diagnostics distinguish neighbors from accepted owner and
relayed records; neither count alone establishes world-map coverage.
Mesh assembly requires a confirmed edge or a correlated response where applicable.
Unknown peers may occupy at most four discovery/authentication request assemblies,
leaving the other mesh slots available. Fragment arrival never extends a mesh
request's original deadline. Publication retirement cancels its hop work, removes
authentication/hash references and settles its completion exactly once.

State samples replace older queued samples for the same topic/audience. Events
retain immutable identities and finite duplicate suppression. Requests preserve
identity across bounded retries; accepted actions cannot prompt or act twice.
A transiently busy receiver must not tombstone an unaccepted request. Immutable
cached responses can replay after loss without rereading a changed domain
snapshot. PQL installs complete snapshots atomically and reuses only an exact
revision; objective detail is a separate request.
Party log, objective-detail and completion-history exchanges use the current
PARTY, RAID or INSTANCE_CHAT distribution for group members. The logical recipient
is separate from the native route; request correlation and roster lifetimes fence
group fan-out, response replay and repair. Comparisons outside the group retain
whispers within generation 3.

Large transfers share one fragment format, validate correlation before allocating
response buffers, and interleave across recipients. Completion/END starts missing
fragment repair, with at most two rounds. Thirty seconds without progress and a
missing END permits a bounded status query. Queueing alone is not packet loss.
The original request bounds transfer lifetime to at most 600 seconds. Retirement
releases buffers on completion, cancellation or expiry. Oversize and capacity
failures are explicit; requested fields are not stripped to fit.
Abandoning a partial quest response sends a recipient-validated cancellation to
release its sender's queued work. Cancelled-response tombstones repeat that signal
when a later END arrives. Under capacity pressure, fully sent, idle QCRS recovery
copies may be reclaimed after a five-second grace; active sends/repairs and
diagnostic transfers are not evicted. Lost acknowledgements or abandoned hovers
must not reserve every outgoing slot for the full response lifetime.

Pongs have **no arrival-time cutoff**. They must match one of the eight most recent
locally owned ping identities in the current session, match a target when one was
specified, and pass sender deduplication. This finite bookkeeping is independent
of reply age. Old source locations cannot be made fresh by a late pong. Detailed
diagnostic reports retain their separate request/transfer expiry, signature and
consent checks. Publicly shared diagnostic positions update ordinary peer state;
hidden diagnostic positions remain in their separate authorized store.

Privacy withdrawal cancels queued coordinate publications and their parent
transfers before sending a clear. Ignore, group changes, profile replacement,
world departure and disable fence both pending work and stale callbacks. Departure
cancels old queues, then attempts a small BYE through the same native adapter with
available budget. It never flushes old work or earns more budget after retirement;
expiry remains the fallback. Re-entry starts empty and republishes fresh state.

Diagnostics are bounded counters/gauges for queue age and charged bytes, native
outcomes, replacement/expiry, request timing, authentication queue/work time and
transfer progress. They distinguish native acceptance, authentication and remote
response assembly. Reading diagnostics must not start network activity.
Quest traffic retains fixed operation/route/native-result counters, and the
comparison owner exposes bounded request and response-job counts and ages without
player identities or quest content.

The private multi-peer network harness runs actual coordinators with independent
clocks/state, frame-rounded timers, asynchronous channel joins and delivery
separate from native acceptance. It exercises loss, reorder, duplicates, throttle,
ambiguous outcomes, low FPS, mixed workloads and lifecycle changes. Run the
[live communication release gate](docs/COMMUNICATION_LIVE_TESTS.md) before publishing
the major upgrade; offline results alone do not validate real delivery or coexistence.

## Composition and instance boundaries

The TOC is the composition order. `Core/Bootstrap.lua` establishes identity and registers
native domains; `Core/Lifecycle.lua` is last and starts the fully assembled addon.
Each native domain registers its adapters once, rejecting duplicate names. The
existing `API` facade remains the stable caller and private-fixture boundary.
Quest tracking, announcement policy, announcement presentation, chat and waypoint
actions have their own modules rather than accumulating in bootstrap.

`Core/HotPathState.lua` creates complete stores once per instance. A raw instance lookup
prevents test fixtures from borrowing a live parent's store. Getters only select
their domain; explicit resets cancel work and preserve visual handles until safe
cleanup. SavedVariables migration remains in Settings.

PQL rendering and interaction modules register functions in one presenter class.
The live addon exposes that class through its existing public methods; previews
instantiate it with owned data and explicit function services. There is no lookup
fallback to the live addon and no hand-maintained copy of rendering methods.
Preview data, requests and action implementations remain explicitly isolated.

The settings catalog is shared by profile validation, ordinary controls and preset
detail summaries. Dynamic controls supply their own contextual text without
mutating the catalog. SettingsEffects applies revocation before presentation
restarts. Missing required services fail visibly rather than silently skipping
part of a transaction.

## UI and client boundaries

`Features/Windows/DataBroker.lua` registers a `QuestTogether` launcher only when another addon has
already supplied LibDataBroker through LibStub. Neither library is bundled or
declared as a required/optional TOC dependency. Login and late addon loads retry
discovery; the existing launcher recovery events retry after restrictions.
Registration is idempotent, and QT never replaces another object's name. Library
creation and proxy updates are isolated because they synchronously notify other
addons. Only QT's created object receives primitive display fields and callbacks;
the addon/profile/peer tables never become broker attributes.

Left/right actions are profile settings: Party Quest Log, menu, LFQP toggle,
settings or none, with log/menu defaults. They reuse existing feature commands
and validate restrictions when clicked. The broker remains usable with the
minimap hidden and retains menu/settings access while QT is disabled. Identity
artwork, enabled state and LFQP text refresh from existing feature transitions.
The display owns tooltip lifecycle; QT only adds lines through its public tooltip
API after forbidden/protected/restriction checks. No fields, scripts, positioning
or visibility changes are written to a display-owned frame. Live tests detach
broker state and block the real registry adapter; fixtures own their registries.

Never write QT state onto Blizzard frames, children, mixins or shared tables.
Use owned regions, GUID records and weak side tables. Guard foreign reads for
secrecy, accessibility and forbidden state; defer protected mutation until all
applicable restrictions clear. Treat a forbidden frame as quarantined.

Map navigation, including cluster descent, uses `C_Map.OpenWorldMap` so the
engine hands the request to Blizzard through `WORLD_MAP_OPEN`. Do not invoke
the Lua `OpenWorldMap` or `WorldMapFrame:SetMapID` helpers directly: their pin
pool writes can retain QT taint until a later native map open in combat.
Quest-journal Lua entry points run through `securecallfunction`, passing the
actual Blizzard function rather than an addon closure. These boundaries retain
combat/access guards, reject unavailable dispatchers, and verify the visible
map or selected quest afterward. `pcall` alone is error handling, not taint
isolation; offline fixtures validate dispatch contracts, not engine security.

Inherited hiding (including Alt+Z) suspends interaction without dismissing the
window's session. Explicit close retires it even if its parent is already hidden.
A dismissed presentation is hidden before its callback may display a successor
on the same frame. Temporary native Edit Mode hiding preserves its Revert
baseline until the editing session actually ends.
Window geometry belongs to the profile that last restored it. Replacing that
profile restores its saved geometry or the window defaults, while display
changes fit the current layout without erasing the user's saved dimensions.
A region queued for cleanup carries ownership: reuse cancels old cleanup.
Cleanup can outlive addon disable; stale feature work cannot.

Bindings declare an explicit localized category instead of a legacy header row.
Existing action IDs remain stable so saved assignments survive. Keybindings
dispatch through existing feature operations; they never assign keys or duplicate
action logic. The quick-menu binding remains available when the minimap icon is
hidden. It uses compact QT-owned menus while Gamepad UI is active and the ordinary
native menu in the mouse/keyboard interface style.
`/qt focus [name]` and **Follow target's quest focus** share the live party-follow
controller. Omitted names resolve the current player target through guarded unit
reads; supplied names resolve only current group identities, with ambiguous
short names rejected. Neither path changes the character's target or starts
movement following. `/qt unfollow` uses the existing stop-follow binding action,
including its preview ownership and restriction-safe cancellation behavior.

Use native settings controls through the shared constructors. Player-facing
text is localized at presentation; wire facts and diagnostic identifiers stay
stable. Vendored LibChev is immutable under its pinned manifest: fixes belong
upstream followed by a deliberate vendor update.

Local quest reads are independent of UI visibility and native UI restrictions.
A real `QUEST_LOG_UPDATE` releases the coalesced lifecycle/progress queue in every
context. `GetReadableQuestProgress` copies a complete objective observation and
rechecks quest identity and count before committing it. An inaccessible row keeps
the old observation and one pending retry; it must not manufacture completion or
erase progress. Readable new stage labels remain meaningful even when their
numeric progress is unavailable. The existing reducer prevents milestone replays.
The queue belongs to its captured runtime lifetime; reset, profile replacement and
disable retire pending callbacks.

Snapshots, comparison replies, history, line metadata, locations and discovery
must not inherit a UI-mutation gate. Their adapters validate actual returned data;
transport independently enforces chat restrictions, audience, membership, expiry
and pacing. Focus reporting may read the current selection during restrictions,
but must preserve deferred follow/choice intent and never apply a selection then.
Automatic thanks likewise uses chat availability and readable caster provenance,
not combat state; the explicit combat-mute sound preference is separate.

Nameplate quest data remains cached across instance transitions. Instance type is
not proof that a frame or tooltip is inaccessible. The presenter still checks
native presentation restrictions and each frame's forbidden/protected state.
A visible map does not block unit-token tooltip data: restrict only the shared
hyperlink/hidden-tooltip sources. The localized-title tooltip fallback retains its
map-sensitive boundary; ordinary title getters and links remain usable.

EventLocalization owns the shared local quest-title cache and native load budget.
The native quest adapter reads local quest titles, links and structured tooltip headers without
opening or selecting native UI. Foreign-language announcements may wait at most
two seconds for an already-requested title, with at most 32 pending messages;
runtime owners cancel them on reset or world exit. Pending presentation is tied
to its original profile; switching profiles retires those events while preserving
the shared title cache and native request budget. Completion rechecks current
display eligibility and prints once, preserving the sender's title if no local
title becomes available. Subsequent events for the same player and quest retain
arrival order and the original deadline; unrelated announcements remain independent.
Title resolution notifies current views even when another surface filled the
cache first. Each view owns its deferred refresh and session checks. Quest Details
uses the same resolver for its heading and retains pending native tooltip IDs
even before text arrives. Received quest titles are normalized only for display;
certified snapshots and revision inputs remain unchanged. This display boundary
also covers POT fallback titles and remote objective rows in both PQL and POT;
remote rendering markup must not reach their FontStrings.

The settings home page keeps General controls with a compact status readout and
shortcuts for the Party Quest Log, patch notes, and support. Category navigation
stays in the native settings sidebar. The Theme dropdown presents the existing
`lightMode` profile preference.

Use Blizzard templates for ordinary buttons, checkboxes, swatches, searches
and scrollbars. Preserve inherited search and control behavior on owned instances.
OwnedUI translates native scrollbar percentages to the window's pixel offsets;
features retain their layout, filtering and scroll model. Programmatic refreshes
must not feed back into input callbacks, and hidden/restricted windows retire
held scrolling. Debug controls follow the same policy in upstream LibChev.

## Validation and delivery

The production TOC excludes test definitions. `/qt test` loads the bundled optional
`QuestTogether_Tests` addon through its own canonical TOC before the existing runner
starts. It shares QT's private pinned library through a namespace bridge. Every QA
module reports completion, and the final marker checks the manifest's module count;
a missing or failed middle file cannot yield an apparently successful partial suite.
Version mismatch, loading errors and incomplete registration abort visibly. Local validation
loads these same two manifests and separately checks normal startup contains no QA
definitions, native load failures/continuation, one-time loading and both API forms.
Packages include both sibling folders, with matched interface/version metadata and
installation-relative hashes; normal gameplay does not require the companion.
Tests must
never patch Blizzard globals, shared native tables, secure-adjacent APIs or
live frames. UI fixtures model parent visibility, frame reuse and independently
forbidden/protected regions. `scripts/test.lua` alone owns offline engine stubs.
Presented runs schedule one complete isolated case per frame through LibChev;
fixtures and announcement suppression are restored before each frame returns.
Explicitly marked `offline` stress, soak and expensive matrix cases remain in
the full headless suite and are counted as skipped in live reports. Never yield
inside a fixture or silently time out a case. Local validation exercises the real staggered
controller in both orders with live-state updates between callbacks.
Fixtures detach unknown runtime tables to `nil`, so component constructors own
their shape; they must not turn initialized stores into empty placeholder tables.
Offline runs seed populated phase/target stores to exercise tests after gameplay.
WoW can reject division by zero: live numeric fixtures use supported nonfinite
constants, while mandatory real NaN assertions remain outside the TOC.

Lua 5.1 is the authoritative local runtime. Settings construction, locale and
client profiles, crypto, localization, release-note and packaging checks are local
release requirements. `scripts/validate_release.py` runs bounded parallel jobs
against an isolated exact-commit snapshot before publication. Routine presentation
changes run partitioned behavioral tests and simulated-live coverage; shared runtime,
network and unknown changes retain full stress and reverse-order checks. The explicit
module domains in `scripts/architecture_domains.py` keep extracted modules in the
right validation scope. `--full` always runs the complete set. `scripts/check_architecture.py` protects key ownership boundaries;
behavioral tests cover cancellation, incomplete observations, replay, recovery
and the protocol upgrade boundary. Do not replace those with only source-pattern tests.

`scripts/benchmark_mesh_coverage.lua` runs actual independent coordinators with
full, overlapping or sparse directory membership, multiple deterministic seeds,
and optional five-player full quest logs. It measures accepted location origins,
including records actually delivered through another sender, rather than treating
neighbor count as coverage. Reports include first-location latency, authentication,
encoded traffic, budget conservation and party update progress. Host CPU and heap
measurements include the entire simulated network; they are not live-client frame
or memory measurements. Run matching baseline and candidate scenarios before
claiming better coverage; real Retail/Forever delivery still needs live validation.

Keep a test when the failure it catches justifies its fixture and maintenance
cost; uniqueness alone is not enough. Prefer the real producer/receiver or
UI-event fixture over another test of mocked method delegation. Do not add
standalone cases for every constant, cosmetic choice, fictional preview detail,
getter or forwarded argument. Shared validators need representative valid and
invalid behavior at their owner, not a fresh exhaustive matrix in every caller.
Keep layered coverage only where the integration adds a meaningful failure mode;
retain authorization, data-loss, source-order, lifecycle and restricted-access
boundaries even when their outcomes look similar. A table-driven case is useful
only if each input actually changes the exercised path. Test names must be unique; the offline harness checks
the complete registered suite before selecting any subset.

Negative cases need valid positive controls. Begin malformed protocol cases with
valid current-generation records, establish active state before testing expiry,
and reorder at least two distinct items. Count forbidden calls outside protected
callbacks: an error-only stub can be swallowed by production `pcall`. Use the
controlled clock for timers rather than running delay callbacks inline. Expected
wire sizes, contents and outcomes must not simply reuse the implementation being
tested to compute their answers.

`lua scripts/test.lua . locale` runs every case tagged `locale = "client"` in
the selected `QT_TEST_LOCALE`. Local validation uses that subset for each additional locale;
the full default and reverse runs already cover the fixtures that force English.
Python-only validators run once. Generated release-note Lua, bindings and
crypto checks use the same Lua 5.1 runtime as the addon fixtures.
Avoid fixed test/catalog counts and exact UI geometry assertions unless those
numbers are the product contract and the fixture actually models that behavior.

`scripts/package.py` derives installed Lua from the TOC and includes only the
explicit runtime asset/document rules. It checks pinned dependency hashes and
verifies every archived payload. Release builds use an immutable `--ref`;
working-tree builds are previews. See [RELEASING.md](RELEASING.md).

Offline success proves these contracts under fixtures. It does not establish
in-client rendering, taint safety, SavedVariables migration with real data,
network delivery or behavior with other addons. Keep those checks explicit.

## Native gamepad ownership

`Features/Controller/GamepadIntegration.lua` is the sole caller of the native wrapped registration,
popup, navigation-refresh and selection APIs. It owns capability checks, input
ownership, visual-only prompts, interface transitions, read-only selection observers
and native retirement. Explicit WindowController policies identify participating
QT frames; merely showing a HUD or incoming prompt grants no controller ownership.
Owned frame hiding retires native focus before actual Hide, deferring when the
native security contract requires it. Session generations and a failure latch
prevent stale cleanup and repeated blocked native calls. The specific blocked
`Button:SetPassThroughButtons()` action occurs during Blizzard map pin refresh.
It stays in QT diagnostics without disabling controller navigation. Unknown
blocked actions and forbidden actions still trip the latch.

Admission checks the actual API methods, trusted wrappers, ownership and required
native values. No feature compares a client version, build or interface number.
`Native/ClientDiagnostics.lua` reads version/build solely for reports; missing or malformed
build information cannot disable a working integration. Data-provider flavor and
wire-protocol compatibility are separate contracts and remain explicit.

`Features/Controller/GamepadLauncher.lua` alone owns default normal action-bar setup. After world
entry, the existing integration owner coalesces its work; there is no separate
input listener or timer. It resolves normal page 1, slot 26 through native
storage APIs, verifies the default trigger/D-pad mapping and an empty slot/cursor,
and creates or reuses a character macro with the built-in `INV_Misc_Book_09`
icon, also used by PQL's journal button. Only this normal action storage is
changed; no native keybinding, targeting button, navigation table or
stance/possess slot is replaced.

Character-scoped setup records and macro identity tracking remain separate from
profiles. Removing or moving only the action button must not trigger a rebind
while the macro still exists. Deleting the macro itself permits recreation and
rebinding only into the empty default slot. Existing actions and edited macros
are preserved. Native macro/action readback establishes placement. Manually
saving a built-in icon through Blizzard's editor has been confirmed to make the
existing PQL macro bind and open PQL. The tester subsequently confirmed automatic
quest-book launcher recreation/binding after deleting the macro and reloading,
plus basic PQL navigation. Button-only removal and the remaining production
navigation cases still require live validation.

`Features/Controller/GamepadActions.lua` renders existing feature menu descriptions into bounded,
reused QT-owned menus. Flat native-style rows, checkmarks and submenu arrows keep
the presentation compact; dimensions follow the contents, with paging for
overflow. Native navigation retains input ownership, and nested Back/focus return
uses the same guarded popup retirement as other owned windows. Menu subjects and
manual actions are revalidated; protected targeting is excluded.

`UI/Themes/WindowTheme.lua` owns the shared visual equivalents: `CreateOwnedDropdownButton`
creates a plain QT button with Style 1 artwork for HUD options or Style 2 for
Settings; `ApplyOwnedMenuArtwork` supplies the matching popup background.
`UsesClassicMenuArtwork` reads the audited constant-only native style getter to
identify the loaded artwork family, without creating a native menu or retaining
its tables. `Features/Controller/GamepadActions.lua` owns choice/menu interaction, native-looking
check/radio/highlight presentation and below-field dropdown placement. Setting
help and clipped-label tooltips remain attached to the replacement receiver.
Existing checkboxes, sliders, PQL controls, dialogs and native visual prompts are
not reskinned. Artwork setup does not modify native mixins, global tables or
binding ownership.

The original native-menu path failed live testing on audited Forever build 70888;
no safe supported repair was found in that build's public menu interfaces. This
is a build-specific finding, not a claim that native menus can never be supported.
Shared menu routing and the intrinsic dropdown replacement avoid that path
whenever Gamepad UI is active, including mouse-opened menus. Ordinary native
mouse menus remain unchanged when that interface mode is off. The tester
accepted the revised POT Display dropdown and quick menu with Select/Back on
70938. Settings' distinct style, alternate artwork families, individual control
states, tooltips, overflow paging and nested Back/focus return still require
live checks; the basic confirmation does not establish every presentation case.

`Features/Controller/GamepadWindows.lua` provides explicit ordinary-window policies, virtual companion
selection and on-demand access to existing live request records. Release notes
alone opt in to automatic focus when their startup presentation succeeds;
incoming requests still require deliberate opening. Their complete-content
ScrollFrame uses native right-stick scrolling, with an owned OnVerticalScroll
callback synchronizing the scrollbar and stored offset. History changes park
selection before hiding/disabling controls and refresh navigation after layout.

`Features/QuestLog/QuestCompareGamepad.lua` owns quest/player/control identities and virtual-list
navigation. It shares existing quest geometry/actions with keyboard navigation;
pooled frames alone never identify an action. `Features/Controller/GamepadTracker.lua` adds native
tracker browsing as a hover source without changing supertracking. `Features/Controller/GamepadMap.lua`
observes the native map crosshair using the existing presentation update, retaining
native map input and reusing QT's tooltip and marker presentation.
During map crosshair hover, the owned player/cluster tooltip reads the visible
native quest tooltip's level and places itself above it. Only the owned tooltip
is changed; ordinary hover restores its original level, and unchanged levels do
not trigger writes or content rebuilding. Crosshair hover and the overlap fix
have passed live checks on 70938.

Automatic map Select handoff remains an excluded private experiment. Production
retains native map Select, and native overrides may mask the user's ordinary QT
menu binding. A successful private player-menu test is not evidence that the
startup handoff or cluster path is ready for production.

`GAMEPAD.md` documents controller setup and the remaining live-test boundaries and is
included in installation packages.
Offline adapter tests live outside the in-game test manifest; safe domain/owned
frame regressions are included in the optional test companion.

### Shared preview execution

Chain previews use the runtime work scheduler with their own UI-lifetime stores,
frames and session guards. Closing a preview retires its work without touching
live work. Completion interests, retention and the bounded local history reader
come from QuestCompletion, including its 60-second evidence lifetime. Simulated
peers and action feedback remain preview-owned; previews never send party requests.

Communication session/sequence reads do not initialize transport or install chat
observers. Transport composition happens at lifecycle, mesh setup and submission
boundaries; observer registration/recovery belongs to lifecycle and whisper admission.

### Themed text contrast

`UI/Themes/WindowTheme.lua` owns text roles and semantic status palettes for QT and linked
DialogueUI light/dark surfaces. Class and quest-difficulty text use its luminance
adjustment instead of multiplying RGB channels by arbitrary brightness factors.
Decorative class accents remain separate from text; native dark buttons, menus
and tooltips retain their own foreground colors. Light parchment labels omit the
black shadow used on dark surfaces. PQL class fills and selection washes stay
subtle, with a solid keyboard-selection stripe and named status labels so neither
navigation nor quest state relies only on color.

Regression checks require 4.5:1 text contrast against reference tinted surfaces
(relative luminance .29 for light and .08 for dark), including class/difficulty
extremes and all status roles. These checks are not a guarantee for arbitrary game
scenery behind a transparent POT: that user-selected mode retains bright text and
shadows. Textured edges, client scaling and font rendering still need visual QA.

## Video playback

LibChev's VideoPlayer owns the standard controls, layout, scrubbing, hints and active playback loop. ReleaseFilm drives it with a 16:9 scene and timed sound cues. The Windows feature supplies the 4:3 showcase driver through NewsCommercial and the host's footer, controller guards and dismissal through CommercialPlayer. The showcase keeps its four audio mixes, localized captions and opt-out policy. Both paths use the vendored VideoChrome atlas. Keep host policy in the adapter and add shared controls to canonical LibChev.
