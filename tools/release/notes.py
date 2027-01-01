#!/usr/bin/env python3
"""Reads the feedback doc as the Google Docs connector returns it (JSON, a file or stdin) and lists every note,
marking the ones in bold. Bold is how Jonathan and Stephen say they both agree. Only those get built."""
import json, sys

def paragraphs(doc):
    def walk(content):
        for c in content:
            if "paragraph" in c: yield c["paragraph"]
            for row in c.get("table", {}).get("tableRows", []):
                for cell in row["tableCells"]: yield from walk(cell["content"])
    def tabs(ts):
        for t in ts:
            yield from walk(t.get("documentTab", {}).get("body", {}).get("content", []))
            yield from tabs(t.get("childTabs", []))
    yield from tabs(doc["tabs"]) if "tabs" in doc else walk(doc["body"]["content"])

doc = json.load(open(sys.argv[1]) if len(sys.argv) > 1 else sys.stdin)
for p in paragraphs(doc.get("content", doc)):
    runs = [e["textRun"] for e in p["elements"] if "textRun" in e and e["textRun"]["content"].strip()]
    if not runs: continue
    text = "".join(r["content"] for r in runs).strip()
    struck = all(r["textStyle"].get("strikethrough") for r in runs)
    bold = [r["content"].strip() for r in runs if r["textStyle"].get("bold")]
    # Headings and names ("Feedback on v1.0", "Stephen's notes:") aren't notes, bold or not.
    if "bullet" not in p and (text.endswith(":") or text.lower().startswith("feedback on")): print("\n## " + text)
    elif struck: print("  struck out   " + text)
    elif not bold: print("  not agreed   " + text)
    elif len("".join(bold)) >= 0.9 * len(text.replace(" ", "")): print("  AGREED       " + text)
    else: print("  PARTLY BOLD  " + text + "\n               only this part: " + " ... ".join(bold))
