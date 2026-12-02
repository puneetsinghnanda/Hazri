const {chromium}=require('playwright');const fs=require('fs');const {spawn}=require('child_process');
(async()=>{const tl=JSON.parse(fs.readFileSync('web/timeline.json'));
const b=await chromium.launch({args:['--allow-file-access-from-files']});const p=await b.newPage({viewport:{width:1080,height:1920},deviceScaleFactor:1});
await p.goto('file://'+process.cwd()+'/web/video.html');await p.evaluate(tl=>init(tl),tl);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);
const only=process.argv[2];
if(only){for(const t of only.split(',').map(Number)){await p.evaluate(t=>render(t),t);await p.screenshot({path:`still_${t}.png`});}await b.close();return;}
const fps=30,N=Math.ceil(tl.end*fps);
const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','image2pipe','-framerate',''+fps,'-c:v','png','-i','-','-c:v','libx264','-preset','medium','-crf','17','-pix_fmt','yuv420p','video_silent.mp4']);
for(let i=0;i<N;i++){await p.evaluate(t=>render(t),i/fps);const buf=await p.screenshot({type:'png'});if(!ff.stdin.write(buf))await new Promise(r=>ff.stdin.once('drain',r));if(i%300==0)console.log(i,'/',N);}
ff.stdin.end();await new Promise(r=>ff.on('close',r));await b.close();})();
