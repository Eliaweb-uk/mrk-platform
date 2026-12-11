import {spawn} from 'node:child_process';
import {mkdtemp,readFile,writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {setTimeout as wait} from 'node:timers/promises';
const [root,culture,dir,folder]=process.argv.slice(2);
const edition=JSON.parse(await readFile(new URL('./upstream.json',import.meta.url),'utf8'));
// MRK_QA_RELEASE lets an upgrade test install the previous revision first (for example R2 before R3).
const expectedRelease=process.env.MRK_QA_RELEASE||('v'+edition.platformVersion+' · R'+edition.editionRevision);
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
 const credits=JSON.parse(await readFile(new URL('./brand-locales.json',import.meta.url),'utf8'));
 const brand=credits[culture];
 const wizardCulture=process.argv[7]||culture;
 const wizardDir=['fa-IR','ar-SA','he-IL','ur-PK','ps-AF'].includes(wizardCulture)?'rtl':'ltr';
 const wiz=root+'Install/InstallWizard.aspx?culture='+wizardCulture;
 if(process.argv[6]==='guest'){
  await c('Emulation.setDeviceMetricsOverride',{width:390,height:850,deviceScaleFactor:1,mobile:false});
  await c('Page.navigate',{url:root});
  for(let i=0;i<120&&!await ev("document.readyState==='complete'&&!!document.querySelector('.aperture-divider')");i++)await wait(500);
  for(const width of [390,1280]){
   await c('Emulation.setDeviceMetricsOverride',{width,height:850,deviceScaleFactor:1,mobile:false});await wait(350);
   const s=await ev("(()=>{const b=document.querySelector('.aperture-divider')?.closest('[dir]');return {url:location.href,lang:b?.lang,dir:b?.dir,credit:b?.querySelector('p')?.textContent.trim(),screen:innerWidth,layout:document.documentElement.scrollWidth,font:getComputedStyle(document.body).fontFamily,privateUI:!!document.querySelector('#personaBar-iframe'),privateRequests:performance.getEntriesByType('resource').filter(x=>/MrkWizard|Dnn\\.PersonaBar|Dnn\\.EditBar/i.test(x.name)).length,downloadedFonts:performance.getEntriesByType('resource').filter(x=>/Ubuntu.+woff/i.test(x.name)).length}})()");
   if(s.url!==root||s.lang!==culture||s.dir!==dir||s.credit!==brand||s.layout>width+1||!s.font.includes('system-ui')||s.privateUI||s.privateRequests||s.downloadedFonts)throw Error('Anonymous home '+JSON.stringify(s));
   if(['fa-IR','en-GB'].includes(culture))await shot('guest-'+width);
  }
  ws.close();
 } else if(process.argv[6]==='preview') {
 await c('Page.navigate',{url:wiz});
 for(let i=0;i<100&&!await ev("document.querySelector('.mrk-release')!==null");i++) await wait(400);
 for(const width of [390,1280]){
  await c('Emulation.setDeviceMetricsOverride',{width,height:850,deviceScaleFactor:1,mobile:false});await wait(350);
  const state=await ev("({width:document.documentElement.scrollWidth,lang:document.documentElement.lang,dir:document.documentElement.dir,release:document.querySelector('.mrk-release')?.textContent,overflow:[...document.querySelectorAll('body *')].filter(x=>x.getBoundingClientRect().right>innerWidth+2).slice(0,6).map(x=>x.id||x.className||x.tagName)})");
  if(await ev("document.querySelector('.mrk-brand span')?.textContent.trim()")!==credits[wizardCulture])throw Error('Wrong brand credit '+wizardCulture);
  console.log('WIZARD',width,state);await shot('wizard-'+width);
  if(state.lang!==wizardCulture||state.dir!==wizardDir||state.release!==expectedRelease||state.width>width+1)throw Error('Wizard layout or release mismatch');
 }
 await c('Emulation.setEmulatedMedia',{features:[{name:'prefers-reduced-motion',value:'reduce'}]});
 if(await ev("getComputedStyle(document.querySelector('.mrk-brand'),'::before').animationName")!=='none')throw Error('Reduced motion');
 ws.close();
 } else {
 await c('Page.navigate',{url:wiz+'&initiateinstall=1'});
 let state;
 for(let i=0;i<200;i++){
  await wait(1800);
  state=await ev("({url:location.href,title:document.title,progress:document.querySelector('#percentage')?.innerText,starter:!!document.querySelector('.aperture-divider')})");
  if(i%15===0)console.log('INSTALL',state);
  if(i===5)await shot('progress');
  if(state?.url===root&&state.starter)break;
 }
 if(!state?.starter||state.url!==root)throw Error('Home not reached: '+JSON.stringify(state));
 const home=await ev("({heading:document.querySelector('.aperture-divider')?.parentElement?.querySelector('h2')?.textContent,modules:document.querySelectorAll('[lang=\""+culture+"\"][dir=\""+dir+"\"] div.aperture-divider').length,html:document.querySelector('.aperture-divider')?.closest('[dir]')?.getAttribute('lang'),wizardAssets:performance.getEntriesByType('resource').filter(x=>/MrkWizard|InstallWizard|UpgradeWizard/i.test(x.name)).length})");
 const hero=await ev("(()=>{const block=document.querySelector('.aperture-divider')?.closest('[dir]');return {credit:block?.querySelector('p')?.textContent?.trim(),direction:block&&getComputedStyle(block).direction,align:block&&getComputedStyle(block).textAlign,modules:document.querySelectorAll('div[dir][lang][style*=text-align]').length}})()");
 console.log('HOME',home,hero);await shot('home');
 if(process.argv[6]!=='baseline'){
  if(hero.credit!==brand||hero.direction!==dir||hero.align!=='start'||hero.modules<3)throw Error('Starter credit or direction '+JSON.stringify(hero));
  if(home.html!==culture||home.wizardAssets||errors.length)throw Error('Home/browser check '+JSON.stringify({home,errors}));
  if(culture==='tr-TR'||culture==='ar-SA'){
   const frame="document.getElementById('personaBar-iframe')?.contentDocument";
   const menu=frame+"?.querySelector('li[data-module-name=SiteSettings]')";
   for(let i=0;i<80&&!await ev("!!"+menu);i++)await wait(500);
   if(!await ev("!!"+menu))throw Error('Site settings menu not available');
   await ev(menu+'.click()');
   let form;
   for(let i=0;i<100&&!form;i++){
    await wait(400);
    form=await ev("(()=>{const doc="+frame+";const input=[...doc.querySelectorAll('input[type=text]')].find(x=>x.offsetWidth>20&&!x.disabled);const area=[...doc.querySelectorAll('textarea')].find(x=>x.offsetWidth>20&&!x.disabled);if(!input||!area)return null;input.focus();const css=doc.defaultView.getComputedStyle(input);const acss=doc.defaultView.getComputedStyle(area);return {inputPadding:css.paddingInlineStart,areaPadding:acss.paddingInlineStart,box:css.boxSizing,focused:doc.activeElement===input}})()");
   }
   const adminDir=await ev(frame+".documentElement.dir");
   const adminLang=await ev(frame+".documentElement.lang");
   const panelDir=await ev("(()=>{const doc="+frame+";return doc.defaultView.getComputedStyle(doc.getElementById('personabar-panels')).direction})()");
   console.log('ADMIN',form,adminDir,adminLang,panelDir);
   if(adminDir!==dir||panelDir!==dir||adminLang.toLowerCase()!==culture.toLowerCase())throw Error('Administration language or direction');

   if(!form||parseFloat(form.inputPadding)<10||parseFloat(form.areaPadding)<10||form.box!=='border-box'||!form.focused)throw Error('Admin field geometry');
   await shot('site-settings');
  }
 }
 ws.close();
 }
} finally {edge.kill()}

