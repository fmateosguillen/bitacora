import json,re,urllib.request
def get(u,acc="application/json"):
    return urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"Bitacora/1.0","Accept":acc}),timeout=60).read()
d=json.loads(get("https://www.boe.es/datosabiertos/api/boe/sumario/20261006"))
def walk(o):
    if isinstance(o,dict):
        if "identificador" in o and "titulo" in o: yield o
        for v in o.values(): yield from walk(v)
    elif isinstance(o,list):
        for v in o: yield from walk(v)
for it in walk(d):
    if "806/2026" in it["titulo"]:
        print("ITEM",it["identificador"],it["titulo"][:200])
        x=it.get("url_xml"); x=x.get("texto") if isinstance(x,dict) else x
        t=get(x,"application/xml").decode("utf-8","replace")
        t=re.sub(r"<[^>]+>","\n",t); t=re.sub(r"\n\s*\n+","\n",t)
        i=t.find("Anexo"); i = i if i>=0 else t.find("ANEXO")
        print(t[i:i+3000])
