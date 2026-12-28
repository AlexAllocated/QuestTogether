"""Create one owned feature and register it in the current addon's load order."""
import argparse
import re
from pathlib import Path

from check_features import check, ROOT


def create(root, name, dependencies):
    root = Path(root)
    if not re.fullmatch(r"[A-Z][A-Za-z0-9]*", name):
        raise ValueError("Use a PascalCase feature name")
    if len(dependencies) != len(set(dependencies)):
        raise ValueError("Repeated dependency")
    for dep in dependencies:
        if not re.fullmatch(r"[A-Z][A-Za-z0-9]*", dep) or not (root/"Features"/dep/"Feature.lua").is_file():
            raise ValueError("Unknown feature "+dep)
    check(root)
    qt = (root/"QuestTogether.toc").is_file()
    toc = root/("QuestTogether.toc" if qt else "chocolatebars.toc")
    before = toc.read_bytes()
    previous = before.decode()
    registration = "Core/Lifecycle.lua"
    if previous.count(registration) != 1:
        raise ValueError("Cannot locate lifecycle boundary")
    entry = root/"Features"/name/"Feature.lua"
    header = ("-- SPDX-License-Identifier: GPL-3.0-only\nlocal QT = _G.QuestTogether\nQT:RegisterFeature"
              if qt else "local _, H = ...\nH.registerFeature")
    inputs = ", ".join('"'+dep+'"' for dep in dependencies)
    source = header + f'''({{
    name = "{name}", depends = {{ {inputs} }},
    start = function(f, host)
        local commit = f:Store("enabled", false)
        local enabled = f:Select("{name}", "enabled")
        function host.Set{name}Enabled(_, value)
            return commit(value == true)
        end
        function host.Is{name}Enabled()
            return enabled()
        end
        f:Own(function()
            host.Set{name}Enabled, host.Is{name}Enabled = nil, nil
        end)
    end,
}})
'''
    if not qt:
        source = source.replace("Enabled(_, value)", "Enabled(value)")
    entry.parent.mkdir()
    try:
        entry.write_text(source)
        newline = "\r\n" if "\r\n" in previous else "\n"
        toc.write_bytes(previous.replace(registration, entry.relative_to(root).as_posix()+newline+registration).encode())
        check(root)
    except BaseException:
        toc.write_bytes(before)
        entry.unlink(missing_ok=True)
        entry.parent.rmdir()
        raise
    return entry


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("name")
    parser.add_argument("--depends", nargs="+", default=[])
    options = parser.parse_args()
    print(create(ROOT, options.name, options.depends))
