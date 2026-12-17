"""Local stdio MCP service, no HTTP or remote transport. Python >= 3.9."""
import json,sys,os,shutil,tempfile,subprocess,time
from pathlib import Path
HERE=Path(__file__).resolve().parents[1]
S={"type":"string"}
B={"type":"boolean"}
N={"type":"number"}
I={"type":"integer"}
def array(item):return {"type":"array","items":item}
def obj(props,req=()):return {"type":"object","properties":props,"required":list(req),"additionalProperties":False}
base={"model":S,"scope":S}
query=dict(base,depth=I,follow=B)
items=dict(query,limit=I,offset=I,text=S,type=S)
edit=obj({"op":{"type":"string","enum":["add_block","configure","connect","disconnect","delete_block"]},"type":S,"name":S,"ref":S,"params":{"type":"object"},"block":S,"target":S},["op"])
sim={"model":S,"stop":N,"dataset":S}
check=obj({"signal":S,"start":N,"finish":N,"min":N,"max":N,"mode":{"type":"string","enum":["all","any"]}},["signal","start","finish","min","max","mode"])
spec={
 "session_info":("Start or inspect this isolated MATLAB R2020b worker. No GUI session is attached.",{},[]),
 "model_open":("Load a trusted absolute .slx file in this worker. Dependencies are ordered folder paths. Model callbacks may run.",{"file":S,"folders":array(S)},["file"]),
 "model_overview":("List direct block counts, subsystems and solver. Scope accepts root, relative path or blk_SID.",query,["model"]),
 "model_read":("Return blocks, input sources, library links and positions. Default depth 1, limit 80.",items,["model"]),
 "model_find":("Find blocks by name substring or block type. Default depth 100. Set follow=true to inspect libraries.",items,["model"]),
 "model_query_params":("Read named simple block parameters at scope.",dict(base,names=array(S)),["model","scope","names"]),
 "model_edit":("Edit one scope on a fresh copy of a saved model. output is a new absolute .slx path. Refer to new blocks by #ref, wires as #a.y1 -> blk_3.u1. strict defaults true.",dict(base,output=S,operations=array(edit),strict=B),["model","output","operations"]),
 "model_check":("Check connectivity, unresolved links and block rectangle overlaps. Limit depth on large models.",query,["model"]),
 "model_simulate":("Run for finite seconds, list root outputs. Optional trusted MAT contains Dataset ds.",sim,["model","stop"]),
 "model_test":("Simulate with finite stop. Check scalar root outport or dotted bus signal in inclusive time windows, all or any sampled points.",dict(sim,checks=array(check)),["model","stop","checks"]),
 "bus_read":("List worker base Simulink.Bus definitions or read one object's fields.",{"name":S},[]),
 "bus_load":("Explicitly load only new Simulink.Bus objects from a trusted local MAT. Reject all collisions.",{"file":S},["file"]),
 "bus_compare":("Compare a reference bus MAT to worker base. Optional name filter. Reads only.",{"file":S,"name":S},["file"])}
TOOLS=[{"name":k,"description":v[0],"inputSchema":obj(*v[1:])} for k,v in spec.items()]
worker=None
queue=None
def stop():
    if not queue:return
    (queue/"STOP").touch()
    if worker and worker.poll() is None:
        try:worker.wait(timeout=10)
        except subprocess.TimeoutExpired:return
    shutil.rmtree(queue,ignore_errors=True)
def start():
    global worker,queue
    if worker and worker.poll() is None:return
    stop()
    exe=os.environ.get("SL20_MATLAB") or shutil.which("matlab")
    if not exe:raise RuntimeError("Set SL20_MATLAB to the full MATLAB R2020b executable.")
    queue=Path(tempfile.mkdtemp(prefix="sl20_"))
    env=dict(os.environ,SL20_QUEUE=str(queue),SL20_HOME=str(HERE/"matlab"))
    with (queue/"worker.log").open("wb") as log:
        worker=subprocess.Popen([exe,"-sd",str(queue),"-batch","addpath(getenv('SL20_HOME')); sl20_worker"],env=env,cwd=queue,stdin=subprocess.DEVNULL,stdout=log,stderr=subprocess.STDOUT,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
def run(tool,args):
    if tool not in spec:raise ValueError("Unknown tool")
    _,props,required=spec[tool]
    if not isinstance(args,dict) or set(args)-set(props) or set(required)-set(args):raise ValueError("Invalid arguments")
    for k in ("file","output","dataset"):
        if k in args and not Path(args[k]).is_absolute():raise ValueError(k+" requires an absolute path")
    start()
    if (queue/"STOP").exists():raise RuntimeError("Previous request timed out. Restart this worker.")
    f=queue/"request.tmp";f.write_text(json.dumps(dict(tool=tool,args=args),ensure_ascii=True,allow_nan=False),encoding="ascii");f.replace(queue/"request.json")
    r=queue/"response.json";end=time.monotonic()+850
    while not r.is_file():
        if worker.poll() is not None:raise RuntimeError((queue/"worker.log").read_bytes()[-1200:].decode("utf-8","replace"))
        if time.monotonic()>end:
            (queue/"STOP").touch()
            raise TimeoutError("MATLAB timeout. The in-flight request may still complete. Check your output before retrying.")
        time.sleep(.1)
    z=json.loads(r.read_text(encoding="utf-8"));r.unlink()
    if not z["ok"]:raise RuntimeError(z["error"])
    return z["data"]
def answer(q):
    m=q.get("method");p=q.get("params",{})
    if m=="initialize":
        v=p.get("protocolVersion")
        if v not in ["2024-11-05","2025-03-26","2025-06-18","2025-11-25"]:v="2025-06-18"
        return dict(protocolVersion=v,serverInfo={"name":"sl20","version":"1.0.0"},capabilities={"tools":{"listChanged":False}})
    if m=="tools/list":return {"tools":TOOLS}
    if m=="tools/call":
        try:res=json.dumps(run(p["name"],p.get("arguments",{})),ensure_ascii=False);err=False
        except Exception as e:res=str(e);err=True
        return {"content":[{"type":"text","text":res}],"isError":err}
    if m=="ping":return {}
    raise KeyError(m)
if __name__=="__main__":
    try:
        for line in sys.stdin.buffer:
            out={"jsonrpc":"2.0","id":None}
            try:
                q=json.loads(line)
                if "id" not in q:continue
                out["id"]=q["id"];out["result"]=answer(q)
            except Exception as e:out["error"]={"code":-32601 if isinstance(e,KeyError) else -32600,"message":str(e)}
            sys.stdout.buffer.write((json.dumps(out,ensure_ascii=False)+"\n").encode("utf8"));sys.stdout.buffer.flush()
    finally:stop()
