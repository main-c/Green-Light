"""Build app/assets/data/questions.json from the scraped FR + EN quizzes.

Usage: python3 -I tools/build_bank.py
Inputs : quiz_g1.json (FR, 5 quizzes) and tools/source_en.json (EN, first 5 entries = same quizzes)
Output : app/assets/data/questions.json  +  app/assets/images/*.png
Questions are matched FR<->EN by their image file name.
To add more questions later, append entries with the same schema (image may be null,
a language may be missing -> the app falls back to the other one).
"""
import json, os, re, urllib.request
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fr = json.load(open(os.path.join(ROOT, "quiz_g1.json")))
en = json.load(open(os.path.join(ROOT, "tools/source_en.json")))[:5]
IMG_DIR = os.path.join(ROOT, "app/assets/images")

def lang_block(q, text_key):
    answers = [a["text"] for a in q["answers"]]
    correct = next(i for i, a in enumerate(q["answers"]) if a["correct"])
    text = q[text_key].strip()
    if text in (".", "", "Que signifie ce panneau ?"):
        text = ""  # sign questions: the app shows a localized "What does this sign mean?"
    return {"q": text, "answers": answers, "correct": correct}

en_by_img = {q["image"]: q for z in en for q in z["questions"]}
out = []
for quiz in fr:
    cat = "signs" if "panneaux" in quiz["url"] else "rules"
    for q in quiz["questions"]:
        name = q["image"].rsplit("/", 1)[1]
        key = os.path.splitext(name)[0]
        path = os.path.join(IMG_DIR, name)
        if not os.path.exists(path):
            req = urllib.request.Request(q["image"], headers={"User-Agent": "Mozilla/5.0"})
            open(path, "wb").write(urllib.request.urlopen(req, timeout=60).read())
        e = en_by_img[q["image"]]
        out.append({
            "id": key,
            "category": cat,
            "chapter": None,
            "image": f"assets/images/{name}",
            "fr": lang_block(q, "question"),
            "en": lang_block(e, "question"),
        })
json.dump({"version": 1, "questions": out}, open(os.path.join(ROOT, "app/assets/data/questions.json"), "w"),
          ensure_ascii=False, indent=1)
print(len(out), "questions;", sum(q["category"] == "signs" for q in out), "signs")
