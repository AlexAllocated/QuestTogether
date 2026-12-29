"""Each fixture plants one defect into the loaded addon, without changing any files."""
from check_features import ROOT, check

qt = (ROOT/'QuestTogether.toc').is_file()
owner = 'Audio' if qt else 'HUD'
path = 'Features/'+owner+'/Feature.lua'
source = (ROOT/path).read_text()
state = 'self.partyQuestSyncState = nil' if qt else 'H.live.enabled = false'
for snippet, expected in (
    ('local ref = a.partyQuestSyncState; ref.members = {}', 'cannot mutate'),
    ('a.partyQuestSyncState, a.audioState = nil, nil', 'cannot mutate'),
    ('a:GetPartyQuestSyncMember("peer").entries = {}', 'cannot mutate'),
    ('a:UpdatePartyQuestSync()', 'undeclared command dependency'),
    ('globalMissing = 3', 'undeclared global'),
    ('if policy then return end', 'undeclared global'),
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

# Validate the scaffold against the actual manifest without editing a linked addon.
import shutil
import tempfile
from pathlib import Path
from new_feature import create

with tempfile.TemporaryDirectory() as temp:
    root = Path(temp)
    toc = 'QuestTogether.toc' if qt else 'chocolatebars.toc'
    for filename in [toc, 'scripts/feature_policy.json'] + [
            line.strip().replace(chr(92), '/') for line in (ROOT/toc).read_text().splitlines()
            if line.strip().endswith('.lua')]:
        dest = root/filename
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT/filename, dest)
    count = check(root)
    create(root, 'ExampleFeature', [owner])
    assert check(root)==count+1
    before = (root/toc).read_bytes()
    for name, dependencies in [('ExampleFeature', []), ('InvalidName', ['Unknown']), ('../Escape', [])]:
        try:
            create(root, name, dependencies)
        except (ValueError, FileExistsError):
            pass
        else:
            raise AssertionError(name)
        assert (root/toc).read_bytes()==before
print('Feature scaffold and manifest checks passed')
