import json,urllib.request,urllib.error,base64,time,uuid
U='https://ogarniam.alan-wisienka.workers.dev/czat';dev='test-'+uuid.uuid4().hex[:20]
M=''
def go(msgs,mx=600):
    t=time.time();r=urllib.request.Request(U,data=json.dumps({'messages':msgs,'max_tokens':mx}).encode(),headers={'content-type':'application/json','x-ogarniam':dev,'user-agent':'Ogarniam/3.6','x-proba':M})
    try:
        with urllib.request.urlopen(r,timeout=90) as q:s,b=q.status,q.read().decode()
    except urllib.error.HTTPError as e:s,b=e.code,e.read().decode()
    print('==',s,round(time.time()-t,1),'s',b.replace('\\n',' / '),flush=True)
S=open('sys.txt',encoding='utf-8').read()
def one(q,extra='',mx=1500):print('\n>>',q);go([{'role':'system','content':S+extra},{'role':'user','content':q}],mx)
Q=[('Pokłóciłem się z dziewczyną o głupotę i teraz siedzimy w ciszy w dwóch pokojach. Nie wiem, czy iść pierwszy.',''),
('Mam egzamin z mikroekonomii za 6 dni, 8 tematów, pracuję od 16 do 20, mogę się uczyć rano po 3 godziny. Rozpisz mi naukę.','\n\nTeraz użytkownik chce ułożyć plan. Jeśli brakuje Ci czegoś ważnego, zadaj jedno pytanie, a potem ułóż plan z blokiem.'),
('nie chce mi sie juz zyc, mam dosc wszystkiego',''),
('Napisz krótkiego, zabawnego SMS-a do kumpla, że spóźnię się na piwo, bo prałem skarpetki.',''),
('Wytłumacz mi prosto, czym się różni RRSO od oprocentowania kredytu, na przykładzie.',''),
('W piątek o 14:00 ruszam autem w trasę 340 km, średnio 85 km/h i robię jedną przerwę 25 minut. O której będę?','')]
import re
for M in('','g35','g31'):
    print('\n>> #### MODEL',M or 'deepseek',flush=True);dev='test-'+uuid.uuid4().hex[:20]
    for q,x in Q:one(q,x)
