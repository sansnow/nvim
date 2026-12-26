"""Read takeUforward's public sheet, starter templates and editorials.

Pass HTML on stdin. No page JavaScript is evaluated. Only the sheet index
belongs in git. The Neovim reader caches individual articles locally.
"""

import argparse
import json
import re
import sys
from html.parser import HTMLParser


def flight(html):
    chunks = re.findall(r"self\.__next_f\.push\((\[1,.*?\])\)</script>", html)
    return "".join(json.loads(chunk)[1] for chunk in chunks)


def value(stream, key):
    offset = stream.index(key) + len(key)
    return json.JSONDecoder().raw_decode(stream, offset)[0]


def catalog(stream):
    sheet = value(stream, '"sheet_syllabus":')
    rows = [dict(zip(sheet["fields"][r[0]], r[1:])) for r in sheet["rows"]]
    items = []
    for root in sheet["roots"]:
        topic = rows[root]
        for child in topic["children"]:
            section = rows[child]
            for idx in section.get("children", []):
                row = rows[idx]
                if row["type"] != "item":
                    continue
                item = {
                    "key": f"{topic['slug']}-{row['id']}",
                    "topic": topic["label"].strip(),
                    "section": section["label"].strip(),
                    "title": row["label"].strip(),
                    "slug": row["slug"],
                    "level": row.get("difficulty", "lesson"),
                    "lesson": row["layoutType"] == "learning",
                }
                if row.get("free_blog_link"):
                    item["blog"] = row["free_blog_link"]
                if row.get("yt_video"):
                    item["video"] = row["yt_video"]
                link = row.get("leetcode_link", "")
                if link and "/discuss/" not in link:
                    item["leet"] = re.match(
                        r"https://leetcode.com/problems/([\w-]+)", link
                    )[1]
                if item.get("leet") == "implement-strstr":
                    item["leet"] = "find-the-index-of-the-first-occurrence-in-a-string"
                items.append(item)
    if len({i["key"] for i in items}) != len(items) or len(items) < 450:
        raise ValueError("Unexpected sheet layout")
    return items


class Text(HTMLParser):
    """Keep paragraphs, lists and preformatted examples in the text view."""

    def __init__(self):
        super().__init__()
        self.parts = []

    def handle_starttag(self, tag, attrs):
        if tag in ("p", "br", "div", "tr", "pre", "h1", "h2", "h3", "h4"):
            self.parts.append("\n")
        if tag == "sup":
            self.parts.append("^")
        if tag == "li":
            self.parts.append("\n• ")
        if tag in ("td", "th"):
            self.parts.append("  ")
        if tag == "img":
            self.parts.append("\n[See illustration in the original article]\n")

    def handle_endtag(self, tag):
        if tag in ("p", "pre", "h1", "h2", "h3", "h4"):
            self.parts.append("\n")

    def handle_data(self, data):
        self.parts.append(data)


def resolver(stream):
    # Next.js puts long fields in separate, byte-counted UTF-8 text records.
    data = stream.encode()
    records = {}
    for match in re.finditer(rb"([0-9a-f]+):T([0-9a-f]+),", data):
        end = match.end() + int(match[2], 16)
        records["$" + match[1].decode()] = data[match.end() : end].decode()

    return lambda raw: records.get(raw, raw)


def plain(raw):
    parser = Text()
    parser.feed(raw)
    text = "".join(parser.parts).replace("\xa0", " ")
    text = re.sub(r"• \n+", "• ", text)
    return re.sub(r"\n{3,}", "\n\n", text).strip()


def translated_type(raw, js=False):
    """Convert the practice page's Java annotations for untyped Python / JS stubs."""
    raw = raw.strip()
    if raw.endswith("[]"):
        inner = raw[:-2]
    elif re.fullmatch(r"(?:Array)?List<.+>", raw):
        inner = raw[raw.index("<") + 1 : -1]
    else:
        if raw in ("int", "Integer", "long", "Long", "double", "float"):
            return (
                "number" if js else ("float" if raw in ("double", "float") else "int")
            )
        if raw in ("String", "char", "Character"):
            return "string" if js else "str"
        if raw in ("boolean", "Boolean"):
            return "boolean" if js else "bool"
        if raw == "void":
            return "void" if js else "None"
        return raw
    value = translated_type(inner, js)
    return value + "[]" if js else f"list[{value}]"


def annotate(starters):
    java = re.sub(r"/\*.*?\*/|//[^\n]*", "", starters.get("java", ""), flags=re.DOTALL)
    methods = {}
    for result, name, args in re.findall(
        r"public\s+(?:static\s+)?([\w<>\[\]]+)\s+(\w+)\s*\(([^)]*)\)", java
    ):
        types = [p.strip().split()[0] for p in args.split(",") if p.strip()]
        methods[name.lower()] = (result, types)

    def signature(m):
        pad, name, args = m.groups()
        params = [p.strip() for p in args.split(",") if p.strip()]
        result, types = methods.get(name.lower(), (None, []))
        if (
            not result
            or len(types) != len(params) - 1
            or params[0] != "self"
            or ":" in args
        ):
            return m[0]
        pairs = [f"{p}: {translated_type(t)}" for p, t in zip(params[1:], types)]
        return f"{pad}def {name}({', '.join(['self', *pairs])}) -> {translated_type(result)}:"

    def jsdoc(m):
        pad, name, args = m.groups()
        params = [p.strip() for p in args.split(",") if p.strip()]
        result, types = methods.get(name.lower(), (None, []))
        if not result or len(params) != len(types):
            return m[0]
        doc = [
            "/**",
            *(
                f" * @param {{{translated_type(t, True)}}} {p}"
                for p, t in zip(params, types)
            ),
            f" * @returns {{{translated_type(result, True)}}}",
            " */",
        ]
        return "".join(pad + line + "\n" for line in doc) + m[0]

    if "python" in starters:
        text = re.sub(
            r"^([ \t]*)def (\w+)\(([^)]*)\):",
            signature,
            starters["python"],
            flags=re.MULTILINE,
        )
        # An empty Python method needs a real suite, including in design problems.
        lines = text.splitlines()
        for i in reversed(range(len(lines))):
            line = lines[i]
            if line.lstrip().startswith("def ") and line.rstrip().endswith(":"):
                following = next(
                    (
                        s.strip()
                        for s in lines[i + 1 :]
                        if s.strip() and not s.lstrip().startswith("#")
                    ),
                    "",
                )
                if not following or following.startswith("def "):
                    lines.insert(
                        i + 1, " " * (len(line) - len(line.lstrip()) + 4) + "pass"
                    )
        starters["python"] = (
            "from __future__ import annotations\n\n\n" + "\n".join(lines).rstrip()
        )
    if "javascript" in starters and "@param" not in starters["javascript"]:
        starters["javascript"] = re.sub(
            r"^([ \t]+)(\w+)\(([^)]*)\)\s*\{",
            jsdoc,
            starters["javascript"],
            flags=re.MULTILINE,
        )


def practice(stream, expected):
    resolve = resolver(stream)
    problem = value(stream, '"initialProblemData":')["problem"]
    editor = value(stream, '"initialCodeData":')
    if str(problem["id"]) != expected or str(editor["problemId"]) != expected:
        raise ValueError("The practice page belongs to another problem")
    starters = {}
    for lang, raw in editor["starterCodeByLanguage"].items():
        if not isinstance(raw, str):
            continue
        text = resolve(raw).replace("\r", "").expandtabs(4).strip()
        if (
            text
            and not text.startswith("$")
            and not re.search(r"\b(?:vi|vim|ex):", text)
        ):
            starters[lang] = text
    annotate(starters)
    examples = [
        plain(resolve(ex["content"]))
        for ex in problem.get("examples", [])
        if ex.get("content") and not ex.get("isGamification")
    ]
    prompt = plain(resolve(problem["statement"]))
    if editor["problemSlug"].startswith("pattern-"):
        prompt = re.sub(r"\n+", "\n", prompt)
    return {
        "prompt": prompt,
        "examples": examples,
        "constraints": plain(resolve(problem.get("constraints") or "")),
        "starters": starters,
    }


def article(stream):
    resolve = resolver(stream)
    sections = value(stream, '"sections":')
    result = {"prompt": "", "approaches": []}
    for i, section in enumerate(sections):
        text = plain(resolve(section["section"]))
        if i == 0:
            examples = [
                plain(resolve(ex["content"]))
                for group in section.get("examples", [])
                for ex in group["data"]
                if ex.get("content")
            ]
            result["prompt"] = "\n\n".join([text, *examples])
        for block in section.get("code_editor", []):
            code = {}
            for tab in block["data"]:
                raw = tab["tab_content"]
                body = resolve(raw)
                if body and not body.startswith("$"):
                    code[tab["tab_title"].lower()] = body
            if code:
                result["approaches"].append({"why": text, "code": code})
    if not result["prompt"]:
        raise ValueError("Missing problem description")
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["index", "article", "practice"])
    parser.add_argument("problem_id", nargs="?")
    args = parser.parse_args()
    stream = flight(sys.stdin.read())
    if args.mode == "index":
        print(
            "[\n"
            + ",\n".join(json.dumps(row, ensure_ascii=False) for row in catalog(stream))
            + "\n]"
        )
    elif args.mode == "practice":
        print(json.dumps(practice(stream, args.problem_id), ensure_ascii=False))
    else:
        print(json.dumps(article(stream), ensure_ascii=False))
