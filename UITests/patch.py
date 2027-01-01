import re
p='App/Hevy.swift';s=open(p).read()
for a in('"https://hevy.com"','"https://api.hevyapp.com"'):
    assert s.count(a)==1;s=s.replace(a,'"http://127.0.0.1:9100"')
open(p,'w').write(s)
p='App/Assistant.swift';s=open(p).read()
for a in('https://openrouter.ai/auth"','https://openrouter.ai/api/v1/auth/keys','https://openrouter.ai/api/v1/chat/completions'):
    assert s.count(a)==1,a;s=s.replace(a,a.replace('https://openrouter.ai','http://127.0.0.1:9100'))
open(p,'w').write(s)
p='project.yml';s=open(p).read();a='        NSSupportsLiveActivities: true\n';assert a in s
s=s.replace(a,a+'        NSAppTransportSecurity: {NSAllowsArbitraryLoads: true}\n',1);open(p,'w').write(s);print('zamienione')
