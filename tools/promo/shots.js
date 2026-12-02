const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:844},deviceScaleFactor:3});
for(const n of process.argv.slice(2)){await p.goto('file:///home/user/Hazri/design/html/'+n+'.light.html');await p.waitForTimeout(800);await p.screenshot({path:'screens/'+n+'.png'});}
await b.close();})();
