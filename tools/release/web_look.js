// Plays the start of an attempt in Chromium from build/web and leaves pictures at /tmp/web_1.png to web_5.png. Needs Playwright.
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const dir=path.join(__dirname,'../../build/web'),ty={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
const s=http.createServer((q,r)=>{const f=path.join(dir,q.url==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'Content-Type':ty[path.extname(f)]||'application/octet-stream'});fs.createReadStream(f).pipe(r)}).listen(0,async()=>{
 const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required']});
 const p=await b.newPage({viewport:{width:960,height:540}});const log=[];
 p.on('console',m=>log.push(m.type()+': '+m.text().slice(0,300)));p.on('pageerror',e=>log.push('PAGEERR '+e.message.slice(0,300)));
 const t=Date.now();const shot=async n=>{await p.screenshot({path:'/tmp/web_'+n+'.png',timeout:25000}).catch(e=>log.push('shot '+e.message.slice(0,80)));log.push(n+' at '+(Date.now()-t))};
 await p.goto('http://127.0.0.1:'+s.address().port+'/');
 const K=Number(process.env.K||0.75),w=m=>p.waitForTimeout(m),click=async(x,y,m)=>{await p.mouse.move(x*K,y*K);await p.mouse.click(x*K,y*K);await w(m)};
 const drag=async(x,y,X,Y)=>{await p.mouse.move(x*K,y*K);await w(300);await p.mouse.down();await w(300);await p.mouse.move((x+X)/2*K,(y+Y)/2*K);await w(300);await p.mouse.move(X*K,Y*K);await w(500);await p.mouse.up();await w(700)};
 await w(9000);await shot('1');await click(734,347,12000);await click(726,352,2500);await shot('2');await w(11000);      // New run, then the generator's button
 await drag(200,445,640,400);await drag(200,530,520,470);await w(5000);await shot('3');
 await click(1128,660,6000);await shot('4');await w(8000);await shot('5');
 console.log([...new Set(log)].slice(0,40).join('\n'));await b.close();s.close();process.exit(0)});
