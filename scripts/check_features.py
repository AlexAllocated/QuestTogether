"""Feature contracts for the LibChev hosts. No WoW installation required."""
from pathlib import Path
import re
import json
import subprocess
from functools import lru_cache

ROOT = Path(__file__).resolve().parents[1]
ENTRY = re.compile(r'(?:RegisterFeature|registerFeature)\s*\(\s*\{\s*name\s*=\s*"([A-Za-z0-9]+)"\s*,\s*depends\s*=\s*\{([^}]*)\}')
WATCH = re.compile(r':(?:On|Select)\(\s*"([A-Za-z0-9]+)"')
WRITE = re.compile(r'\b(?:H|QT|self|addon|a|host)\.([A-Za-z_]+)(?:\.\w+|\[[^\]]+\])*\s*=(?!=)')
GATE = re.compile(r'\b(?:clientBuild|clientVersion|interfaceVersion|WOW_PROJECT_VERSION|buildNumber|interfaceNumber)\b\s*(?:[<>~]=?|==)')
BUILD_READ = re.compile(r"\bGetBuildInfo\s*\(")
NATIVE = re.compile(r'\b(?:C_(?:ChatInfo|QuestLog|SuperTrack|Map|UnitAuras|Spell|ActionBar|Item)\.\w+|SetOverrideBinding\w*|ClearOverrideBindings|SendAddonMessage|RegisterAddonMessagePrefix|UnitGUID|UnitName|UnitFullName|GetRealmName|GetQuestLogTitle|GetQuestLogLeaderBoard)\s*\(')
TIMER = re.compile(r"""\b(?:C_Timer\.(?:After|NewTimer|NewTicker)|API\.(?:Delay|NewTimer|NewTicker))\s*\(|:SetScript\(\s*["']OnUpdate["']\s*,\s*(?!\s*nil\b)""")
RESOURCE = re.compile(r':(?:RegisterEvent|RegisterCallback|RegisterUnitEvent|SetScript)\s*\(')


# Inspect the actual Lua 5.1 compiler's resolution of globals, assignment
# targets and simple aliases. No execution, no parsing comments as Lua.
INSTRUCTION = re.compile(r'^\s*(\d+)\s+\[(\d+)\]\s+(\w+)\s+(-?\d+)(?:\s+(-?\d+))?(?:\s+(-?\d+))?')
KEY = re.compile(r'; "(\w+)"')
@lru_cache(maxsize=256)
def compiled(text):
    proc = subprocess.run(['luac5.1', '-l', '-p', '-'], input=text, text=True,
                          capture_output=True, errors='replace')
    if proc.returncode:
        raise ValueError(proc.stderr.strip())
    return proc.stdout

def check_instructions(path, text, policy, graph, errors):
    owner = path.split('/')[1] if path.startswith('Features/') else None
    try:
        listing = compiled(text)
    except ValueError as exc:
        errors.append(f'{path} {exc}')
        return
    aliases, methods = {}, {}
    for row in listing.splitlines():
        match = INSTRUCTION.match(row)
        if not match:
            continue
        pc, line, op, dest, source, _ = match.groups()
        if pc == '1':
            aliases.clear()
            methods.clear()
        if op in ('GETGLOBAL', 'SETGLOBAL'):
            name = row.split(';')[-1].strip()
            allowed = policy['readGlobals' if op == 'GETGLOBAL' else 'writeGlobals']
            if name not in allowed:
                errors.append(f'{path}:{line} undeclared global {name}')
        if not owner:
            continue
        key = KEY.search(row)
        field = key[1] if key else None
        if op == 'SETTABLE':
            # Lua emits a SETTABLE for each LHS in a multiple assignment.
            state = aliases.get(dest) or field
            expected = policy['states'].get(state)
            if expected and expected != owner and not (
                    state == 'partyNavigationState' and path in (
                        'Features/QuestLog/QuestComparePreview.lua','Features/QuestLog/QuestCompareChainPreview.lua')):
                errors.append(f'{path}:{line} cannot mutate {state} owned by {expected}')
            continue
        if op in ('SETGLOBAL','SETUPVAL','JMP','RETURN','TEST','EQ','LT','LE','CLOSE','SETLIST'):
            continue
        parent = aliases.get(source)
        aliases.pop(dest, None)
        method = methods.pop(dest, None)
        if op == 'SELF':
            expected = policy['commands'].get(field)
            if expected and expected != owner and expected not in graph.get(owner, []):
                errors.append(f'{path}:{line} undeclared command dependency {expected}.{field}')
            methods[dest] = field
        elif op == 'CALL' and method in policy['queries']:
            aliases[dest] = policy['queries'][method]
        elif op == 'GETTABLE' and field in policy['states']:
            aliases[dest] = field
        elif op in ('MOVE','GETTABLE') and parent:
            aliases[dest] = parent

def check(root=ROOT, overrides=None):
    root = Path(root)
    qt = (root/'QuestTogether.toc').exists()
    toc = root/('QuestTogether.toc' if qt else 'chocolatebars.toc')
    live = [line.strip().replace(chr(92),'/') for line in toc.read_text().splitlines() if line.strip().endswith('.lua')]
    policy = json.loads((root/'scripts/feature_policy.json').read_text())
    files = {file.relative_to(root).as_posix(): file.read_text()
             for directory in ('Core','Features','UI','Native') for file in (root/directory).rglob('*.lua')}
    files.update(overrides or {})
    errors, graph = [], {}
    for path in live:
        if not (root/path).is_file() or live.count(path)!=1:
            errors.append(path+' missing or duplicated in live manifest')
    for path, text in files.items():
        if path not in live:
            errors.append(path+' missing TOC registration')
        code = re.sub(r'--\[\[.*?\]\]|--[^\n]*', '', text, flags=re.S)
        matches = ENTRY.findall(code)
        if path.startswith('Features/'):
            owner=path.split('/')[1]
            if path.endswith('/Feature.lua'):
                if len(matches)!=1 or matches[0][0]!=owner or not re.search(r'start\s*=\s*function\(', code):
                    errors.append(path+' invalid feature declaration')
                    continue
                if owner in graph: errors.append(path+' duplicate feature')
                graph[owner]=re.findall(r'"(\w+)"',matches[0][1])
                if RESOURCE.search(code) and ':Own(' not in code and 'stop = function' not in code:
                    errors.append(path+' missing lifecycle cleanup')
                if path in live and not live.index('Core/Runtime.lua')<live.index(path)<live.index('Core/Lifecycle.lua'):
                    errors.append(path+' load after runtime and before lifecycle')
            elif matches:
                errors.append(path+' register only in Feature.lua')
            for state in WRITE.findall(code):
                if state=="partyNavigationState" and path in (
                    "Features/QuestLog/QuestComparePreview.lua","Features/QuestLog/QuestCompareChainPreview.lua"):
                    continue  # Isolated preview presenters have no access to live state.
                expected = policy['states'].get(state)
                if expected and owner!=expected:
                    errors.append(path+' cannot mutate '+state+' owned by '+expected)
                if state.endswith('State') and not expected:
                    errors.append(path+' undeclared state owner for '+state)
        if GATE.search(code) or (BUILD_READ.search(code) and path not in policy['diagnosticAdapters']):
            errors.append(path+' version gate or misplaced build read')
        if len(TIMER.findall(code))>policy['drivers'].get(path,{}).get('count',0):
            errors.append(path+' unmanaged timer or frame update')
        if not path.startswith('Native/'):
            for call in set(NATIVE.findall(code)):
                if call.strip().rstrip('(').strip() not in policy['native'].get(path,[]):
                    errors.append(path+' native call outside adapter '+call)
    seen=set()
    def visit(owner,stack):
        if owner in stack or owner not in graph:
            errors.append('invalid dependency chain '+' -> '.join(stack+[owner]))
        elif owner not in seen:
            for dep in graph[owner]: visit(dep,stack+[owner])
            seen.add(owner)
    for owner in graph:
        visit(owner,[])
        if len(graph[owner])!=len(set(graph[owner])):
            errors.append(owner+' duplicate dependency')
    for path,driver in policy['drivers'].items():
        if path not in files or not driver.get('reason'):
            errors.append(path+' invalid runtime exception')
    for path,text in files.items():
        if qt and (not overrides or path in overrides):
            check_instructions(path, text, policy, graph, errors)
        if not path.startswith('Features/'): continue
        owner=path.split('/')[1]
        if owner not in graph: errors.append(path+' has no registered feature')
        for source in WATCH.findall(text):
            if source!=owner and source not in graph.get(owner,[]):
                errors.append(path+' undeclared subscription to '+source)
        for source in re.findall(r'(?:WakeFeature|FeatureChanged|H\.signal|H\.defer)\(\s*"(\w+)"',text):
            if source not in graph:
                errors.append(path+' unknown feature '+source)
            elif source!=owner and source not in graph.get(owner,[]):
                errors.append(path+' undeclared effect dependency '+source)
        for source in re.findall(r'(?:FeatureChanged|H\.signal)\(\s*"(\w+)"',text):
            if source!=owner: errors.append(path+' cannot publish for '+source)
    if errors: raise ValueError('\n'.join(sorted(set(errors))))
    return len(graph)


if __name__=='__main__':
    print('Verified',check(),'feature owners and their dependencies')
