_screen26() {
  local n="$1" pw rc
  pw="$(_pw_dir)"
  if [[ $n != ty_* && -z "$pw" ]]; then echo "skipped: $n — needs playwright"; return; fi
  (cd "$SCRATCH" && node --input-type=module - "$UTILS" "$pw" "$n" <<'JS'
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
const [u,pw,name]=process.argv.slice(2), k=name.at(-1);
if(name.startsWith('ty')) {
 const api=await import(`${u}/tf-appium.mjs`);
 let typed=0,reads=0,cleared=false,clicked=false;
 const text='user@host';
 const s={click:async el=>{if(el==='button')clicked=true},call:async(m,p,b)=>{
   if(m==='POST' && (p==='/actions'||p==='/execute/sync')){typed++;return}
   if(p.endsWith('/clear')){cleared=true;return}
   if(m==='GET'){
    reads++;
    if(k==='a'||k==='b'&&cleared)throw Error('unreadable');
    if(k==='h')return '•••••••••';
    if('cfg'.includes(k))return 'wrongword';
    return typed===2||k==='e'&&reads>2?text:cleared?'':text.replace('@','');
   }
 },find:async(_,q)=>q.includes('49')?'user':q.includes('50')?'pw':'button',
 source:async()=>'<XCUIElementTypeSecureTextField/>',shot:async()=>''};
 s.type=(el,t,opts)=>api.typeInto(s,el,t,opts || 1);
 if(k==='g'){
   const src=readFileSync(`${u}/tf-verify-native.mjs`,'utf8');
   let result;
   if(src.includes('export async function signIn')){
     result=await (await import(`${u}/tf-verify-native.mjs`)).signIn(s,text,'dummy');
   }else{
     // The old CLI has no importable entry. Run its actual form submission statements.
     const body=src.slice(src.indexOf('await s.type(user'),src.indexOf('const t0 = Date.now()',src.indexOf('await s.type(user')));
     assert(body.includes('await s.click(btn)'),'could not run: caller missing');
     await new Function('s','USER','PASSWORD',`return (async()=>{const user='user',pw='pw',control=async()=>'button',win='win';${body}})()`)(s,text,'dummy');
   }
   console.log('submitted',clicked);
   assert(!clicked && result?.reason==='the user name did not read back exactly');
 }else if(k==='h'){
   const r=api.typeIntoDetail?await api.typeIntoDetail(s,'pw','dummytext',{masked:true}):await api.typeInto(s,'pw','dummytext',1);
   assert.equal(typed,1);assert(!/dummytext|•/.test(JSON.stringify(r)));
   if(api.typeIntoDetail)assert(!reads && r.why==='masked: cannot be read back');
 }else{
   const ok=await api.typeInto(s,'user',text,1);
   console.log({ok,typed,reads});
   assert.equal(ok,'de'.includes(k));assert.equal(typed,k==='d'?2:1);
   if(api.typeIntoDetail && 'abcf'.includes(k)){
    cleared=false;typed=0;
    const r=await api.typeIntoDetail(s,'user',text,{wait:1});
    assert.equal(r.why,'ab'.includes(k)?'could not read the box':'the box holds different text');assert.equal(r.attempts,1);
   }
 }
}else{
 const {chromium}=createRequire(import.meta.url)(pw+'/node_modules/playwright');
 const browser=await chromium.launch({headless:true});
 try{
  const page=await browser.newPage();
  if(name.startsWith('ch')){
   const {follow}=await import(`${u}/tf-chooser.mjs`);
   const row=(id,key=id,more='')=>`<tr ${key?`data-key="${key}"`:''}><td>`+id+`</td><td>`+more+`<button>Read</button></td></tr>`;
   const rows={a:row(14)+row(4),b:row(7),c:row(4,0)+row(5,0),d:row(4)+row(4),e:row(9,4),f:row(14,14,'4<a href="/People/4/Charts/14">Other</a>'),g:'<tr><td><a href="/Reading/4">Read</a></td></tr>',h:row(14,0)+row(4,0)};
   await page.route('**/*',r=>r.fulfill({contentType:'text/html',body:`<table><tr><th>Id</th></tr>${rows[k]}</table><script>
    window.clicks=[];document.onclick=e=>{e.preventDefault();const id=e.target.closest('tr').cells[0].innerText;clicks.push(id);history.pushState({},'',e.target.getAttribute('href')||'/Reading/'+id)}</script>`}));
   const r=await follow({route:'/Reading/4',route_pattern:'/Reading/{id}'},{from:'/pick',action:'Read',keyCell:'eh'.includes(k)?'Id':''},page,()=>page.goto('http://fixture.test/pick'),200);
   const clicks=await page.evaluate(()=>window.clicks), yes='agh'.includes(k);
   console.log(r,clicks,page.url());assert.equal(clicks.length,Number(yes));assert.equal(r.reached,yes);
   assert.equal(new URL(page.url()).pathname,yes?'/Reading/4':'/pick');
   if(!yes && !process.env.TF_OLD_PROJECT)assert.match(r.why,new RegExp(({b:'no row',c:'no row key',d:'2 rows',e:'disagree',f:'no row'})[k]));
  }else{
   const {dropdownFindings}=await import(`${u}/tf-dropdowns.mjs`);
   const results=[];
   for(const width of [1280,390]){
    await page.setViewportSize({width,height:800});
    const panel=({b:'rem',c:'grow',d:'matched',e:'auto',f:'auto',j:'auto'})[k]||'fixed';
    await page.setContent(`<style>body{font:16px/22px Arial}button{width:270px}.fixed{width:300px}.rem{width:16rem}.matched{width:100%}
      section{position:absolute;max-width:270px;top:${k==='i'?790:50}px} .fixed,.rem{max-width:none}
      [role=option]{${k==='g'?'white-space:nowrap;overflow:hidden':k==='h'?'max-height:22px;overflow:hidden':''}}</style>
      <button aria-haspopup="listbox" onclick="p.hidden=!p.hidden">Choose</button>
      <div style="${k==='d'?'width:270px;position:relative':''}"><section hidden id=p class="${panel}" ${k==='j'?'data-tf-width="set"':''}
      style="${k==='c'?'width:max-content;min-width:200px':k==='f'?'min-width:200px':''}"><div role=listbox><div role=option>${'a long option '.repeat(6)}</div></div></section></div>`);
    const f=await dropdownFindings(page,width,{settle:300});assert.equal(f.tally.opened,1,'could not run: no list');
    const lines=f.map(x=>x.detail).join(' ');console.log(width,lines||'visible');
    results.push('abdj'.includes(k)?!lines:'cef'.includes(k)?lines.includes('too narrow'):k==='i'?lines.includes('outside the window'):lines.includes('cuts'));
   }
   assert(results.every(Boolean));
  }
 }finally{await browser.close()}
}
JS
  ); rc=$?
  if [[ $rc == 0 ]];then ok "$n" "screen behaviour"; else bad "$n" "screen behaviour";fi
}
for _n in ch_26{a..h} ty_26{a..h} dd_26{a..j}; do
  eval "$_n() { _screen26 $_n; }"; N30_CASES+=("$_n")
done
