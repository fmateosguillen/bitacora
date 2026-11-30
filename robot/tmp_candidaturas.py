import json,re,urllib.request,sys
UA={"User-Agent":"Bitacora/1.0","Accept":"application/json"}
def get(u,acc="application/json"):
    return urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"Bitacora/1.0","Accept":acc}),timeout=60).read()
siglas=["D.R.G.","NEX","VLC","LIB","3e","29","FIA","PCPC","RRB","CNV","PFAC","P.D.S.J.E.","EGUZKILORE","PUEDE","ALANTRE","AGENDA VALENCIANA","IUSTITIA","ESCAÑOS EN BLANCO","AUTÓNOMOS","PREPAL","PANCAL"]
for dia in ["20261103","20261028"]:
    try: d=json.loads(get(f"https://www.boe.es/datosabiertos/api/boe/sumario/{dia}"))
    except Exception as e: print("sin",dia,e); continue
    def walk(o):
        if isinstance(o,dict):
            if "identificador" in o and "titulo" in o: yield o
            for v in o.values(): yield from walk(v)
        elif isinstance(o,list):
            for v in o: yield from walk(v)
    items=[i for i in walk(d) if re.search(r"candidatura",i["titulo"],re.I)]
    print(dia,len(items))
    for it in items[:60]:
        print("ITEM",it["identificador"],it["titulo"][:120])
        x=it.get("url_xml"); x=x.get("texto") if isinstance(x,dict) else x
        if not x: continue
        try: t=get(x,"application/xml").decode("utf-8","replace")
        except Exception as e: print("err",e); continue
        t=re.sub(r"<[^>]+>"," ",t); t=re.sub(r"\s+"," ",t)
        for s in siglas:
            for m in re.finditer(r"([^.\n]{0,160}\("+re.escape(s)+r"\))",t):
                print("MATCH",s,"|",m.group(1)[-160:])
    break
