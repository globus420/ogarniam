import base64,hashlib,json,urllib.parse as U
from http.server import BaseHTTPRequestHandler as B,ThreadingHTTPServer as S
st={'ref':'R1','n':0};L=open('/tmp/mock.log','a',buffering=1)
class H(B):
    def log_message(s,*a):pass
    def out(s,c,b='',h={}):
        d=(b if isinstance(b,str) else json.dumps(b)).encode();s.send_response(c);[s.send_header(k,v) for k,v in h.items()];s.send_header('Content-Length',str(len(d)));s.end_headers();s.wfile.write(d)
    def do_GET(s):
        u=U.urlparse(s.path);q=dict(U.parse_qsl(u.query));L.write(f"GET {u.path} {sorted(q)} {s.headers.get('Authorization','')}\n")
        if u.path=='/oauth/authorize':return s.out(302,'',{'Location':q['redirect_uri']+'?'+U.urlencode({'code':'KOD1','state':q['state']})})
        if u.path=='/v1/workouts':
            if s.headers.get('Authorization')!='Bearer A2':return s.out(401,{'error':'x'})
            p=int(q['page']);return s.out(200,{'page':p,'page_count':2,'workouts':[{'id':f'm{p}','title':'Test','start_time':'2026-12-2%dT10:00:00+00:00'%(p+5),'end_time':'2026-12-2%dT11:00:00+00:00'%(p+5),'exercises':[{'title':'Squat (Barbell)','sets':[{'type':'normal','weight_kg':100,'reps':5}]}]}]})
        if u.path=='/auth':
            st['ch']=q['code_challenge'];st['lim']=q.get('limit');return s.out(302,'',{'Location':q['callback_url']+'?'+U.urlencode({'code':'KODAI','state':q['state']})})
        s.out(404)
    def do_POST(s):
        if s.path.startswith('/api/v1'):
            j=json.loads(s.rfile.read(int(s.headers['Content-Length'])))
            if s.path=='/api/v1/auth/keys':
                ok=j['code']=='KODAI' and base64.urlsafe_b64encode(hashlib.sha256(j['code_verifier'].encode()).digest()).decode().rstrip('=')==st.get('ch');L.write(f"AI KLUCZ zgodny={ok} limit={st.get('lim')}\n");return s.out(200 if ok else 403,{'key':'sk-or-v1-'+'a'*40} if ok else {})
            L.write(f"AI ROZMOWA {s.headers.get('Authorization','')[:20]} {j.get('model')}\n");return s.out(200,{'choices':[{'message':{'content':'Hej z serwera'}}]})
        q=dict(U.parse_qsl(s.rfile.read(int(s.headers['Content-Length'])).decode()));L.write(f"POST {s.path} {sorted(q)} {q.get('grant_type')} {s.headers.get('Content-Type')}\n")
        if q.get('client_id')!='moje-id-123' or q.get('client_secret')!='sekret+/=123':return s.out(401,{'error':'invalid_client'})
        if q['grant_type']=='authorization_code' and q['code']=='KOD1':return s.out(200,{'access_token':'A1','token_type':'Bearer','expires_in':3600,'refresh_token':'R1','username':'test_user'})
        if q['grant_type']=='refresh_token' and q['refresh_token']==st['ref']:st['ref']='R2';return s.out(200,{'access_token':'A2','expires_in':3600,'refresh_token':'R2'})
        s.out(400,{'error':'invalid_grant'})
S(('127.0.0.1',9100),H).serve_forever()
