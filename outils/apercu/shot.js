const {chromium}=require('playwright');const http=require('http');const fs=require('fs');const path=require('path');
const views=JSON.parse(process.argv[2]);
const srv=http.createServer((q,s)=>{const f=path.join(__dirname,decodeURIComponent(q.url.split('?')[0].split('#')[0]));
 fs.readFile(f,(e,d)=>{if(e){s.writeHead(404);return s.end();} s.writeHead(200,{'Content-Type':f.endsWith('.js')?'text/javascript':f.endsWith('.html')?'text/html':'application/json'});s.end(d);});}).listen(8765,async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 const p=await b.newPage({viewport:{width:1280,height:720}});
 p.on('console',m=>{if(m.type()==='error')console.log('ERR',m.text())}); p.on('pageerror',e=>console.log('PE',e.message));
 for(const [nom,v] of Object.entries(views)){
   await p.goto('http://localhost:8765/page.html#'+encodeURIComponent(JSON.stringify(v)));
   await p.reload(); await p.waitForFunction('window.done',null,{timeout:120000});
   await p.screenshot({path:__dirname+'/'+nom+'.png'});
 }
 await b.close(); srv.close();});
