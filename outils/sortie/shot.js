const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080},deviceScaleFactor:1});
await p.goto('file:///tmp/sortie/sortie.html');await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);
const ids=['icone'];for(const l of ['fr','en'])for(let i=1;i<=5;i++)ids.push(l+i);
for(const id of ids)await (await p.$('#'+id)).screenshot({path:`/tmp/sortie/${id}.png`});await b.close();})();
