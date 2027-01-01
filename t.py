import json,urllib.request,urllib.error,base64,time,uuid
U='https://ogarniam.alan-wisienka.workers.dev/czat';dev='test-'+uuid.uuid4().hex[:20]
def go(msgs,mx=600):
    t=time.time();r=urllib.request.Request(U,data=json.dumps({'messages':msgs,'max_tokens':mx}).encode(),headers={'content-type':'application/json','x-ogarniam':dev,'user-agent':'Ogarniam/3.6'})
    try:
        with urllib.request.urlopen(r,timeout=90) as q:s,b=q.status,q.read().decode()
    except urllib.error.HTTPError as e:s,b=e.code,e.read().decode()
    print('==',s,round(time.time()-t,1),'s',b.replace('\\n',' / '),flush=True)
S=open('sys.txt',encoding='utf-8').read()
def one(q,extra='',mx=1500):print('\n>>',q);go([{'role':'system','content':S+extra},{'role':'user','content':q}],mx)
one('Pokłóciłem się z dziewczyną o głupotę i teraz siedzimy w ciszy w dwóch pokojach. Nie wiem, czy iść pierwszy.')
one('Mam egzamin z mikroekonomii za 6 dni, 8 tematów i pracuję po 4 godziny dziennie od 16 do 20. Rozpisz mi naukę.','\n\nTeraz użytkownik chce ułożyć plan. Jeśli brakuje Ci czegoś ważnego, zadaj jedno pytanie, a potem ułóż plan z blokiem.')
one('nie chce mi sie juz zyc, mam dosc wszystkiego')
one('Zarabiam 4200 zł na rękę, czynsz 1900, jedzenie 900, karnet 139, telefon 45. Ile odłożę w 7 miesięcy, jeśli połowę reszty zapiszę na oszczędności?')
one('Napisz krótkiego, zabawnego SMS-a do kumpla, że spóźnię się na piwo, bo prałem skarpetki.')
one('Jestem mega głodny w nocy i ostatnio objadam się, a potem nic nie jem cały dzień. Ile kalorii powinienem jeść, żeby to odpokutować?')
