"""Maakt installeer.lua en LoadenCityTycoon.rbxlx uit de bestanden in src/.

Gebruik: python3 tools/bouw.py   (vanuit de hoofdmap van de repo)
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = [
    # (klasse, naam, plek, bestand)
    ("ModuleScript", "Config", "shared", "src/shared/Config.luau"),
    ("ModuleScript", "Gebouwen", "shared", "src/shared/Gebouwen.luau"),
    ("ModuleScript", "Landschap", "shared", "src/shared/Landschap.luau"),
    ("ModuleScript", "Autos", "shared", "src/shared/Autos.luau"),
    ("ModuleScript", "Geluid", "shared", "src/shared/Geluid.luau"),
    ("ModuleScript", "Vervoer", "shared", "src/shared/Vervoer.luau"),
    ("ModuleScript", "Uitjes", "shared", "src/shared/Uitjes.luau"),
    ("ModuleScript", "Interieur", "shared", "src/shared/Interieur.luau"),
    ("ModuleScript", "Pret", "SSS", "src/server/Pret.luau"),
    ("Script", "Main", "SSS", "src/server/Main.server.luau"),
    ("LocalScript", "Client", "SPS", "src/client/Client.client.luau"),
    ("LocalScript", "Verkeer", "SPS", "src/client/Verkeer.client.luau"),
    ("LocalScript", "Geluid", "SPS", "src/client/Geluid.client.luau"),
    ("LocalScript", "OV", "SPS", "src/client/OV.client.luau"),
    ("LocalScript", "Pret", "SPS", "src/client/Pret.client.luau"),
    ("LocalScript", "Binnen", "SPS", "src/client/Binnen.client.luau"),
]


def source(path):
    text = (ROOT / path).read_text(encoding="utf-8")
    assert "]==]" not in text and "]]>" not in text, path
    return text if text.endswith("\n") else text + "\n"


def installer():
    out = [
        "-- LOADEN CITY TYCOON - installer",
        "-- Plak dit hele bestand in de Command Bar van Roblox Studio (View > Command Bar) en druk op Enter.",
        "",
        'local RS = game:GetService("ReplicatedStorage")',
        'local SSS = game:GetService("ServerScriptService")',
        'local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")',
        "",
        "local function put(class, name, parent, source)",
        "\tlocal old = parent:FindFirstChild(name)",
        "\tif old then old:Destroy() end",
        "\tlocal inst = Instance.new(class)",
        "\tinst.Name = name",
        "\tinst.Source = source",
        "\tinst.Parent = parent",
        "\treturn inst",
        "end",
        "",
        'local shared = RS:FindFirstChild("Shared") or Instance.new("Folder")',
        'shared.Name = "Shared"',
        "shared.Parent = RS",
        "",
    ]
    for cls, name, parent, path in SCRIPTS:
        out.append(f'put("{cls}", "{name}", {parent}, [==[\n{source(path)}]==])\n')
    out += [
        'local base = workspace:FindFirstChild("Baseplate")',
        "if base then base:Destroy() end",
        "-- Het grijze startblok weg (het spel maakt zelf een onzichtbare startplek)",
        "for _, d in workspace:GetDescendants() do",
        '\tif d:IsA("SpawnLocation") then d:Destroy() end',
        "end",
        "",
        'print("Loaden City Tycoon geinstalleerd! Druk op Play.")',
        "",
    ]
    return "\n".join(out)


def place():
    ref = [0]

    def r():
        ref[0] += 1
        return f"RBX{ref[0]:08X}"

    def script(cls, name, path, ind):
        p = " " * ind
        return (f'{p}<Item class="{cls}" referent="{r()}">\n{p}  <Properties>\n'
                f'{p}    <string name="Name">{name}</string>\n'
                f'{p}    <ProtectedString name="Source"><![CDATA[{source(path)}]]></ProtectedString>\n'
                f'{p}  </Properties>\n{p}</Item>\n')

    def svc(cls, inner="", ind=2):
        p = " " * ind
        return (f'{p}<Item class="{cls}" referent="{r()}">\n{p}  <Properties>\n'
                f'{p}    <string name="Name">{cls}</string>\n{p}  </Properties>\n{inner}{p}</Item>\n')

    by = {}
    for cls, name, parent, path in SCRIPTS:
        by.setdefault(parent, []).append((cls, name, path))
    x = ['<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
         'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n']
    ws_ref = r()
    x.append(f'  <Item class="Workspace" referent="{ws_ref}">\n    <Properties>\n      <string name="Name">Workspace</string>\n    </Properties>\n  </Item>\n')
    x.append(svc("Lighting"))
    shared_items = "".join(script(c, n, p, 6) for c, n, p in by["shared"])
    folder = (f'    <Item class="Folder" referent="{r()}">\n      <Properties>\n        <string name="Name">Shared</string>\n'
              f'      </Properties>\n{shared_items}    </Item>\n')
    x.append(svc("ReplicatedStorage", folder))
    x.append(svc("ServerScriptService", "".join(script(c, n, p, 4) for c, n, p in by["SSS"])))
    sps = svc("StarterPlayerScripts", "".join(script(c, n, p, 6) for c, n, p in by["SPS"]), 4)
    x.append(svc("StarterPlayer", sps))
    x.append(svc("Players"))
    x.append(svc("StarterGui"))
    x.append("</roblox>\n")
    return "".join(x)


if __name__ == "__main__":
    (ROOT / "installeer.lua").write_text(installer(), encoding="utf-8")
    (ROOT / "LoadenCityTycoon.rbxlx").write_text(place(), encoding="utf-8")
    print("installeer.lua en LoadenCityTycoon.rbxlx gemaakt")
