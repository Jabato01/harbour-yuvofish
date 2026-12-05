#!/usr/bin/env python3
"""Static checks for the QML/JS sources, for machines without the Sailfish SDK.

- every .js library parses (node --check, after removing `.pragma library`)
- every JavaScript block inside .qml parses (functions and signal handlers)
- brackets balance in every .qml file
- every Qt.resolvedUrl("X.qml") target exists
- every capitalised type used in a .qml file is known (Silica/QtQuick or ours)
- no custom property shadows a property of Item/Page (data, status, ...)
- every image://theme/icon-* exists on Sailfish OS 5 (tools/sailfish-icons.txt,
  the theme's icon list taken from a phone)
- no JavaScript newer than ES5 and no API newer than Qt 5.6 (the phone's Qt):
  node accepts ES6, the phone's QML engine does not

    python3 tools/check.py
"""
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QML = os.path.join(ROOT, "qml")
errors = []

KNOWN_TYPES = set("""
Item Rectangle Image Text Column Row Grid Flow Repeater Loader Component Timer Connections QtObject ListModel ListElement
MouseArea Behavior NumberAnimation ShaderEffect Binding
ApplicationWindow Page Dialog CoverBackground CoverActionList CoverAction SilicaFlickable SilicaListView PullDownMenu PushUpMenu
MenuItem ContextMenu PageHeader DialogHeader SectionHeader Label TextField TextArea PasswordField SearchField TextSwitch Switch
Button IconButton ButtonLayout ComboBox ValueButton DetailItem ListItem BackgroundItem BusyIndicator ViewPlaceholder
VerticalScrollDecorator Remorse Theme Screen PageStatus PageStackAction BusyIndicatorSize TruncationMode Cover Clipboard
Qt Text TextInput Easing Locale Math JSON Array String Number Date Object Api DateTime EnterKey
""".split())
SHADOWED = {"data", "status", "children", "parent", "state", "states", "visible", "enabled", "width", "height", "x", "y",
            "opacity", "focus", "clip", "resources", "anchors", "model", "layer"}


def ours():
    names = set()
    for d in ("components", "pages", "cover"):
        for f in os.listdir(os.path.join(QML, d)):
            if f.endswith(".qml"):
                names.add(f[:-4])
    return names


def strip_strings_and_comments(text):
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            j = text.find("\n", i)
            i = n if j < 0 else j
            continue
        if text.startswith("/*", i):
            j = text.find("*/", i + 2)
            i = n if j < 0 else j + 2
            continue
        if c in "\"'":
            q = c
            i += 1
            while i < n and text[i] != q:
                i += 2 if text[i] == "\\" else 1
            i += 1
            out.append('""')
            continue
        if c == "/" and out and re.search(r"[(,=:!&|?{};\[]\s*$", "".join(out[-20:])):
            # regex literal
            j = i + 1
            while j < n and text[j] != "/" and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            if j < n and text[j] == "/":
                i = j + 1
                while i < n and text[i].isalpha():
                    i += 1
                out.append("/x/")
                continue
        out.append(c)
        i += 1
    return "".join(out)


def check_balance(path, text):
    s = strip_strings_and_comments(text)
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    line = 1
    for ch in s:
        if ch == "\n":
            line += 1
        elif ch in "([{":
            stack.append((ch, line))
        elif ch in ")]}":
            if not stack or stack[-1][0] != pairs[ch]:
                errors.append("%s:%d: unbalanced '%s'" % (path, line, ch))
                return
            stack.pop()
    if stack:
        errors.append("%s:%d: unclosed '%s'" % (path, stack[-1][1], stack[-1][0]))


def js_blocks(text):
    """Yields (line, code) for functions and multi-line handler blocks."""
    for m in re.finditer(r"^(\s*)function\s+\w+\s*\([^)]*\)\s*\{", text, re.M):
        start = m.end() - 1
        body = match_brace(text, start)
        if body is not None:
            yield text.count("\n", 0, m.start()) + 1, "(function " + text[m.start():start].strip()[len("function"):] + text[start:body + 1] + ")"
    for m in re.finditer(r"^\s*(on[A-Z]\w*|[a-z]\w*(?:\.[a-z]\w*)?)\s*:\s*\{\s*$", text, re.M):
        start = m.end() - 1
        while text[start] != "{":
            start -= 1
        body = match_brace(text, start)
        if body is None:
            continue
        code = text[start:body + 1]
        # A property group like `anchors { ... }` or an object is not code.
        if not m.group(1).startswith("on") and m.group(1) not in ("text", "value", "options", "model", "color", "inputMethodHints", "checklist", "shown", "secret", "pathParams", "mealTypes", "readonly"):
            continue
        yield text.count("\n", 0, m.start()) + 1, "(function () " + code + ")"


def match_brace(text, start):
    depth = 0
    s = text
    i = start
    n = len(s)
    while i < n:
        c = s[i]
        if c in "\"'":
            q = c
            i += 1
            while i < n and s[i] != q:
                i += 2 if s[i] == "\\" else 1
        elif s.startswith("//", i):
            i = s.find("\n", i)
            if i < 0:
                return None
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return None


ES6_RE = re.compile(r"=>|\blet\s|\bconst\s|`|\.includes\(|\.startsWith\(|\.endsWith\(|\.padStart\(|\.padEnd\("
                    r"|Object\.(?:assign|values|entries)|\.find(?:Index)?\(|Array\.from|\.repeat\(|Number\.is"
                    r"|\.fill\(|(?:top|bottom|left|right)Padding|Qt\.labs|\.\.\.[A-Za-z]|Qt\.callLater"
                    r"|\bclass\s+\w+\s*\{|\bfor\s*\(\s*(?:var\s+)?\w+\s+of\b")


def es5_check(path, text):
    for i, line in enumerate(strip_strings_and_comments(text).split("\n"), 1):
        m = ES6_RE.search(line)
        if m:
            errors.append("%s:%d: not available in Qt 5.6: %s" % (path, i, m.group(0)))


def node_check(code, label):
    with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False) as f:
        f.write(code)
        name = f.name
    r = subprocess.run(["node", "--check", name], capture_output=True, text=True)
    os.unlink(name)
    if r.returncode != 0:
        msg = [l for l in r.stderr.splitlines() if "Error" in l]
        errors.append("%s: JS syntax: %s" % (label, msg[0] if msg else r.stderr.strip()[:200]))


def main():
    names = ours()
    components = set(f[:-4] for f in os.listdir(os.path.join(QML, "components")) if f.endswith(".qml"))
    for dirpath, _, files in os.walk(QML):
        for f in sorted(files):
            path = os.path.join(dirpath, f)
            rel = os.path.relpath(path, ROOT)
            text = open(path, encoding="utf-8").read()
            if f.endswith((".js", ".qml")) and f not in ("Catalog.js", "TranslatableStrings.js"):
                es5_check(rel, text)
            if f.endswith(".js"):
                node_check(text.replace(".pragma library", ""), rel)
                continue
            if not f.endswith(".qml"):
                continue
            check_balance(rel, text)
            for line, code in js_blocks(text):
                node_check(code, "%s:%d" % (rel, line))
            for m in re.finditer(r'Qt\.resolvedUrl\("([^"]+)"\)', text):
                target = os.path.normpath(os.path.join(dirpath, m.group(1)))
                if not os.path.exists(target):
                    errors.append("%s: missing %s" % (rel, m.group(1)))
            code_only = strip_strings_and_comments(text)
            ours_here = set(os.listdir(dirpath))
            for m in re.finditer(r"^\s*([A-Z]\w*)\s*\{", code_only, re.M):
                t = m.group(1)
                if t in components and t + ".qml" not in ours_here and '"../components"' not in text and '"components"' not in text:
                    errors.append("%s: uses %s without import \"../components\"" % (rel, t))
            for m in re.finditer(r"^\s*([A-Z]\w*)\s*\{", code_only, re.M):
                t = m.group(1)
                if t not in KNOWN_TYPES and t not in names:
                    errors.append("%s: unknown type %s" % (rel, t))
            for m in re.finditer(r"^\s*(?:readonly\s+)?property\s+\w+\s+(\w+)", text, re.M):
                if m.group(1) in SHADOWED:
                    errors.append("%s: property '%s' shadows a built-in property" % (rel, m.group(1)))
    icons = set(open(os.path.join(ROOT, "tools", "sailfish-icons.txt")).read().split())
    for dirpath, _, files in os.walk(QML):
        for f in files:
            if f.endswith((".qml", ".js")):
                text = open(os.path.join(dirpath, f), encoding="utf-8").read()
                for m in re.finditer(r"image://theme/(icon-[a-z0-9-]+)", text):
                    if m.group(1) not in icons:
                        errors.append("%s: theme icon %s does not exist" % (os.path.relpath(os.path.join(dirpath, f), ROOT), m.group(1)))
    for e in errors:
        print(e)
    print("%d problem(s)" % len(errors))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
