#!/usr/bin/env python3
"""Ownership, capability and composition contracts; behavior is checked separately."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check(root=ROOT, source_overrides=None):
    root = Path(root)
    sources = {str(p.relative_to(root)): p.read_text() for d in ("","Core","Features","Native","UI") for p in (root/d).glob("**/*.lua" if d else "*.lua") if p.name != "Tests.lua"}
    sources.update(source_overrides or {})
    errors = []
    def only(pattern, owners, description):
        for name, text in sources.items():
            if name not in owners and re.search(pattern, text): errors.append(name + ": " + description)
    only(r"\bGetBuildInfo\b", {"Native/ClientDiagnostics.lua", "Features/Diagnostics/Diagnostics.lua"},
         "client version/build reads are diagnostics only; gate on capabilities")
    only(r"\b(?:clientVersion|clientBuild)\s*(?:==|~=|<=|>=|<|>)", {"Native/ClientDiagnostics.lua", "Features/Diagnostics/Diagnostics.lua"},
         "client version/build values must not gate runtime behavior")
    only(r"\b(?:worldQuestAreaStateByQuestID|bonusObjectiveAreaStateByQuestID|nameplateQuestStateByGuid|nameplateQuestTextCache)\b",
         set(), "transient state belongs to its domain store, not legacy aliases")
    only(r"function (?:QT|QuestTogether):(?:NewPlayerPresenceState|GetQTPlayerPresenceState|CommitQuestPartnerObservation|StorePlayerVersionRecord|StorePlayerTooltipStats)\(",
         {"Features/Locations/PlayerPresence.lua"}, "player presence records belong to PlayerPresence")
    only(r"function (?:QT|QuestTogether):CompileSingleStringMessagePattern\(",
         {"Native/NativeAccess.lua"}, "native single-string format compilation has one implementation")
    if re.search(r"self\.API\.Delay\s*\(|chainPreviewJobs", sources["Features/QuestLog/QuestCompareChainPreview.lua"]):
        errors.append("chain preview must use the shared work scheduler")
    only(r"function (?:QT|QuestTogether):(?:EnsureRuntimeStateStore|NewRuntimeStateStore)\(", {"Core/HotPathState.lua"},
         "runtime state construction belongs to HotPathState")
    only(r"function (?:QT|QuestTogether):(?:ValidateSetting|RegisterSetting|GetSettingDefinition)\(", {"Features/Settings/SettingsCatalog.lua"},
         "option definitions and validation belong to SettingsCatalog")
    only(r"function (?:QT|QuestTogether):(?:ApplySettingsTransaction|ApplyFeaturePolicies)\(", {"Features/Settings/SettingsEffects.lua"},
         "ordered setting effects belong to SettingsEffects")
    only(r"(?:PLATER_INITIAL|SchedulePlaterStartup|RegisterCommunicationPolicy|DidObjectiveProgressIncrease)", set(),
         "retired timer and compatibility machinery must not return")
    only(r"\.API\.(?:IsWorldQuest|GetTaskQuestInfoByQuestID)\s*\(", {"Features/Quests/QuestObservations.lua"},
         "native quest classification belongs to QuestObservations")
    only(r"\b[A-Za-z_]\w*\.API\.SendAddonMessage\b", {"Features/Network/Transport.lua"}, "native addon sends belong to Transport")
    only(r"\b(?:PlaySoundFile|StopSound)\s*\(", {"Features/Audio/Audio.lua"}, "native QT audio playback belongs to Audio")
    only(r"(?:SmartNavigation|FrameControlsManager)\s*[:.]\s*(?:FrameShown|FrameHidden|HandlePopupShown|SetTargetButtonForFrame|RefreshButtonGroups|SetScrollFrameForFrame)\s*\(",
         {"Features/Controller/GamepadIntegration.lua"}, "native controller ownership belongs to GamepadIntegration")
    only(r"\b(?:SetOverrideBinding|SetBindingClick|SetBinding|SetGamePadCursorControl)\s*\(",
         set(), "QT must not assign native keyboard or gamepad controls")
    only(r"\b(?:CreateMacro|EditMacro|DeleteMacro|PickupMacro|PlaceAction)\b",
         {"Features/Controller/GamepadLauncher.lua"}, "one-time default action-bar setup belongs to GamepadLauncher")
    only(r'"SetAppearanceField"|"UpdateShownUnits"', {"Native/PartyMapNative.lua"},
         "native group marker appearance belongs to PartyMapNative")
    only(r"peerUpdateContext|WithPeerUpdateContext", set(), "peer observations must be explicit")
    only(r"function (?:QuestTogether|QT):(?:ConfigureWindowController|DismissManagedWindow)\(",
         {"UI/Components/WindowController.lua"}, "window lifecycle belongs to WindowController")
    only(r"\bdefaultPreset\b|\bGetPresetValues\s*\(", {"Features/Settings/Presets.lua"},
         "preset identities seed settings only; runtime services must read ordinary options")
    only(r"function (?:QuestTogether|QT):(?:SetOption|SetOptions|ApplyActiveProfileState|InitializeDatabase)\(",
         {"Features/Settings/Settings.lua"}, "settings mutations belong to Settings")
    only(r"function (?:QuestTogether|QT):(?:UpdatePlayerCommunications|InitializeRuntimeCoordinator)\(",
         {"Core/Runtime.lua","Features/Locations/Feature.lua"}, "periodic publication belongs to RuntimeCoordinator")
    only(r"function (?:QuestTogether|QT):(?:Publish|Emit|Request|Respond|SubmitCommunication)\(",
         {"Features/Network/CommunicationCoordinator.lua"}, "typed submissions belong to CommunicationCoordinator")
    only(r"\b(?:global|db\.global)\.recentCompanions\b", {"Features/Party/RecentCompanions.lua"},
         "private companion history belongs to RecentCompanions")
    only(r"function (?:QuestTogether|QT):(?:PublishPreparedAnnouncement|ResetObjectiveAnnouncements)\(",
         {"Features/Announcements/ObjectiveAnnouncements.lua"}, "objective burst aggregation belongs to ObjectiveAnnouncements")
    only(r"function (?:QuestTogether|QT):(?:BuildCommFrames|DecodeCommFrame|EncodeCommRecord|DecodeCommRecord)\(",
         {"Features/Network/CommsProtocol.lua"}, "wire schemas and framing belong to CommsProtocol")
    only(r"\b(?:BulkTransfer|PingPages|EncodePingResponsePayload|SerializeWireMessage|DeserializeWireMessage|SendWireMessageToAnnouncementRoutes|RememberDirectCommPeer|ScheduleGeographicPingReply)\b",
         set(), "retired communication paths must not return")
    for name in ("Features/Network/CommsTransfer.lua", "Features/Network/Transport.lua", "Features/Network/CommunicationCoordinator.lua", "Features/Network/PingCommunication.lua", "Features/QuestLog/QuestCompareCommunication.lua", "Features/Party/PartyQuestSync.lua", "Features/Party/PartyQuestProgress.lua", "Features/Diagnostics/DeveloperDiagnostics.lua", "Features/Network/DeveloperAnnouncements.lua", "Features/Network/VIPIdentity.lua", "Features/Network/MeshNetwork.lua", "Features/Network/MeshPublications.lua"):
        if re.search(r"\.API\.(?:Delay|NewTicker|NewTimer)\s*\(", sources.get(name, "")):
            errors.append(name + ": network progression belongs to RuntimeCoordinator")
    only(r'\bdistribution\s*=\s*"CHANNEL"', set(), "channel membership is directory-only; never publish addon payloads")
    only(r'QuestTogether2|HandleGeographicDiscovery|RecordTransportChannelRefusal', set(), "retired protocol and channel send recovery must not return")
    only(r'\.API\.(?:GetChannelRosterInfo|GetChannelDisplayInfo|SetSelectedDisplayChannel)\s*\(', {"Features/Network/MeshNetwork.lua"},
         "directory roster selection belongs to MeshNetwork")
    only(r'function (?:QuestTogether|QT):DispatchVerifiedMeshRecord\(', {"Features/Network/CommunicationCoordinator.lua"},
         "verified public observations enter through the coordinator")
    if re.search(r"API\.(?:GetQuestLogInfo|GetNumQuestLogEntries)", sources["Features/Quests/TaskArea.lua"]):
        errors.append("TaskArea must reduce observations, not scan the log")
    if re.search(r"(?:owner|live)\.partyNavigationState\s*=", sources["Features/QuestLog/QuestComparePreview.lua"]):
        errors.append("preview cannot replace live focus state")
    toc = [line.strip() for line in (root / "QuestTogether.toc").read_text().splitlines()
           if line.strip() and not line.startswith("#")]
    test_toc = [line.strip() for line in (root / "QuestTogether_Tests.toc").read_text().splitlines()
                if line.strip() and not line.startswith("#")]
    from package import validate_test_manifest, validate_test_completion, PackageError
    try:
        validate_test_manifest((root / "QuestTogether_Tests.toc").read_text(), (root / "QuestTogether.toc").read_text())
        for name in test_toc:
            validate_test_completion(name, (root / name).read_bytes())
    except PackageError as error:
        errors.append(str(error))
    if any(name == "Tests.lua" or name.startswith("scripts/") or name.endswith("/SelfTests.lua") for name in toc):
        errors.append("test fixtures must load only through the on-demand test companion")
    combined = toc + test_toc
    if test_toc[0] != "scripts/test_bootstrap.lua" or test_toc[-1] != "scripts/test_complete.lua":
        errors.append("test companion must bracket all fixtures with its namespace and completion markers")
    if len(combined) != len(set(combined)): errors.append("duplicate module across live and test manifests")
    if len(toc) != len(set(toc)): errors.append("duplicate TOC module")
    order = [("Core/Bootstrap.lua", "Features/Audio/Audio.lua"), ("Features/Audio/Audio.lua", "Features/Settings/Settings.lua"), ("Core/Bootstrap.lua", "Features/Settings/Settings.lua"), ("UI/Components/QuestProgressStyle.lua", "Features/QuestLog/QuestCompareWindow.lua"),
             ("UI/Components/QuestProgressStyle.lua", "Features/Focus/QuestFocusWindow.lua"), ("UI/Components/OwnedUI.lua", "UI/Components/WindowController.lua"),
             ("UI/Components/WindowController.lua", "UI/Themes/WindowTheme.lua"), ("Core/HotPathState.lua", "Features/Quests/QuestObservations.lua"),
             ("Features/Quests/QuestObservations.lua", "Features/Quests/TaskArea.lua"), ("Features/Network/PeerState.lua", "Features/Network/PeerLifecycle.lua"),
             ("Features/Locations/PlayerPresence.lua", "Features/Nameplates/PlayerPlates.lua"), ("Features/Locations/PlayerPresence.lua", "Features/Quests/QuestPartnerQuest.lua"),
             ("Features/Network/CommsProtocol.lua", "Features/Network/Transport.lua"), ("Features/Network/Transport.lua", "Features/Network/CommsTransfer.lua"),
             ("Features/Network/CommsTransfer.lua", "Features/Network/CommunicationCoordinator.lua"),
             ("Features/Network/CommunicationCoordinator.lua", "Features/Network/MeshNetwork.lua"), ("Features/Network/MeshNetwork.lua", "Features/Network/MeshPublications.lua"),
             ("Features/Network/CommunicationCoordinator.lua", "Features/QuestLog/QuestCompareCommunication.lua"),
             ("Features/Network/CommunicationCoordinator.lua", "Features/Network/PingCommunication.lua"),
             ("scripts/network_fixture.lua", "scripts/regression_network_v2.lua"),
             ("Features/Focus/PartyFocusController.lua", "Features/Focus/PartyNavigation.lua"), ("Features/Maps/MapOverlayPool.lua", "Features/Maps/LocationPins.lua"),
             ("Features/Windows/PlayerTooltipPresenter.lua", "Features/Maps/MapOverlayControls.lua"),
             ("Features/Maps/MapOverlayControls.lua", "Features/Maps/LocationPins.lua"), ("Tests.lua", "scripts/ui_fixture.lua")]
    order.extend([("Features/Locations/PlayerNotes.lua", "Features/Party/RecentCompanions.lua"),
                  ("Features/Locations/PlayerLocations.lua", "Features/Maps/MapLocationPresentation.lua"),
                  ("Features/Maps/MapLocationPresentation.lua", "Features/Maps/LocationPins.lua"),
                  ("Features/Party/PartyState.lua", "Features/Maps/PartyMapRoster.lua"),
                  ("Features/Maps/PartyMapRoster.lua", "Features/Maps/PartyMapPins.lua"),
                  ("Native/PartyMapNative.lua", "Features/Maps/PartyMapPins.lua"),
                  ("Features/Announcements/ObjectiveAnnouncements.lua", "Core/EventHandlers.lua")])
    from architecture_domains import PRESENTATION, SHARED_RUNTIME
    for name in PRESENTATION | SHARED_RUNTIME:
        if name not in toc: errors.append("validation domain names missing module: " + name)
    if PRESENTATION & SHARED_RUNTIME: errors.append("conflicting validation domains")
    order.extend([("Core/Bootstrap.lua", "Native/NativeAccess.lua"), ("Native/NativeAccess.lua", "Native/ClientDiagnostics.lua"),
                  ("Native/NativeAccess.lua", "Native/NativeQuestValues.lua"), ("Features/Settings/SettingsCatalog.lua", "Features/Audio/Audio.lua"),
                  ("Core/HotPathState.lua", "Native/NameplateAccess.lua"), ("Native/NameplateAccess.lua", "Features/Nameplates/NameplateQuests.lua"),
                  ("Native/NameplateAccess.lua", "Features/Nameplates/PersonalBubbles.lua"), ("Features/Nameplates/PersonalBubbles.lua", "Features/Nameplates/AnnouncementBubbles.lua"),
                  ("Features/QuestLog/QuestComparePresenter.lua", "Features/QuestLog/QuestCompareChains.lua")])
    for before, after in order:
        if before not in combined or after not in combined or combined.index(before) >= combined.index(after):
            errors.append(f"load {before} before {after}")
    if toc[-1] != "Core/Lifecycle.lua": errors.append("bootstrap must follow all service definitions")
    for name in sources:
        if name not in toc: errors.append("production module is not in the live manifest: " + name)
    for name in combined:
        if not (root / name).is_file(): errors.append("missing live module: " + name)
    if errors: raise ValueError("\n".join(errors))
    from check_features import check as check_features
    check_features(root)
    return len(toc)

if __name__ == "__main__":
    print(f"Architecture ownership and load order verified across {check()} live modules")
