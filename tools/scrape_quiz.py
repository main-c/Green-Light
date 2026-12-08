import re, json, base64, html, urllib.request, sys, time, concurrent.futures as cf
def get(u):
    for i in range(3):
        try:
            r=urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0"})
            return urllib.request.urlopen(r,timeout=60).read().decode("utf-8","replace")
        except Exception as e: time.sleep(2)
    return ""
def clean(s):
    s=re.sub(r"<[^>]+>"," ",s); s=html.unescape(s); return re.sub(r"\s+"," ",s).strip()
def parse(h):
    m=re.search(r"<title>(.*?)</title>",h,re.S); title=clean(m.group(1)) if m else ""
    qs=[]
    for st in re.split(r"<div class='step\s*'",h)[1:]:
        qid=re.search(r"data-question-id='(\d+)'",st)
        if not qid: continue
        qid=qid.group(1)
        q=re.search(r"<div class='ays_quiz_question'>(.*?)</div>",st,re.S)
        qhtml=q.group(1) if q else ""
        qtext=re.sub(r"^\d{1,4}\s*[-.)]\s*","",clean(qhtml))
        img=re.search(r'class="ays-image-question-img"><img[^>]*src="([^"]+)"',st) or re.search(r'<img[^>]*src="([^"]+)"',qhtml)
        answers=re.findall(r"<label for='ays-answer-(\d+)-\d+' class='[^']*ays-quiz-keyboard-label'>(.*?)</label>",st,re.S)
        enc=re.search(r"quizOptions_\d+\['%s'\] = '([^']+)'"%qid,st)
        corr=json.loads(base64.b64decode(enc.group(1)))["question_answer"] if enc else {}
        expl=re.search(r"<div class='ays_questtion_explanation'[^>]*>(.*?)</div>\s*<div class='ays-quiz-additonal-box'",st,re.S)
        ans=[{"id":a,"text":clean(t),"correct":corr.get(a)=="1"} for a,t in answers]
        qs.append({"id":qid,"question":qtext,"image":img.group(1) if img else None,"answers":ans,
                   "explanation":(clean(expl.group(1)) or None) if expl else None})
    return title,qs
def job(u):
    t,qs=parse(get(u)); return {"url":u,"title":t,"questions":qs}
urls=[l.strip() for l in open(sys.argv[1]) if l.strip()]
with cf.ThreadPoolExecutor(4) as ex: res=list(ex.map(job,urls))
json.dump(res,open(sys.argv[2],"w"),ensure_ascii=False,indent=1)
print(len(res),"pages",sum(len(r["questions"]) for r in res),"questions",file=sys.stderr)
