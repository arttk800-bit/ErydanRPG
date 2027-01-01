"""Read-only Eirdan architecture index. Python 3.9+, no Godot or third-party packages."""
import argparse
import hashlib
import json
import re
import subprocess
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SUFFIX = {'.gd', '.gdshader', '.gdshaderinc', '.tscn', '.tres', '.godot', '.cfg', '.py', '.cs'}
REF = re.compile(r"""["']res://([^"'\n]+?\.(?:gdshaderinc|gdshader|tscn|tres|gd|cs))["']""")
FUNC = re.compile(r'^\s*(?:static\s+)?(?:func|def|void|float|vec[234]|bool|int)\s+(\w+)\s*\(')
CACHE = {}

def git(*args):
    try:
        return subprocess.check_output(['git', *args], cwd=ROOT, timeout=2,
                                       stderr=subprocess.DEVNULL, text=True).strip()
    except (OSError, subprocess.SubprocessError):
        return ''

def read(path):
    stat = path.stat()
    key = (stat.st_mtime_ns, stat.st_size, stat.st_ino)
    if path not in CACHE or CACHE[path][0] != key:
        s = path.read_text(encoding='utf-8-sig', errors='replace')
        CACHE[path] = key, s, hashlib.sha256(s.encode()).hexdigest()[:12]
    return CACHE[path][1:]

def index():
    notes, stamp = read(ROOT/'PROJECT.md')
    history, systems = notes.split('## Системы', 1)
    groups = []
    for part in systems.split('### ')[1:]:
        title, paths, memo = part.strip().split('\n', 2)
        groups.append(dict(name=title, paths=paths.split()[1:], memo=memo.strip()))
    groups.append(dict(name='Без раздела', paths=[], memo='Новый файл. Уточнить назначение в PROJECT.md.'))
    files = {}
    for path in sorted(ROOT.rglob('*')):
        rel = path.relative_to(ROOT)
        if path.suffix not in SUFFIX or any(p.startswith('.') or p in ('android','build','__pycache__') for p in rel.parts): continue
        if not path.is_file() or path.is_symlink() or ROOT not in path.resolve().parents: continue
        name = rel.as_posix()
        group = next((g['name'] for g in groups for pat in g['paths']
                      if name == pat or (pat.endswith('/') and name.startswith(pat))), 'Без раздела')
        s, digest = read(path)
        refs, funcs, saves = {}, {}, set()
        lines = s.splitlines()
        for i, line in enumerate(lines, 1):
            if line.lstrip().startswith(('#','//')): continue
            if (m := FUNC.match(line)): funcs[m[1]] = i
            if path.suffix != '.py':
                for ref in REF.findall(line): refs.setdefault(ref, i)
                saves.update(re.findall(r'user://[\w./-]+', line))
        files[name] = dict(group=group, lines=len(lines), hash=digest, refs=refs,
                           exports=re.findall(r"^@export.*?var\s+(\w+)",s,re.M), funcs=funcs, saves=sorted(saves), incoming=[])
    for name, f in files.items():
        for ref in f['refs']:
            if ref in files: files[ref]['incoming'].append(name)
    for g in groups:
        g['files'] = [n for n,f in files.items() if f['group']==g['name']]
    groups = [g for g in groups if g['files']]
    head = git('rev-parse','HEAD')
    branch = git('branch','--show-current')
    def setting(file, key):
        for line in read(ROOT/file)[0].splitlines() if (ROOT/file).exists() else []:
            if line.startswith(key+'='): return line.split('=',1)[1].strip('"')
        return '—'
    data = dict(groups=groups, files=files, decisions=[l[2:] for l in history.splitlines() if l.startswith('- ')],
                version=setting('project.godot','config/version'), code=setting('export_presets.cfg','version/code'),
                renderer=setting('project.godot','renderer/rendering_method.mobile'),
                branch=branch, head=head, notes=stamp)
    data['revision'] = hashlib.sha256(json.dumps(data,sort_keys=True).encode()).hexdigest()[:12]
    return data

def summary(d, query):
    print('Eirdan', d['version'], d['renderer'], d['branch'], d['head'] or 'локальные файлы', d['revision'])
    print(*d['decisions'],sep='\n')
    for g in d['groups']:
        matches = []
        for n in g['files']:
            f=d['files'][n]
            hits=[k+':'+str(i) for k,i in f['funcs'].items() if query and query in k.casefold()]
            if query and not hits and query not in (n+' '+g['name']+' '+' '.join(f['exports']+f['saves'])).casefold(): continue
            matches.append(n+' '+', '.join(hits))
            if query:
                matches.append('  использует: '+', '.join(f['refs'])+' | используется в: '+', '.join(f['incoming']))
        if matches: print('\n'+g['name'],g['memo'],*matches,sep='\n')

def page(data,live=False):
    raw=json.dumps(data,ensure_ascii=False).replace('<','\\u003c')
    return HTML.replace('__LIVE__',json.dumps(live)).replace('__DATA__',raw)

def serve():
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.headers.get('Host') not in ('127.0.0.1:8765','localhost:8765'):
                self.send_error(403); return
            if self.path not in ('/', '/index.json'):
                self.send_error(404); return
            try:
                d=index()
            except (OSError,ValueError):
                self.send_error(503); return
            if self.headers.get('If-None-Match')=='"'+d['revision']+'"':
                self.send_response(304); self.end_headers(); return
            home=self.path=='/'
            body=(page(d,True) if home else json.dumps(d)).encode()
            self.send_response(200)
            self.send_header('Content-Type',('text/html' if home else 'application/json')+'; charset=utf-8')
            self.send_header('Cache-Control','no-store')
            self.send_header('ETag','"'+d['revision']+'"')
            self.send_header('Content-Length',str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        def log_message(self,*args): pass
    print('http://127.0.0.1:8765',flush=True)
    HTTPServer(('127.0.0.1',8765),Handler).serve_forever()

HTML = r'''<!doctype html>
<html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Eirdan · Карта проекта</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#101b1e;color:#edf0e6;font:16px/1.5 system-ui}main{max-width:1120px;margin:auto;padding:26px 4vw}header,.bar{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap}strong,small,summary{color:#e5c282}small{letter-spacing:1px}h1{font:normal clamp(27px,4vw,46px) Georgia;margin:8px 0 16px}h2{font-size:20px;margin:6px 0}button,input{font:inherit;text-align:left;background:#1a2a2e;color:inherit;border:1px solid #354c50;border-radius:10px;padding:12px;cursor:pointer;min-width:0;overflow-wrap:anywhere}button:hover,button.active{background:#27433f;border-color:#94c7ac}input{width:100%;cursor:text}#status,code{color:#a7d6bc}#groups{display:grid;grid-template-columns:repeat(auto-fit,minmax(144px,1fr));gap:8px;margin:16px 0}#groups button{display:grid;gap:5px}.grid{display:grid;grid-template-columns:34% 1fr;gap:14px}article,details{padding:18px;border:1px solid #34474b;background:#152328;border-radius:14px;min-width:0;overflow-wrap:anywhere}details{margin-top:16px}summary{cursor:pointer}p{color:#c3d0cc;margin:10px 0}#files{display:flex;flex-direction:column;gap:6px;max-height:490px;overflow:auto}#files button{font-size:14px}#detail button{font-size:14px;padding:6px 10px;margin:3px}code{font:14px/1.7 monospace;overflow-wrap:anywhere}a{color:#a7d6bc}#foot{font-size:13px;color:#90aaa6}#status{font-size:14px}@media(max-width:680px){.grid{grid-template-columns:100%}#files{max-height:155px}main{padding:18px 14px}#groups{grid-template-columns:1fr 1fr}#groups button{padding:8px 10px}article{padding:14px}}
</style>
<main><header><small>EIRDAN　/　CORE</small><span id="status"></span></header>
<h1>Карта проекта</h1><p id="spec"></p>
<input id="search" placeholder="Поиск по файлу, функции или параметру" aria-label="Поиск">
<nav id="groups"></nav><div class="grid"><section id="files"></section><article id="detail"></article></div>
<details open><summary>Память проекта · решения и проверки</summary><section id="notes"></section></details>
<p id="foot"></p></main>
<script>
let data=__DATA__, live=__LIVE__, current='Main.gd', group='', changed=[];
const el=id=>document.getElementById(id);
function add(host,tag,str,click){
 const node=document.createElement(tag);node.textContent=str;host.append(node);if(click)node.onclick=click;return node
}
function go(name){if(!data.files[name])return;current=name;group=data.files[name].group;el('search').value='';draw()}
function draw(){
 const all=Object.keys(data.files),q=el('search').value.toLowerCase().trim();
 el('spec').textContent='Godot  ·  '+data.renderer+'  /  v'+data.version+'  /  '+all.length+' файлов в индексе';
 el('groups').replaceChildren();el('files').replaceChildren();el('detail').replaceChildren();
 for(const g of data.groups){
  let b=add(el('groups'),'button',g.name,()=>go(g.files[0]));
  add(b,'small',String(g.files.length).padStart(2,'0'));if(!q&&group===g.name)b.className='active'
 }
 const matches=all.filter(n=>{const f=data.files[n];return q?[n,f.group,...f.exports,...Object.keys(f.funcs)].join(' ').toLowerCase().includes(q):!group||group===f.group});
 if(!matches.includes(current))current=matches[0];
 for(const n of matches){
  let b=add(el('files'),'button',(changed.includes(n)?'● ':'')+n.split('/').pop(),()=>{current=n;draw()});
  if(n===current)b.className='active'
 }
 const box=el('detail');
 if(!current)add(box,'p','Совпадений нет. Измени запрос или выбери раздел.');
 else{
  const f=data.files[current],g=data.groups.find(g=>g.name===f.group);
  add(box,'small',g.name+'  /  '+f.lines+' строк');add(box,'h2',current);add(box,'p',g.memo);
  for(const [title,refs] of [['Использует →',Object.keys(f.refs)],['← Используется в',f.incoming]]){
   if(!refs.length)continue;
   add(box,'p',title);
   for(const n of refs)if(data.files[n])add(box,'button',n.split('/').pop(),()=>go(n));else add(box,'strong','Нет в индексе: '+n)
  }
  if(f.exports.length){add(box,'p','Параметры инспектора');add(box,'code',f.exports.join(' · '))}
  if(Object.keys(f.funcs).length){add(box,'p','Функции и строки');add(box,'code',Object.entries(f.funcs).map(([k,i])=>k+' : '+i).join('   /   '))}
  const link=add(box,'a','Открыть файл на GitHub ↗');link.style.display='block';link.style.marginTop='16px';
  link.href='https://github.com/arttk800-bit/ErydanRPG/blob/eirdan-core/'+current.split('/').map(encodeURIComponent).join('/')
 }
 el('notes').replaceChildren();for(const line of data.decisions)add(el('notes'),'p',line);
 el('foot').textContent=(live?'Локальная папка · опрос каждые 3 с':'Автономный снимок · без синхронизации')+' · '+(data.branch||'eirdan-core')+' · '+data.revision+' · Только явные ссылки res://. Решения обновляются вручную.'+(changed.length?' Изменения: '+changed.join(', '):'')
}
el('search').oninput=()=>{group='';draw()};el('status').textContent=live?'● Локальная карта':'Снимок проекта';draw();
async function poll(){
 try{
  const r=await fetch('/index.json',{headers:{'If-None-Match':'"'+data.revision+'"'}});
  if(r.status!==304){
   if(!r.ok)throw Error();
   const next=await r.json();changed=[...new Set([...Object.keys(next.files),...Object.keys(data.files)])].filter(k=>data.files[k]?.hash!==next.files[k]?.hash);
   data=next;if(!data.groups.some(g=>g.name===group))group='';draw()
  }
  el('status').textContent='● Проверено в '+new Date().toLocaleTimeString()
 }catch{el('status').textContent='Нет связи · последние данные'}
 setTimeout(poll,3000)
}
if(live)poll()
</script></html>'''

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--serve',action='store_true')
    mode.add_argument('--json',action='store_true')
    mode.add_argument('--find',default='')
    mode.add_argument('--html',type=Path)
    args=parser.parse_args()
    if args.serve: serve()
    elif args.json: print(json.dumps(index(),ensure_ascii=False))
    elif args.html: args.html.write_text(page(index()),encoding='utf-8')
    else: summary(index(),args.find.casefold())
