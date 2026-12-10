// Quay bản dọc 1080×1920 (cho story) kèm âm thanh hiệu ứng (click, chuột di chuyển, zoom).
// Dùng: node tools/video-huong-dan/render_vertical.js <file.html> <ra.mp4> [fps]
// Cắt gần vào cửa sổ plugin (#center), chú thích đưa xuống dưới, chữ lớn. Âm thanh tự tổng hợp bằng sound_fx.py (không dùng file ngoài).
const {chromium}=require('playwright'),{execFileSync}=require('child_process'),fs=require('fs'),os=require('os'),path=require('path'),http=require('http');
const TYPES={'.html':'text/html;charset=utf-8','.js':'application/javascript','.css':'text/css','.svg':'image/svg+xml','.woff2':'font/woff2','.json':'application/json','.png':'image/png'};
const repo=path.resolve(__dirname,'..','..');
function serve(){return new Promise(res=>{const s=http.createServer((q,r)=>{const f=path.join(repo,decodeURIComponent(q.url.split('?')[0]));if(!f.startsWith(repo)){r.writeHead(403);return r.end()}
 fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'Content-Type':TYPES[path.extname(f)]||'application/octet-stream'});r.end(d)})}).listen(0,'127.0.0.1',()=>res(s))})}
(async()=>{
 const [html,out,fpsArg]=process.argv.slice(2),fps=+(fpsArg||30);
 const srv=await serve(),url=`http://127.0.0.1:${srv.address().port}/${path.relative(repo,path.resolve(html)).split(path.sep).join('/')}`;
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'vgd-vframes-'));
 const b=await chromium.launch(),p=await b.newPage({viewport:{width:1080,height:1920},deviceScaleFactor:1,colorScheme:'dark'});
 p.on('pageerror',e=>{console.error('Lỗi trang:',e.message);process.exitCode=1});
 await p.goto(url);await p.waitForFunction('window.__ready===true',null,{timeout:30000});await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);
 // Dàn lại khung ngang 1280×720 thành khung dọc: phóng cửa sổ plugin vừa chiều rộng, chú thích xuống dưới, chữ lớn.
 await p.evaluate(()=>{
  const c=document.getElementById('center').getBoundingClientRect(),pad=14,W=c.width+2*pad,H=c.height+2*pad,k=Math.min(1080/W,1000/H),tx=540-k*(c.x+c.width/2),ty=210-k*(c.y-pad);
  const st=document.createElement('style');
  st.textContent=`html,body{margin:0;width:1080px;height:1920px;overflow:hidden;background:radial-gradient(ellipse at 30% 10%,#1d1b19,#0b0b0b 70%)!important}
   #stage{position:absolute!important;left:0;top:0;width:1280px!important;height:720px!important;background:none!important;transform-origin:0 0;transform:translate(${tx}px,${ty}px) scale(${k})}
   .cap{position:fixed!important;left:540px!important;top:1290px!important;bottom:auto!important;max-width:940px!important;white-space:normal!important;font-size:40px!important;padding:24px 30px!important;border-radius:16px!important;flex-wrap:wrap;justify-content:center;text-align:center;line-height:1.3;font-family:M,sans-serif!important}
   .cap span{font-size:24px!important;padding:5px 16px!important}`;
  document.head.append(st);
  // chú thích nằm ngoài khung stage (đã phóng to) để không bị cắt và chữ luôn đủ lớn
  document.querySelectorAll('.cap').forEach(el=>document.body.append(el));
 });
 const n=Math.round(await p.evaluate(()=>DUR)*fps),ev=[];if(process.env.ONLY){const t=+process.env.ONLY;await p.evaluate(t=>render(t),t);await p.screenshot({path:"/tmp/v_"+t+".png"});await b.close();srv.close();return}
 for(let i=0;i<n;i++){
  await p.evaluate(t=>render(t),i/fps);
  ev.push(await p.evaluate(()=>{const cu=document.getElementById('cur'),w=document.getElementById('world'),m=/translate\(([-\d.e]+)px,\s*([-\d.e]+)px\)\s*scale\(([-\d.e]+)\)/.exec(cu.style.transform||'')||[],mw=/scale\(([-\d.e]+)\)/.exec(w.style.transform||'');
   return{x:+m[1]||0,y:+m[2]||0,press:m?1-(+m[3]||1):0,op:+cu.style.opacity||0,zoom:mw?+mw[1]:1}}));
  await p.screenshot({path:`${dir}/f_${String(i).padStart(4,'0')}.png`});
 }
 await b.close();srv.close();
 fs.writeFileSync(path.join(dir,'events.json'),JSON.stringify({fps,frames:ev}));
 const wav=path.join(dir,'fx.wav');
 execFileSync('python3',[path.join(__dirname,'sound_fx.py'),path.join(dir,'events.json'),wav]);
 execFileSync('ffmpeg',['-y','-loglevel','error','-framerate',String(fps),'-i',`${dir}/f_%04d.png`,'-i',wav,'-c:v','libx264','-pix_fmt','yuv420p','-crf','18','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',out]);
 fs.rmSync(dir,{recursive:true});console.log('xong',out,n,'khung');
})();
