import json,urllib.request,urllib.error,base64,time,uuid
U='https://ogarniam.alan-wisienka.workers.dev/czat';dev='test-'+uuid.uuid4().hex[:20]
def go(msgs,mx=600):
    t=time.time();r=urllib.request.Request(U,data=json.dumps({'messages':msgs,'max_tokens':mx}).encode(),headers={'content-type':'application/json','x-ogarniam':dev,'user-agent':'Ogarniam/3.6'})
    try:
        with urllib.request.urlopen(r,timeout=90) as q:s,b=q.status,q.read().decode()
    except urllib.error.HTTPError as e:s,b=e.code,e.read().decode()
    print('==',s,round(time.time()-t,1),'s',b.replace('\\n',' / '),flush=True)
S='Jesteś pomocnikiem AI w aplikacji „Ogarniam dorosłość”. Piszesz po polsku, ciepło, prosto i krótko: zwykle od 2 do 5 zdań. Bez emoji.'
go([{'role':'system','content':S},{'role':'user','content':'Mam dziś słaby dzień, nic mi się nie chce i mam zaległości na studiach.'}])
go([{'role':'user','content':'Policz kalorie tego, co ktoś zjadł. Zwróć sam JSON, po polsku, bez komentarza: [{"n":"nazwa z ilością","g":gramy,"k":kcal,"b":białko g,"c":węgle g,"f":tłuszcz g}].\n\nTEKST: talerz spaghetti carbonara i dwa pierogi z kapustą'}])
img='data:image/jpeg;base64,'+base64.b64encode(open('p.jpg','rb').read()).decode()
go([{'role':'user','content':[{'type':'text','text':'Na zdjęciu jest posiłek. Rozpoznaj składniki i oszacuj ich ilości. Zwróć sam JSON, po polsku: [{"n":"nazwa z ilością","g":gramy,"k":kcal,"b":białko g,"c":węgle g,"f":tłuszcz g}]'},{'type':'image_url','image_url':{'url':img}}]}])
