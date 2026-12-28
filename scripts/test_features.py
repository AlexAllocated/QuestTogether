"""Each fixture plants one defect into the loaded addon, without changing any files."""
from check_features import ROOT, check

qt = (ROOT/'QuestTogether.toc').is_file()
owner = 'Audio' if qt else 'HUD'
path = 'Features/'+owner+'/Feature.lua'
source = (ROOT/path).read_text()
state = 'self.partyQuestSyncState = nil' if qt else 'H.live.enabled = false'
for snippet, expected in (
    ('f:On("Unknown","changed",paint)', 'undeclared subscription'),
    ('C_Timer.After(1,paint)', 'unmanaged timer'),
    ('frame:SetScript("OnUpdate",paint)', 'unmanaged timer'),
    ('if clientBuild >= 123 then paint() end', 'version gate'),
    ('C_ChatInfo.SendAddonMessage(prefix)', 'native call'),
    (state, 'cannot mutate'),
    ('a:FeatureChanged("Diagnostics","status")', 'cannot publish'),
    ('a:WakeFeature("Diagnostics","test")', 'undeclared effect dependency'),
):
    try:
        check(overrides={path: source+'\n'+snippet})
    except ValueError as exc:
        assert expected in str(exc),exc
    else:
        raise AssertionError(snippet)
for filename, text, expected in (
    ('Features/Unlisted/View.lua','', 'missing TOC'),
    (path,'', 'invalid feature declaration'),
    (path,'local _,H=...\nH.registerFeature({name = "'+owner+'",depends = {},start = function(f) frame:RegisterEvent("EVENT") end})','missing lifecycle cleanup')
):
    try:
        check(overrides={filename:text})
    except ValueError as exc:
        assert expected in str(exc),exc
    else:
        raise AssertionError(filename)
print("Feature guard negative fixtures passed")
