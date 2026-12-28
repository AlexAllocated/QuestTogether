# SPDX-License-Identifier: GPL-3.0-only
"""Validation impact of audited module boundaries. Unclassified paths stay full."""
PRESENTATION = {
    "Features/Settings/Options.lua", "Features/Settings/MoreAddons.lua", "Features/Settings/PresetWindow.lua", "Features/Windows/ReleaseNotesWindow.lua", "Features/Windows/Hints.lua",
    "Features/QuestLog/QuestCompareWindow.lua", "Features/QuestLog/QuestComparePreview.lua", "Features/QuestLog/QuestCompareChainPreview.lua",
    "Features/QuestLog/QuestCompareFilters.lua", "Features/QuestLog/QuestCompareGamepad.lua", "Features/QuestLog/QuestCompareInteraction.lua",
    "Features/QuestLog/QuestCompareChains.lua", "UI/Components/WindowLayout.lua", "UI/Themes/WindowTheme.lua", "UI/Components/OwnedUI.lua",
    "Features/Maps/MapOverlayPool.lua", "Features/Maps/PartyWaypointPins.lua", "Features/Windows/PlayerTooltipPresenter.lua",
    "ReleaseNotes.lua", "ReleaseNotesHistory.lua", "LocalizedReleaseNotes.lua", "Locales.lua",
}
PRESENTATION.update({
    "Native/NameplateAccess.lua", "Features/Nameplates/NameplateQuests.lua", "Features/Nameplates/NameplateDecorations.lua",
    "Features/Nameplates/PersonalBubbles.lua", "Features/Nameplates/PersonalBubbleSettings.lua", "Features/Nameplates/AnnouncementBubbles.lua",
    "Features/Nameplates/Nameplates.lua", "Features/Announcements/ChatLog.lua", "Features/Announcements/ChatActions.lua", "Features/Announcements/AnnouncementPresentation.lua",
    "Features/Maps/WaypointActions.lua", "Features/Windows/Commands.lua", "Native/ClientDiagnostics.lua", "Features/QuestLog/QuestComparePresenter.lua",
})
# Changes at these boundaries can affect traffic or shared lifetimes. Keep the
# large population simulations, order checks and tooling coverage for them.
SHARED_RUNTIME = {
    "Core/Bootstrap.lua", "Core/Lifecycle.lua", "Native/NativeAccess.lua", "Native/NativeQuestValues.lua",
    "Native/NativeChat.lua", "Native/NativeUnits.lua", "Native/NativeQuests.lua", "Native/NativeMap.lua", "Native/NativeUI.lua",
    "Features/Settings/SettingsCatalog.lua", "Features/Settings/Settings.lua", "Features/Settings/SettingsEffects.lua", "Features/Settings/FeatureOptions.lua",
    "Core/HotPathState.lua", "Core/HotPathRuntime.lua", "Features/Quests/QuestTracking.lua", "Features/Announcements/AnnouncementPolicy.lua",
}
