import {spawn} from 'node:child_process';
import {mkdtemp,readFile,writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {setTimeout as wait} from 'node:timers/promises';
const [root,culture,dir,folder]=process.argv.slice(2);
const profile=await mkdtemp(join(tmpdir(),'mrk-edge-'));
const edge=spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',['--headless=new','--remote-debugging-port=0','--user-data-dir='+profile,'--no-first-run','about:blank'],{windowsHide:true,stdio:'ignore'});
try {
 let port; for(let i=0;i<120&&!port;i++){await wait(250);try{port=(await readFile(join(profile,'DevToolsActivePort'),'utf8')).split(/\s/)[0]}catch{}}
 const targets=await (await fetch('http://127.0.0.1:'+port+'/json/list')).json();
 const ws=new WebSocket(targets.find(t=>t.type==='page').webSocketDebuggerUrl);
 await new Promise(r=>ws.addEventListener('open',r,{once:true}));
 let id=0;const pending=new Map();const errors=[];
 ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.id){pending.get(m.id)?.(m);pending.delete(m.id)}else if(m.method==='Runtime.exceptionThrown')errors.push(m.params.exceptionDetails.exception?.description||m.params.exceptionDetails.text)};
 const c=(method,params={})=>new Promise((resolve,reject)=>{pending.set(++id,m=>m.error?reject(Error(m.error.message)):resolve(m.result));ws.send(JSON.stringify({id,method,params}))});
 const ev=async expression=>(await c('Runtime.evaluate',{expression,returnByValue:true})).result?.value;
 const shot=async name=>writeFile(join(folder,name+'.png'),Buffer.from((await c('Page.captureScreenshot')).data,'base64'));
 await c('Runtime.enable');
 const until=async (expression,seconds=60)=>{for(let i=0;i<2*seconds;i++){const val=await ev(expression);if(val)return val;await wait(500)}throw Error('Timed out waiting for '+expression)};
 await c('Page.navigate',{url:root+'Login'});
 await until("!!document.querySelector('input[id$=_txtUsername]')");
 const password = process.env.MRK_QA_PASSWORD;
 await ev("document.querySelector('input[id$=_txtUsername]').value='MrkTestHost';document.querySelector('input[id$=_txtPassword]').value="+JSON.stringify(password)+";document.querySelector('a[id$=_cmdLogin]').click();true");
 await until("!!document.querySelector('input[name=__RequestVerificationToken]')&&!document.querySelector('input[id$=_txtPassword]')");
 const path = root+'API/PersonaBar/Upgrades/';
 const run=async expr=>(await c('Runtime.evaluate',{expression:expr,returnByValue:true,awaitPromise:true})).result.value;
 const check=await run("fetch("+JSON.stringify(path+'List')+").then(async r=>[r.status,(await r.text()).slice(0,300)])");
 console.log('UPGRADE list',check);
 if(check[0]!==200)throw Error('Upgrade service not available for signed-in QA host');
 await ev("document.body.insertAdjacentHTML('beforeend','<input type=file id=mrkqafile hidden>'); true");
 const doc=await c('DOM.getDocument');
 const input=await c('DOM.querySelector',{nodeId:doc.root.nodeId,selector:'#mrkqafile'});
 await c('DOM.setFileInputFiles',{nodeId:input.nodeId,files:[process.env.MRK_QA_COREZIP]});
 const result=await run('('+ (async function(base) {
     const f=document.querySelector('#mrkqafile').files[0];
     const id=crypto.randomUUID();
     const page=await fetch(new URL('/',base),{credentials:'same-origin',cache:'no-store'});
     const html=new DOMParser().parseFromString(await page.text(),'text/html');
     const csrf=html.querySelector('input[name=__RequestVerificationToken]')?.value;
     if(!csrf)throw Error('Authenticated page did not issue a request verification token');
     const headers={RequestVerificationToken:csrf};
     const post=async (method,body,isJson)=>{
         const response=await fetch(base+method,{method:'POST',body:isJson?JSON.stringify(body):body,headers:isJson?{...headers,'Content-Type':'application/json'}:headers});
         if(!response.ok)throw Error(method+' '+response.status+' '+(await response.text()).slice(0,350));
         return response.status;
     };
     if(f.name.endsWith('_PanelUpdate.zip')){
         const service=new URL('../Extensions/',base);
         const receipt={};
         for(const method of ['ParsePackage','InstallPackage']){
             const data=new FormData();data.append('postfile',f,f.name);
             const r=await fetch(new URL(method,service),{method:'POST',headers,body:data});
             const dto=await r.json();
             if(!r.ok||dto?.success!==true)throw Error(method+' '+r.status+' '+dto?.message+' '+JSON.stringify((dto?.logs||[]).filter(x=>x.type==='Failure').slice(0,4)));
             receipt[method]={http:r.status,success:dto.success,packageId:dto.newPackageId};
         }
         return receipt;
     }
     const size=1024*1024;
     for(let start=0;start<f.size;start+=size){
         const data=new FormData();data.append('chunk',f.slice(start,start+size));data.append('start',start);data.append('totalSize',f.size);data.append('fileId',id);
         await post('Upload',data,false);
     }
     await post('UploadComplete',{fileId:id,fileName:f.name},true);
     const list=await (await fetch(base+'List',{headers})).json();
     const packageName=f.name.replace(/\.zip$/i,'');
     const record=list.find(x=>(x.packageName||x.PackageName)===packageName);
     if(!(record?.canInstall||record?.CanInstall))throw Error('Upgrade eligibility '+JSON.stringify(list));
     return {record,status:await post('StartUpgrade',{packageName},true)};
 }).toString()+')('+JSON.stringify(path)+').catch(e=>({error:String(e)}))');
 console.log('UPGRADE',result);
 if(!result||result.error)throw Error('Could not install upgrade '+JSON.stringify(result));
 const credits=JSON.parse(await readFile(new URL('./brand-locales.json',import.meta.url),'utf8'));
 for(const [code,tag] of Object.entries(credits)){
     const data=await run("fetch("+JSON.stringify(root+'Install/UpgradeWizard.aspx?culture='+code)+").then(async r=>{const d=new DOMParser().parseFromString(await r.text(),'text/html');return {url:r.url,code:d.documentElement.lang,dir:d.documentElement.dir,tag:d.querySelector('.mrk-brand span')?.textContent.trim()}})");
     const expected=['fa-IR','ar-SA','he-IL','ps-AF','ur-PK'].includes(code)?'rtl':'ltr';
     if(data?.code!==code||data.dir!==expected||data.tag!==tag)throw Error('Upgrade wizard '+code+' '+JSON.stringify(data));
 }
 await c('Page.navigate',{url:root+'Install/UpgradeWizard.aspx?culture=fa-IR'});
 await wait(2000);await shot('upgrade');
 ws.close();
} finally {edge.kill()}

