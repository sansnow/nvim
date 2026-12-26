"""Read takeUforward's public sheet metadata or one public blog article.

Pass HTML on stdin. No page JavaScript is evaluated. Only the sheet index
belongs in git. The Neovim reader caches individual articles locally.
"""
import argparse
import json
import re
import sys
from html.parser import HTMLParser


def flight(html):
    chunks = re.findall(r'self\.__next_f\.push\((\[1,.*?\])\)</script>', html)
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
                    "key": f'{topic["slug"]}-{row["id"]}',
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
                    item["leet"] = re.match(r"https://leetcode.com/problems/([\w-]+)", link)[1]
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


def article(stream):
    # Next.js puts long fields in separate, byte-counted UTF-8 text records.
    data = stream.encode()
    records = {}
    for match in re.finditer(rb"([0-9a-f]+):T([0-9a-f]+),", data):
        end = match.end() + int(match[2], 16)
        records["$" + match[1].decode()] = data[match.end():end].decode()

    def plain(raw):
        parser = Text()
        parser.feed(records.get(raw, raw))
        text = "".join(parser.parts).replace("\xa0", " ")
        text = re.sub(r"• \n+", "• ", text)
        return re.sub(r"\n{3,}", "\n\n", text).strip()

    sections = value(stream, '"sections":')
    result = {"prompt": "", "approaches": []}
    for i, section in enumerate(sections):
        text = plain(section["section"])
        if i == 0:
            examples = [plain(ex["content"]) for group in section.get("examples", [])
                        for ex in group["data"] if ex.get("content")]
            result["prompt"] = "\n\n".join([text, *examples])
        for block in section.get("code_editor", []):
            code = {}
            for tab in block["data"]:
                raw = tab["tab_content"]
                body = records.get(raw, raw)
                if body and not body.startswith("$"):
                    code[tab["tab_title"].lower()] = body
            if code:
                result["approaches"].append({"why": text, "code": code})
    if not result["prompt"]:
        raise ValueError("Missing problem description")
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["index", "article"])
    args = parser.parse_args()
    stream = flight(sys.stdin.read())
    if args.mode == "index":
        print("[\n" + ",\n".join(json.dumps(row, ensure_ascii=False)
                                for row in catalog(stream)) + "\n]")
    else:
        print(json.dumps(article(stream), ensure_ascii=False))
