#!/usr/bin/env python3
"""Measures the public API of OpenSwiftUI against Apple's SwiftUI.

Extracts public types and members (names and argument labels) from the SwiftUI
`.swiftinterface` files of an Xcode SDK and from `Sources/OpenSwiftUI`, and
optionally diffs them (`--diff`), grouping what is missing into areas.

Reading the SDK is optional: without Xcode the script prints "pulado" and exits 0.
See Scripts/README.md.
"""
import argparse
import json
import os
import re
import subprocess
import sys

MODULES = ("SwiftUI", "SwiftUICore")

TYPE_RE = re.compile(r'\b(struct|class|enum|protocol|actor|typealias)\s+([A-Za-z_][A-Za-z0-9_]*)')
EXT_RE = re.compile(r'\bextension\s+([A-Za-z_][A-Za-z0-9_.]*)')


def strip_comments_and_strings(src: str) -> str:
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        nxt = src[i + 1] if i + 1 < n else ''
        if c == '/' and nxt == '/':
            while i < n and src[i] != '\n':
                i += 1
            continue
        if c == '/' and nxt == '*':
            depth = 1
            i += 2
            while i < n and depth:
                if src[i] == '/' and i + 1 < n and src[i + 1] == '*':
                    depth += 1
                    i += 2
                elif src[i] == '*' and i + 1 < n and src[i + 1] == '/':
                    depth -= 1
                    i += 2
                else:
                    if src[i] == '\n':
                        out.append('\n')
                    i += 1
            continue
        if c == '"':
            # multi-line string
            if src[i:i + 3] == '"""':
                j = src.find('"""', i + 3)
                j = n if j < 0 else j + 3
                out.append('""')
                out.append('\n' * src[i:j].count('\n'))
                i = j
                continue
            j = i + 1
            while j < n and src[j] != '"':
                if src[j] == '\\':
                    j += 1
                j += 1
            out.append('""')
            i = j + 1
            continue
        out.append(c)
        i += 1
    return ''.join(out)


MODULE_PREFIXES = ('SwiftUI.', 'SwiftUICore.', 'Swift.', 'Foundation.', '_Concurrency.', 'OpenSwiftUI.')


def norm(name: str) -> str:
    changed = True
    while changed:
        changed = False
        for pre in MODULE_PREFIXES:
            if name.startswith(pre):
                name = name[len(pre):]
                changed = True
    return name


def labels_from_params(params: str):
    """Given the text inside the parens of a func/init/subscript, return the external labels."""
    parts, depth, cur = [], 0, ''
    for ch in params:
        if ch in '([{<':
            depth += 1
        elif ch in ')]}>':
            depth -= 1
        if ch == ',' and depth == 0:
            parts.append(cur)
            cur = ''
        else:
            cur += ch
    if cur.strip():
        parts.append(cur)
    labels = []
    for p in parts:
        head = p.split(':', 1)[0].strip()
        # strip attributes
        head = re.sub(r'@\w+(\([^)]*\))?', '', head).strip()
        toks = head.split()
        if not toks:
            continue
        labels.append(toks[0])
    return labels


def match_paren(text: str, start: int):
    """text[start] == '('; return index of matching ')'."""
    depth = 0
    for i in range(start, len(text)):
        if text[i] == '(':
            depth += 1
        elif text[i] == ')':
            depth -= 1
            if depth == 0:
                return i
    return -1


def parse(text: str, is_interface: bool):
    """Return (types, members).

    types: {name: kind}
    members: set of (owner, kind, sig)  - sig is name(label:label:) for funcs/inits, name for vars.
    Only public/open declarations are kept.
    """
    text = strip_comments_and_strings(text).replace('::', '.')
    types = {}
    members = set()
    conforms = {}  # type -> set of protocol names from decl line

    # Walk with brace depth and a context stack.
    stack = []  # entries: (name, depth_at_open, is_public_ctx)
    depth = 0
    i, n = 0, len(text)
    line_start = 0
    # tokenise by statements: find declaration heads at the start of each logical line
    # Simpler: iterate over lines and track depth with braces in the line.
    lines = text.split('\n')
    pending = ''
    for raw in lines:
        line = raw
        stripped = line.strip()
        if not stripped:
            continue
        # accumulate multi-line signatures (unbalanced parens)
        pending = (pending + ' ' + stripped) if pending else stripped
        if pending.count('(') > pending.count(')'):
            continue
        stmt = pending
        pending = ''

        # Context name for this statement: top of stack
        ctx = stack[-1] if stack else None
        owner = ctx[0] if ctx else None
        ctx_public = ctx[2] if ctx else True

        decl = stmt
        # remove attributes
        decl_noattr = re.sub(r'@[A-Za-z_][A-Za-z0-9_.]*(\([^)]*\))?\s*', '', decl)
        mods = decl_noattr.split()
        is_public = bool(re.match(r'^((@\w+\S*|nonisolated(\(unsafe\))?|final|static|class|mutating|nonmutating|override|required|convenience|indirect|dynamic|open|public|package|internal|private|fileprivate|lazy|weak|unowned|borrowing|consuming|_const|distributed|isolated)\s+)*', decl_noattr) and re.search(r'\b(public|open)\b', decl_noattr.split('{')[0].split('(')[0] if False else ' '.join(mods[:8])))
        explicit_private = bool(re.search(r'\b(private|fileprivate|internal|package)\b', ' '.join(mods[:6])))

        m_ext = re.match(r'^(?:\w+\s+)*extension\s+([A-Za-z_][A-Za-z0-9_.]*)', decl_noattr)
        m_type = re.match(r'^(?:(?:public|open|internal|private|fileprivate|package|final|indirect|nonisolated|@\w+(?:\([^)]*\))?)\s+)*(struct|class|enum|protocol|actor)\s+([A-Za-z_][A-Za-z0-9_]*)', decl_noattr)
        m_alias = re.match(r'^(?:(?:public|open|internal|private|fileprivate|package|@\w+(?:\([^)]*\))?)\s+)*typealias\s+([A-Za-z_][A-Za-z0-9_]*)', decl_noattr)

        opens = stmt.count('{')
        closes = stmt.count('}')

        pushed = False
        if m_ext:
            name = norm(m_ext.group(1))
            if opens > closes:
                stack.append((name, depth, True, 'ext'))
                pushed = True
            # extension conformances
            cm = re.search(r'extension\s+[\w.]+\s*:\s*([^{]+?)(?:\s+where|\s*\{|$)', decl_noattr)
            if cm:
                for p in cm.group(1).split(','):
                    p = re.sub(r'@\w+\s*', '', p).strip()
                    if p:
                        conforms.setdefault(name, set()).add(p)
        elif m_type and is_public and not explicit_private:
            kind, name = m_type.group(1), m_type.group(2)
            full = (owner + '.' + name) if owner and ctx[3] in ('type', 'ext') else name
            types[full] = kind
            cm = re.search(r'(?:struct|class|enum|protocol|actor)\s+' + re.escape(name) + r'(?:<[^{]*?>)?\s*:\s*([^{]+?)(?:\s+where\s|\s*\{|$)', decl_noattr)
            if cm:
                for p in cm.group(1).split(','):
                    p = re.sub(r'@\w+\s*', '', p).strip()
                    if p:
                        conforms.setdefault(full, set()).add(p)
            if opens > closes:
                stack.append((full, depth, True, 'type'))
                pushed = True
        elif m_type and not (is_public and not explicit_private):
            # non-public type: push to skip its body
            if opens > closes:
                stack.append(('<private>', depth, False, 'type'))
                pushed = True
        elif m_alias and is_public and not explicit_private:
            types[m_alias.group(1) if not owner or ctx[3] not in ('type', 'ext') else owner + '.' + m_alias.group(1)] = 'typealias'
        else:
            # member declaration
            if owner and ctx_public and ctx[1] == depth - 0 and (is_public or (is_interface and ctx[3] == 'type' and ctx[0] and 'protocol' == types.get(ctx[0]))):
                # protocol requirements are public implicitly (no modifier)
                pass
            member_public = is_public and not explicit_private
            owner_kind = types.get(owner) if owner else None
            if owner and owner_kind == 'protocol' and not explicit_private:
                member_public = True
            if (owner is None) and ctx is None:
                pass
            if owner is None and ctx is None and depth == 0 and member_public:
                owner = '<global>'
                ctx_public = True
            if owner is not None and ctx_public and member_public and (depth == (ctx[1] + 1 if ctx else 0)):
                mf = re.search(r'\bfunc\s+((?:`[^`]+`|[A-Za-z_][A-Za-z0-9_]*|[-+*/%<>=!&|^~?.]+))\s*(?:<[^()]*?>)?\s*\(', decl_noattr)
                mi = re.search(r'(?<![.\w])init\s*[?!]?\s*(?:<[^()]*?>)?\s*\(', decl_noattr)
                ms = re.search(r'\bsubscript\s*(?:<[^()]*?>)?\s*\(', decl_noattr)
                mv = re.search(r'\b(var|let)\s+([A-Za-z_][A-Za-z0-9_]*)', decl_noattr)
                mc = re.search(r'\bcase\s+([A-Za-z_][A-Za-z0-9_]*)', decl_noattr) if owner_kind == 'enum' else None
                mt = re.search(r'\bassociatedtype\s+([A-Za-z_][A-Za-z0-9_]*)', decl_noattr)
                if mf:
                    p0 = decl_noattr.find('(', mf.end() - 1)
                    p1 = match_paren(decl_noattr, p0)
                    labs = labels_from_params(decl_noattr[p0 + 1:p1]) if p1 > 0 else []
                    is_static = bool(re.search(r'\b(static|class)\b', ' '.join(mods[:8])))
                    members.add((owner, 'func', ('static ' if is_static else '') + mf.group(1) + '(' + ''.join(l + ':' for l in labs) + ')'))
                elif mi:
                    p0 = decl_noattr.find('(', mi.end() - 1)
                    p1 = match_paren(decl_noattr, p0)
                    labs = labels_from_params(decl_noattr[p0 + 1:p1]) if p1 > 0 else []
                    members.add((owner, 'init', 'init(' + ''.join(l + ':' for l in labs) + ')'))
                elif ms:
                    p0 = decl_noattr.find('(', ms.end() - 1)
                    p1 = match_paren(decl_noattr, p0)
                    labs = labels_from_params(decl_noattr[p0 + 1:p1]) if p1 > 0 else []
                    members.add((owner, 'subscript', 'subscript(' + ''.join(l + ':' for l in labs) + ')'))
                elif mv:
                    is_static = bool(re.search(r'\b(static|class)\b', ' '.join(mods[:8])))
                    members.add((owner, 'var', ('static ' if is_static else '') + mv.group(2)))
                elif mc:
                    members.add((owner, 'case', mc.group(1)))
                elif mt:
                    members.add((owner, 'associatedtype', mt.group(1)))
            if opens > closes:
                # a body block of a member: push a sentinel so nested braces are skipped
                stack.append(('<body>', depth, False, 'body'))
                pushed = True

        # depth update
        depth += opens - closes
        # pop contexts that closed
        while stack and depth <= stack[-1][1] and not pushed:
            stack.pop()
        if pushed:
            pass
        # handle contexts closed on the same statement (e.g. `{ }` one-liners) - already balanced
        while stack and depth <= stack[-1][1]:
            stack.pop()

    return types, members, conforms


def parse_files(paths, is_interface):
    types, members, conforms = {}, set(), {}
    for p in paths:
        with open(p, encoding='utf-8', errors='replace') as fh:
            t, m, c = parse(fh.read(), is_interface)
        types.update(t)
        members |= m
        for k, v in c.items():
            conforms.setdefault(k, set()).update(v)
    return types, members, conforms



# MARK: - SDK discovery

def sdk_path(explicit):
    """Returns the SDK path, or None when no Xcode SDK is available."""
    if explicit:
        return explicit if os.path.isdir(explicit) else None
    try:
        out = subprocess.run(["xcrun", "--show-sdk-path"], capture_output=True, text=True, check=True)
        path = out.stdout.strip()
        return path if path and os.path.isdir(path) else None
    except (OSError, subprocess.CalledProcessError):
        return None


def sdk_version(sdk):
    plist = os.path.join(sdk, "SDKSettings.json")
    try:
        with open(plist, encoding="utf-8") as fh:
            data = json.load(fh)
        return f"{data.get('DisplayName', os.path.basename(sdk))} (version {data.get('Version', '?')})"
    except (OSError, ValueError):
        return os.path.basename(sdk)


def interface_paths(sdk):
    paths = []
    for module in MODULES:
        base = os.path.join(sdk, "System/Library/Frameworks", f"{module}.framework/Modules/{module}.swiftmodule")
        if not os.path.isdir(base):
            continue
        for name in sorted(os.listdir(base)):
            if name.endswith(".swiftinterface") and not name.endswith(".private.swiftinterface"):
                paths.append(os.path.join(base, name))
                break
    return paths


# MARK: - Diff and grouping

BUCKETS = [
    ("Accessibility", re.compile(r"Accessib|AX[A-Z]|Rotor|VoiceOver", re.I)),
    ("Animation", re.compile(r"Animat|Transition|Keyframe|Spring|Timing|Phase", re.I)),
    ("Gestures and Events", re.compile(r"Gesture|Drag|Tap|Hover|Swipe|Touch|Event|Key(Press|board)|Focus|Pointer|Scroll", re.I)),
    ("Navigation and Windows", re.compile(r"Navigation|Window|Scene|Sheet|Popover|Dialog|Tab|Toolbar|Menu|Split", re.I)),
    ("Text and Image", re.compile(r"Text|Font|Image|Label|Symbol|Paragraph", re.I)),
    ("Layout", re.compile(r"Layout|Stack|Grid|Spacer|Alignment|Padding|Frame|Safe|Size|Geometry", re.I)),
    ("Control and Styles", re.compile(r"Button|Toggle|Picker|Slider|Stepper|Field|Style|Control|List|Form|Table|Gauge|Progress", re.I)),
    ("Data and States", re.compile(r"State|Binding|Environment|Observ|Preference|Storage|Query|Bindable", re.I)),
    ("Platform Bridges", re.compile(r"Representable|Hosting|UI[A-Z]|NS[A-Z]|Platform|Controller", re.I)),
]


def bucket_for(name):
    for bucket, pattern in BUCKETS:
        if pattern.search(name):
            return bucket
    return "outros"


def diff_types(swiftui_types, osu_types):
    missing = sorted(set(swiftui_types) - set(osu_types))
    extra = sorted(set(osu_types) - set(swiftui_types))
    common = sorted(set(osu_types) & set(swiftui_types))
    buckets = {}
    for name in missing:
        buckets.setdefault(bucket_for(name), []).append(name)
    return {"missing": missing, "extra": extra, "common": common}, buckets


# MARK: - Markdown report

YES, NO = "✅", "❌"


def _cell(flag):
    return YES if flag else NO


def _members_by_owner(members):
    by_owner = {}
    for owner, kind, sig in members:
        by_owner.setdefault(owner, {})[(kind, sig)] = True
    return by_owner


def write_markdown(path, sdk_label, st, ot, sm, om, member_limit):
    """Writes one section per bucket with a table of types and, for the types present
    in both frameworks, a collapsible table of members (OSU x SwiftUI)."""
    s_mem, o_mem = _members_by_owner(sm), _members_by_owner(om)
    names = sorted(set(st) | set(ot))
    sections = {}
    for name in names:
        sections.setdefault(bucket_for(name), []).append(name)

    total_common = len(set(st) & set(ot))
    lines = [
        "# API Diff: OpenSwiftUI x SwiftUI",
        "",
        f"SDK: {sdk_label}",
        "",
        f"- Types in SwiftUI: **{len(st)}**",
        f"- Types in OpenSwiftUI: **{len(ot)}**",
        f"- Types in both: **{total_common}** ({100 * total_common // max(len(st), 1)}% of SwiftUI)",
        "",
        "Generated by `Scripts/apidiff.py --markdown`. Do not edit by hand.",
        "",
        "## Summary",
        "",
        "| Section | SwiftUI | OSU | Both | Missing in OSU |",
        "| :--- | ---: | ---: | ---: | ---: |",
    ]
    order = [b for b, _ in BUCKETS] + ["outros"]
    for bucket in order:
        items = sections.get(bucket, [])
        if not items:
            continue
        in_s = sum(1 for n in items if n in st)
        in_o = sum(1 for n in items if n in ot)
        both = sum(1 for n in items if n in st and n in ot)
        lines.append(f"| [{bucket}](#{_anchor(bucket)}) | {in_s} | {in_o} | {both} | {in_s - both} |")
    lines.append("")

    for bucket in order:
        items = sections.get(bucket, [])
        if not items:
            continue
        lines += [f"## {bucket}", "", "### Types", "", "| Type | OSU | SwiftUI | Members OSU/SwiftUI |", "| :--- | :---: | :---: | :---: |"]
        for n in items:
            lines.append(f"| `{n}` | {_cell(n in ot)} | {_cell(n in st)} | {len(o_mem.get(n, {}))}/{len(s_mem.get(n, {}))} |")
        lines.append("")
        detailed = [n for n in items if n in st and n in ot and (s_mem.get(n) or o_mem.get(n))]
        if detailed:
            lines += ["### Members (types present in both)", ""]
        for n in detailed:
            sk, ok = s_mem.get(n, {}), o_mem.get(n, {})
            union = sorted(set(sk) | set(ok), key=lambda k: (k[0], k[1]))
            missing = sum(1 for k in union if k in sk and k not in ok)
            lines += [f"<details><summary><code>{n}</code> — {missing} missing of {len(sk)}</summary>", "",
                      "| Member | Kind | OSU | SwiftUI |", "| :--- | :--- | :---: | :---: |"]
            # missing in OSU first, so the gaps come up top
            union.sort(key=lambda k: (not (k in sk and k not in ok), k[0], k[1]))
            shown = union if member_limit <= 0 else union[:member_limit]
            for kind, sig in shown:
                lines.append(f"| `{_esc(sig)}` | {kind} | {_cell((kind, sig) in ok)} | {_cell((kind, sig) in sk)} |")
            if len(shown) < len(union):
                lines.append(f"| … {len(union) - len(shown)} more (use `--member-limit 0`) | | | |")
            lines += ["", "</details>", ""]

    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")


def _anchor(title):
    return re.sub(r"[^a-z0-9 -]", "", title.lower()).replace(" ", "-")


def _esc(text):
    return text.replace("|", "\\|")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sdk", help="SDK path (default: `xcrun --show-sdk-path`)")
    parser.add_argument("--sources", default="Sources/OpenSwiftUI", help="OpenSwiftUI sources directory")
    parser.add_argument("--out", default=".build/apidiff", help="output directory for the JSON files")
    parser.add_argument("--diff", action="store_true", help="also write type_diff.json and missing_buckets.json")
    parser.add_argument("--markdown", nargs="?", const=".build/apidiff/API_DIFF.md", metavar="FILE",
                        help="write a Markdown report with the types/members tables per section")
    parser.add_argument("--member-limit", type=int, default=0,
                        help="max member rows per type in the Markdown report (0 = all)")
    args = parser.parse_args(argv)

    sdk = sdk_path(args.sdk)
    if sdk is None:
        print("Skipped: no Xcode SDK found (use --sdk or install Xcode)")
        return 0
    print("SDK:", sdk_version(sdk), "-", sdk)
    ifaces = interface_paths(sdk)
    if not ifaces:
        print("Skipped: the SDK has no SwiftUI .swiftinterface files")
        return 0
    if not os.path.isdir(args.sources):
        print(f"error: sources directory not found: {args.sources}", file=sys.stderr)
        return 2

    os.makedirs(args.out, exist_ok=True)
    st, sm, sc = parse_files(ifaces, True)
    osu_files = []
    for root, _, files in os.walk(args.sources):
        osu_files += [os.path.join(root, f) for f in files if f.endswith(".swift")]
    ot, om, oc = parse_files(sorted(osu_files), False)

    def dump(name, obj):
        with open(os.path.join(args.out, name), "w") as fh:
            json.dump(obj, fh, indent=1, sort_keys=True, default=lambda o: sorted(o) if isinstance(o, set) else str(o))

    dump("swiftui_types.json", st)
    dump("osu_types.json", ot)
    dump("swiftui_members.json", sorted(sm))
    dump("osu_members.json", sorted(om))
    dump("swiftui_conforms.json", {k: sorted(v) for k, v in sc.items()})
    dump("osu_conforms.json", {k: sorted(v) for k, v in oc.items()})
    print("swiftui types", len(st), "members", len(sm))
    print("osu types", len(ot), "members", len(om))

    if args.diff:
        diff, buckets = diff_types(st, ot)
        dump("type_diff.json", diff)
        dump("missing_buckets.json", buckets)
        print("types in common", len(diff["common"]), "missing", len(diff["missing"]), "extra", len(diff["extra"]))
        for bucket, names in sorted(buckets.items(), key=lambda kv: -len(kv[1])):
            print(f"  {bucket}: {len(names)}")
    if args.markdown:
        os.makedirs(os.path.dirname(os.path.abspath(args.markdown)), exist_ok=True)
        write_markdown(args.markdown, sdk_version(sdk), st, ot, sm, om, args.member_limit)
        print("markdown:", args.markdown)
    return 0


if __name__ == "__main__":
    sys.exit(main())
