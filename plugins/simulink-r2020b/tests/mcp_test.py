import json,sys,subprocess,tempfile
from pathlib import Path
script=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'server'/'sl20_server.py'
p=subprocess.Popen([sys.executable,'-I','-B',str(script)],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
def rpc(m,**args):
    p.stdin.write(json.dumps(dict(jsonrpc='2.0',id=1,method=m,params=args)).encode()+b'\n');p.stdin.flush()
    r=json.loads(p.stdout.readline())['result']
    if m=='tools/call':
        assert not r['isError'],r
        return json.loads(r['content'][0]['text'])
    return r
def tool(n,**kwargs):return rpc('tools/call',name=n,arguments=kwargs)
try:
    print(rpc('initialize',protocolVersion='2025-06-18'))
    print(len(rpc('tools/list')['tools']))
    assert tool('session_info')['release']=='2020b'
    if len(sys.argv)>2:
        f=Path(sys.argv[2]).resolve()
        r=tool('model_open',file=str(f));print(r)
        a=tool('model_read',model=f.stem);assert a['total']==2
        path=Path(tempfile.mkdtemp())/'MCP20_Test.slx'
        key=next(b['id'] for b in a['blocks'] if b['type']=='Constant')
        r=tool('model_edit',model=f.stem,output=str(path),operations=[dict(op='configure',block=key,params=dict(Value='7'))]);assert r['checks']['connectivityOK']
        res=tool('model_test',model=path.stem,stop=0.1,checks=[dict(signal='Y',mode='all',min=7,max=7,start=0,finish=.1)]);print(res);assert res['pass']
    print("MCP PASS")
finally:
    p.stdin.close();p.wait(timeout=50)