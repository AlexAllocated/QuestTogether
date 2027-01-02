#!/usr/bin/env python3
"""Validate source-key translations and render deterministic addon-owned Lua tables."""
import argparse, ast, hashlib, json, re
from pathlib import Path
import sys
sys.dont_write_bytecode = True

LOCALES = {'deDE':'German', 'frFR':'French', 'esES':'European Spanish', 'esMX':'Latin American Spanish', 'ptBR':'Brazilian Portuguese', 'ruRU':'Russian', 'itIT':'Italian', 'koKR':'Korean', 'zhCN':'Simplified Chinese', 'zhTW':'Traditional Chinese'}
LITERAL = r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*' '''.strip()
LOOKUP = re.compile(r'\bL\(\s*('+LITERAL+r')\s*\)')
FORMAT = re.compile(r'%(?:[-+ #0]*\d*(?:\.\d+)?[cdiouxXeEfgGqs%])')
# Only actual slash-command words belong to the command. Prose such as
# "Type /qt to open settings" must not freeze the English word "to".
QT_COMMANDS = ('options', 'enable', 'disable', 'set', 'get', 'pql', 'compare', 'resetlayout',
               'lfg', 'notes', 'changelog', 'patchnotes', 'scan', 'help', 'debug',
               'devlogall', 'test', 'dump', 'diagnostics', 'preview', 'bubbletest',
               'discord', 'ad', 'debuglog', 'ping', 'tip', 'hint', 'companions', 'vip', 'claim',
               'focus', 'unfollow', 'cleanup')
COMMAND = re.compile(r'/qtd?(?![A-Za-z0-9_])(?: (?:'
                     + '|'.join(QT_COMMANDS) + r')(?![A-Za-z0-9_]))?')

def command_tokens(text):
    tokens=[]
    for match in COMMAND.finditer(text):
        token=match[0]
        if token == '/qt lfg':
            argument=re.match(r' (?:on|off|toggle|status)(?![A-Za-z0-9_])',text[match.end():])
            if argument:token+=argument[0]
        tokens.append(token)
    return tokens

def dumps(value): return json.dumps(value,ensure_ascii=False,indent=2)+'\n'
def digest(notes):
    return hashlib.sha256(json.dumps({k:v for k,v in notes.items() if k!='version'},sort_keys=True,ensure_ascii=False,separators=(',',':')).encode()).hexdigest()
def quote(text):
    return json.dumps(text,ensure_ascii=False).replace('\\b','\\008').replace('\\f','\\012')
def lua(value):
    if isinstance(value,str): return quote(value)
    if isinstance(value,list): return '{'+','.join(lua(v) for v in value)+'}'
    if isinstance(value,dict): return '{'+','.join('['+quote(k)+']='+lua(v) for k,v in sorted(value.items()))+'}'
    raise ValueError('unsupported Lua translation value')
def read(path):
    def unique(pairs):
        out={}
        for k,v in pairs:
            if k in out: raise ValueError('duplicate translation key: '+k)
            out[k]=v
        return out
    return json.loads(path.read_text(),object_pairs_hook=unique)
def source_strings(root):
    keys=set()
    for p in (path for d in ('','Core','Features','Native','UI') for path in (root/d).glob('**/*.lua' if d else '*.lua')):
        if p.name in ('Tests.lua','Locales.lua','NewsCommercialCaptions.lua','NewsCommercialPictureData.lua','QuestTogetherFilmData.lua','LocalizedReleaseNotes.lua','ReleaseNotes.lua','ReleaseNotesHistory.lua'): continue
        for m in LOOKUP.finditer(p.read_text()): keys.add(ast.literal_eval(m[1]))
    # QT supplies its translator to the shared player for the existing showcase.
    player = root/'Libs/libchev/VideoPlayer.lua'
    if player.exists():
        keys.update(ast.literal_eval(m[1]) for m in LOOKUP.finditer(player.read_text()))
    # Dynamic, canonical status identifiers are translated only at presentation.
    keys.update(read(root/'locales/dynamic.json'))
    return sorted(keys)
def validate_translation(source,target,formatted=True):
    if not isinstance(target,str) or not target.strip(): raise ValueError('empty translation: '+source)
    if formatted and FORMAT.findall(source):
        position=0
        while True:
            position=target.find('%',position)
            if position<0:break
            match=FORMAT.match(target,position)
            if not match:raise ValueError('invalid format token: '+source)
            position=match.end()
    # Korean particles can directly follow a command without changing its ASCII name.
    if command_tokens(source)!=command_tokens(target):raise ValueError('command changed: '+source)
    for argument in re.findall(r'<[^>]+>|\[(?:on|questID)[^\]]*\]|emoteOnQuestCompletion|on\|off\|toggle|true/false, on/off, 1/0',source):
        if '/qt' in source and argument not in target:raise ValueError('command argument changed: '+source)
    if formatted and FORMAT.findall(source)!=FORMAT.findall(target): raise ValueError('format placeholders differ: '+source)
    if re.match(r'^\s*',source)[0]!=re.match(r'^\s*',target)[0] or re.search(r'\s*$',source)[0]!=re.search(r'\s*$',target)[0]:
        raise ValueError('boundary whitespace differs: '+repr(source))
    if any(ord(c)<32 and c not in '\n\t' for c in target): raise ValueError('control character in translation')
    for token in re.findall(r'https?://[^\s]+|/qt\w*\b|\|[cCrR]|\|[HTAtah]',source):
        if token not in target: raise ValueError('missing command/markup: '+source)
# Explicit source audit: anything new that looks like prose must be localized
# or given a reviewed exemption; native identifiers and diagnostics stay stable.
TOKENS = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', re.S)
def visible_markup_text(value):
    # Audit what is displayed, not texture paths, atlas names or hyperlink data.
    # Leave escaped pipes literal rather than interpreting them as markup.
    text=value.replace('||', '\x00')
    text=re.sub(r'\|H[^|]*\|h(.*?)\|h', r'\1', text, flags=re.S)
    text=re.sub(r'\|[TA][^|]*\|[ta]', '', text)
    text=re.sub(r'\|c[0-9a-fA-F]{8}|\|r', '', text)
    return text.replace('\x00', '||')

def untranslated_literals(root):
    result={}
    for p in (path for d in ('','Core','Features','Native','UI') for path in (root/d).glob('**/*.lua' if d else '*.lua')):
        if p.name in ('Tests.lua','Localization.lua','Locales.lua','NewsCommercialCaptions.lua','NewsCommercialPictureData.lua','QuestTogetherFilmData.lua','LocalizedReleaseNotes.lua','ReleaseNotes.lua','ReleaseNotesHistory.lua','Diagnostics.lua'):continue
        text=p.read_text()
        localized={m.start(1) for m in LOOKUP.finditer(text)}
        # The registration name, dependencies and selector sources are graph keys.
        # Continue auditing ordinary display literals in the same module.
        if p.name == 'Feature.lua':
            from check_features import ENTRY
            for entry in ENTRY.finditer(text):
                localized.update(m.start() for m in TOKENS.finditer(text,entry.start(),entry.end()))
            localized.update(m.start(1) for m in re.finditer(r':(?:Select|On|WakeFeature|FeatureChanged)\(\s*("[A-Za-z0-9]+")',text))
        for m in TOKENS.finditer(text):
            raw=m[0]
            if raw[0] not in ('"', "'") or m.start() in localized:continue
            value=ast.literal_eval(raw)
            visible=visible_markup_text(value)
            if not re.search('[A-Za-z]{3}',visible):continue
            if not (visible != value or ' ' in visible or re.fullmatch('(?:[A-Z][a-z]+|[A-Z]{3,})[!:?…]?',visible)):continue
            if re.search(r'Interface\\|Fonts\\|^https?://',visible):continue
            key=str(p.relative_to(root))
            result.setdefault(key,[])
            if value not in result[key]:result[key].append(value)
    return {k:sorted(v) for k,v in sorted(result.items())}

def check(root,write=False):
    root=Path(root); sources=source_strings(root);
    audited=read(root/'locales/source_audit.json')
    if untranslated_literals(root)!=audited['exemptions']:raise ValueError('Unreviewed prose or stale exemption in locales/source_audit.json')
    outputs={root/'locales/enUS.json':dumps({s:s for s in sources})}
    tables={}
    for locale in LOCALES:
        table=read(root/'locales'/f'{locale}.json')
        if set(table)!=set(sources): raise ValueError(locale+' missing/extra source keys: '+str(set(sources)^set(table)))
        for source,target in table.items():validate_translation(source,target)
        tables[locale]=table
    outputs[root/'Locales.lua']='-- Generated by scripts/localization.py; edit locales/*.json.\nlocal _, namespace = ...\nnamespace.localizations = '+lua(tables)+'\n'
    toc=root/'QuestTogether.toc'
    metadata=toc.read_text()
    description='Quest progress chat bubbles and logs for party and nearby players.'
    metadata=re.sub(r'^## Notes-(?:deDE|frFR|esES|esMX|ptBR|ruRU|itIT|koKR|zhCN|zhTW):.*\n','',metadata,flags=re.M)
    additions=''.join('## Notes-'+locale+': '+tables[locale][description]+'\n' for locale in LOCALES)
    metadata=re.sub(r'(^## Notes:.*\n)',lambda m:m[0]+additions,metadata,count=1,flags=re.M)
    outputs[toc]=metadata
    for path,text in outputs.items():
        if write:path.write_text(text)
        elif not path.exists() or path.read_text()!=text:raise ValueError('stale generated localization: '+str(path))
    return len(sources)
def validate_release_tip(source_section,target_section,label):
    if ('tip' in source_section)!=('tip' in target_section):
        raise ValueError(label+' section tip presence mismatch')
    if 'tip' in source_section:
        for key in ('label','text'):
            try:
                validate_translation(source_section['tip'][key],target_section['tip'][key],formatted=False)
            except ValueError as error:
                raise ValueError(label+' tip '+key+': '+str(error)) from error

def validate_release_locale(source, target, label):
    """Keep topics and assets aligned, without imposing English sentence structure."""
    from check_release_notes import parse_notes
    parse_notes(dumps(target))
    if target['version'] != source['version'] or len(target['sections']) != len(source['sections']):
        raise ValueError(label+' version/section mismatch')
    for a,b in zip(source['sections'],target['sections']):
        if a.get('illustration') != b.get('illustration'):
            raise ValueError(label+' illustration mismatch')
        validate_release_tip(a,b,label)
    # Commands and links may move between sentences/bullets, but cannot disappear
    # or be translated. This is a mechanical check, not a semantic fluency test.
    def tokens(notes):
        text = '\n'.join([notes['welcome']] + [s['title']+'\n'+'\n'.join(s['items']) for s in notes['sections']])
        return set(command_tokens(text)), set(re.findall(r'https?://[^\s]+',text))
    if tokens(source) != tokens(target):
        raise ValueError(label+' commands/links mismatch')

def release_note_outputs(root,notes,previous_version=None):
    from check_release_notes import parse_notes, check_note_encoding
    root=Path(root); outputs={}; tables={}; expected=digest(notes)
    for locale in LOCALES:
        path=root/'release_notes'/f'{locale}.json'; wrapper=read(path)
        if not isinstance(wrapper,dict) or set(wrapper)!={'source_sha256','notes'} or wrapper['source_sha256']!=expected:raise ValueError(locale+' release translation is stale')
        translated=parse_notes(json.dumps(wrapper['notes'],ensure_ascii=False))
        check_note_encoding(translated, locale + ' release notes')
        if translated['version']!=(previous_version or notes['version']):raise ValueError(locale+' translated version mismatch')
        validate_release_locale({**notes,'version':translated['version']},translated,locale+' localized notes')
        translated['version']=notes['version'];tables[locale]=translated
        outputs[path]=dumps({'source_sha256':expected,'notes':translated})
    outputs[root/'LocalizedReleaseNotes.lua']='-- Generated localized release notes.\nlocal _, namespace = ...\nnamespace.releaseNotesByLocale = '+lua(tables)+'\n'
    return outputs
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[1]);p.add_argument('--write',action='store_true');a=p.parse_args()
    print(str(check(a.root,a.write))+' source strings verified in all '+str(len(LOCALES))+' translated locales')
