const fs=require('fs');
const T={
fr:[["setup","DE 0 À 1 MILLION","D'ABONNÉS","Filme. Monte. Publie. Deviens viral.","🔴 1 024 318 abonnés"],
["salon2","TON LOFT,","TON STYLE","Hérite de l'appart, transforme-le en studio de rêve.","🛋️ Déco à effets"],
["rue","UNE VRAIE VILLE","À FILMER","Scoops, voisins, café, plage, concerts.","📍 Ville vivante"],
["s_noel_nuit","ÉVÉNEMENTS","DE SAISON","Noël, Halloween, été : décors, quêtes, souvenirs.","🎄 Noël est là"],
["d_plage","JOUE AVEC","TES AMIS","Visite leur appart, like, défi mondial chaque semaine.","🌍 Défi mondial"]],
en:[["setup","FROM 0 TO 1 MILLION","SUBSCRIBERS","Film. Edit. Upload. Go viral.","🔴 1,024,318 subscribers"],
["salon2","YOUR LOFT,","YOUR STYLE","Inherit the flat, turn it into a dream studio.","🛋️ Decor with perks"],
["rue","A REAL CITY","TO FILM","Scoops, neighbours, café, beach, concerts.","📍 Living city"],
["s_noel_nuit","SEASONAL","EVENTS","Christmas, Halloween, summer: decor, quests, keepsakes.","🎄 Christmas is here"],
["d_plage","PLAY WITH","YOUR FRIENDS","Visit their flat, like, weekly world challenge.","🌍 World challenge"]]};
let h=`<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face{font-family:G;font-weight:500;src:url(m500.ttf)}@font-face{font-family:G;font-weight:900;src:url(m900.ttf)}
body{margin:0;font-family:G,'Noto Color Emoji'}.t{position:relative;width:1920px;height:1080px;overflow:hidden}
.bg{position:absolute;inset:0;background-size:cover;background-position:center;filter:saturate(1.25) contrast(1.05)}
.sh{position:absolute;inset:0;background:linear-gradient(90deg,#0b0614f2 0,#0b0614b0 38%,#0b061400 62%)}
.l1,.l2{position:absolute;left:90px;font-weight:900;color:#fff;letter-spacing:-2px;line-height:1;text-shadow:0 8px 30px #000a}
.l1{top:300px;font-size:120px}.l2{top:430px;font-size:150px;color:#ff2a4a}
.sub{position:absolute;left:94px;top:620px;font-size:44px;color:#fff;font-weight:500;width:900px;text-shadow:0 4px 16px #000}
.pill{position:absolute;right:80px;top:80px;background:#ff2a4a;color:#fff;font-weight:900;font-size:46px;padding:18px 34px;border-radius:60px;box-shadow:0 10px 40px #ff2a4a88}
.logo{position:absolute;left:90px;top:80px;display:flex;align-items:center;gap:22px}
.play{width:56px;height:56px;border-radius:50%;background:#ff2a4a;border:8px solid #fff;box-shadow:0 0 30px #ff2a4a}
.nm{font-weight:900;font-size:58px;color:#fff;letter-spacing:1px}
.elyx{position:absolute;left:94px;bottom:70px;font-weight:900;color:#fff9;font-size:26px;letter-spacing:6px}
.ico{position:relative;width:512px;height:512px;overflow:hidden}
</style></head><body>`;
for(const lg of ['fr','en'])T[lg].forEach((r,i)=>{h+=`<div class="t" id="${lg}${i+1}"><div class="bg" style="background-image:url(${r[0]}.png)"></div><div class="sh"></div>
<div class="logo"><div class="play"></div><div class="nm">CREATOR LIFE</div></div>
<div class="l1">${r[1]}</div><div class="l2">${r[2]}</div><div class="sub">${r[3]}</div><div class="pill">${r[4]}</div><div class="elyx">ELYX STUDIO</div></div>`;});
h+=`<div class="ico" id="icone"><div class="bg" style="background-image:url(setup.png);background-position:62% 50%;filter:saturate(1.3) brightness(.75)"></div>
<div style="position:absolute;inset:0;background:radial-gradient(circle at 50% 42%,#0000 0,#0b0614cc 75%)"></div>
<div style="position:absolute;left:181px;top:70px;width:150px;height:150px;border-radius:50%;border:12px solid #fff;box-sizing:border-box;box-shadow:0 0 60px #ff2a4a"></div>
<div style="position:absolute;left:211px;top:100px;width:90px;height:90px;border-radius:50%;background:#ff2a4a"></div>
<div style="position:absolute;left:0;right:0;top:228px;text-align:center;font-weight:900;font-size:26px;color:#ff2a4a;letter-spacing:6px">● REC</div>
<div style="position:absolute;left:0;right:0;top:280px;text-align:center;font-weight:900;font-size:78px;color:#fff;line-height:.95;text-shadow:0 6px 24px #000">CREATOR<br><span style="color:#ff2a4a">LIFE</span></div>
<div style="position:absolute;right:26px;top:26px;background:#fff;color:#ff2a4a;font-weight:900;font-size:30px;padding:6px 16px;border-radius:30px">1M</div></div>`;
fs.writeFileSync('sortie.html',h+'</body></html>');
