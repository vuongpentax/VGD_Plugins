'use strict';
// Trình sửa / ghi chú ảnh: chuột phải vào ô ảnh → "Sửa / ghi chú ảnh…". Vẽ lên canvas HTML5 ngay trong cửa sổ BIM.
// Ruby gửi ảnh hiện có dạng data URL (sự kiện image_edit_data); lưu thì gộp ghi chú vào ảnh (cỡ gốc) rồi ghi đè bằng lệnh image_set có sẵn.
// Dùng các hàm chung của app.js / images.js (node, button, call, message, workSettings, PNG_SAFE_CHARS) vào lúc gọi.
const EDITOR_TOOLS=[['pen','✎ Bút'],['arrow','➚ Mũi tên'],['rect','▭ Khung'],['ellipse','◯ Tròn'],['text','T Chữ']];
const EDITOR_COLORS=['#e53935','#fdd835','#43a047','#1e88e5','#000000','#ffffff'];
let imageEditor=null;
// Nét vẽ theo cỡ ảnh gốc: ảnh lớn thì nét dày tương ứng để nhìn rõ khi thu nhỏ trong bảng.
const editorUnit=canvas=>Math.max(1,Math.max(canvas.width,canvas.height)/500);
function drawShape(ctx,s,unit){
  ctx.save();ctx.strokeStyle=ctx.fillStyle=s.color;ctx.lineWidth=s.size*unit;ctx.lineCap=ctx.lineJoin='round';
  if(s.type==='pen'){ctx.beginPath();s.points.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));if(s.points.length===1)ctx.lineTo(s.points[0][0]+0.01,s.points[0][1]);ctx.stroke();}
  else if(s.type==='rect')ctx.strokeRect(s.x1,s.y1,s.x2-s.x1,s.y2-s.y1);
  else if(s.type==='ellipse'){ctx.beginPath();ctx.ellipse((s.x1+s.x2)/2,(s.y1+s.y2)/2,Math.abs(s.x2-s.x1)/2,Math.abs(s.y2-s.y1)/2,0,0,Math.PI*2);ctx.stroke();}
  else if(s.type==='arrow'){
    const a=Math.atan2(s.y2-s.y1,s.x2-s.x1),head=Math.max(10,s.size*unit*4);
    ctx.beginPath();ctx.moveTo(s.x1,s.y1);ctx.lineTo(s.x2,s.y2);ctx.stroke();
    ctx.beginPath();ctx.moveTo(s.x2,s.y2);ctx.lineTo(s.x2-head*Math.cos(a-0.45),s.y2-head*Math.sin(a-0.45));ctx.lineTo(s.x2-head*Math.cos(a+0.45),s.y2-head*Math.sin(a+0.45));ctx.closePath();ctx.fill();
  }
  else if(s.type==='text'){
    const px=Math.round((10+s.size*4)*unit);ctx.font=`bold ${px}px sans-serif`;ctx.textBaseline='top';
    s.text.split('\n').forEach((line,i)=>{ // viền trắng hoặc đen đối nghịch để chữ đọc được trên mọi nền
      ctx.lineWidth=Math.max(2,px/6);ctx.strokeStyle=s.color==='#ffffff'||s.color==='#fdd835'?'#000':'#fff';ctx.strokeText(line,s.x1,s.y1+i*px*1.2);ctx.fillText(line,s.x1,s.y1+i*px*1.2);
    });
  }
  ctx.restore();
}
function editorRender(ed,extra){
  const ctx=ed.canvas.getContext('2d'),unit=editorUnit(ed.canvas);
  ctx.clearRect(0,0,ed.canvas.width,ed.canvas.height);ctx.drawImage(ed.bg,0,0);
  ed.shapes.concat(extra?[extra]:[]).forEach(s=>drawShape(ctx,s,unit));
}
function editorPoint(ed,e){const r=ed.canvas.getBoundingClientRect();return [(e.clientX-r.left)*ed.canvas.width/r.width,(e.clientY-r.top)*ed.canvas.height/r.height];}
function openImageEditor(data){
  closeImageEditor();
  const bg=new Image();
  bg.onerror=()=>message('Không đọc được ảnh để ghi chú.',true);
  bg.onload=()=>buildImageEditor(data,bg);
  bg.src=data.url;
}
function buildImageEditor(data,bg){
  const canvas=node('canvas');canvas.width=bg.naturalWidth;canvas.height=bg.naturalHeight;
  const ed=imageEditor={pid:data.pid,kind:data.kind,bg,canvas,shapes:[],redo:[],tool:'pen',color:EDITOR_COLORS[0],size:3,drag:null,textBox:null};
  const root=node('div',undefined,'ied');root.setAttribute('role','dialog');root.setAttribute('aria-label','Sửa / ghi chú ảnh');
  const bar=node('div',undefined,'ied-bar'),toolButtons={};
  EDITOR_TOOLS.forEach(([key,label])=>{const b=button(label,()=>{commitEditorText(ed);ed.tool=key;EDITOR_TOOLS.forEach(([k])=>toolButtons[k].classList.toggle('on',k===key));});b.type='button';toolButtons[key]=b;bar.append(b);});
  toolButtons.pen.classList.add('on');
  const color=node('input');color.type='color';color.value=ed.color;color.title='Màu nét';color.oninput=()=>{ed.color=color.value;};
  const swatches=EDITOR_COLORS.map(c=>{const b=button('',()=>{ed.color=c;color.value=c;});b.style.cssText=`background:${c};width:22px;min-height:0;height:22px;padding:0;`;b.title=c;b.type='button';return b;});
  const size=node('input');size.type='range';size.min='1';size.max='10';size.value=String(ed.size);size.title='Độ dày nét / cỡ chữ';size.oninput=()=>{ed.size=Number(size.value);};
  const undo=button('↶ Hoàn tác',()=>{commitEditorText(ed);if(ed.shapes.length){ed.redo.push(ed.shapes.pop());editorRender(ed);}});
  const redo=button('↷ Làm lại',()=>{commitEditorText(ed);if(ed.redo.length){ed.shapes.push(ed.redo.pop());editorRender(ed);}});
  const clear=button('Xóa hết ghi chú',()=>{commitEditorText(ed);ed.shapes=[];ed.redo=[];editorRender(ed);});
  const save=button('Lưu (ghi đè ảnh)',()=>saveImageEditor(ed),'primary');
  const cancel=button('Hủy',()=>closeImageEditor());
  [undo,redo,clear,save,cancel].forEach(b=>{b.type='button';});
  bar.append(color,...swatches,size,undo,redo,clear,save,cancel);
  const stage=node('div',undefined,'ied-stage');stage.append(canvas);ed.stage=stage;
  root.append(bar,stage);document.body.append(root);ed.root=root;
  editorRender(ed);
  canvas.onpointerdown=e=>{
    if(e.button!==0)return;
    if(ed.tool==='text'){startEditorText(ed,e);return;}
    commitEditorText(ed);canvas.setPointerCapture(e.pointerId);
    const [x,y]=editorPoint(ed,e);
    ed.drag=ed.tool==='pen'?{type:'pen',color:ed.color,size:ed.size,points:[[x,y]]}:{type:ed.tool,color:ed.color,size:ed.size,x1:x,y1:y,x2:x,y2:y};
  };
  canvas.onpointermove=e=>{
    if(!ed.drag)return;const [x,y]=editorPoint(ed,e);
    if(ed.drag.type==='pen')ed.drag.points.push([x,y]);else{ed.drag.x2=x;ed.drag.y2=y;}
    editorRender(ed,ed.drag);
  };
  canvas.onpointerup=()=>{if(!ed.drag)return;ed.shapes.push(ed.drag);ed.redo=[];ed.drag=null;editorRender(ed);};
  ed.onKey=e=>{
    if(e.key==='Escape'){e.preventDefault();ed.textBox?(ed.textBox.remove(),ed.textBox=null):closeImageEditor();}
    else if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='z'&&!ed.textBox){e.preventDefault();undo.click();}
  };
  document.addEventListener('keydown',ed.onKey,true);
}
// Ô chữ: bấm vào ảnh hiện ô nhập tại đó; Enter hoặc bấm chỗ khác thì đặt chữ vào ảnh (Shift+Enter xuống dòng), Esc bỏ.
function startEditorText(ed,e){
  commitEditorText(ed);
  const r=ed.canvas.getBoundingClientRect(),sr=ed.stage.getBoundingClientRect();
  const box=node('textarea',undefined,'ied-text');box.rows=1;box.style.left=(e.clientX-sr.left)+'px';box.style.top=(e.clientY-sr.top)+'px';box.style.color=ed.color;
  box.dataset.x=String((e.clientX-r.left)*ed.canvas.width/r.width);box.dataset.y=String((e.clientY-r.top)*ed.canvas.height/r.height);
  box.onkeydown=k=>{if(k.key==='Enter'&&!k.shiftKey){k.preventDefault();commitEditorText(ed);}k.stopPropagation();};
  ed.stage.append(box);ed.textBox=box;setTimeout(()=>box.focus(),0);e.preventDefault();
}
function commitEditorText(ed){
  const box=ed.textBox;if(!box)return;ed.textBox=null;
  const text=box.value.trim();box.remove();
  if(text){ed.shapes.push({type:'text',color:ed.color,size:ed.size,x1:Number(box.dataset.x),y1:Number(box.dataset.y),text:text.slice(0,500)});ed.redo=[];editorRender(ed);}
}
function closeImageEditor(){
  if(!imageEditor)return;
  document.removeEventListener('keydown',imageEditor.onKey,true);imageEditor.root.remove();imageEditor=null;
}
// Gộp ghi chú vào ảnh ở cỡ gốc; quá lớn so với giới hạn của Ruby (~8 MB) thì thu nhỏ dần như khi dán ảnh.
function saveImageEditor(ed){
  commitEditorText(ed);
  if(!ed.shapes.length){message('Chưa có ghi chú nào để lưu.',true);return;}
  let scale=1,url=ed.canvas.toDataURL('image/png');
  while(url.length>PNG_SAFE_CHARS&&scale>0.2){
    scale*=0.8;const out=node('canvas');out.width=Math.max(1,Math.round(ed.canvas.width*scale));out.height=Math.max(1,Math.round(ed.canvas.height*scale));
    out.getContext('2d').drawImage(ed.canvas,0,0,out.width,out.height);url=out.toDataURL('image/png');
  }
  if(url.length>PNG_SAFE_CHARS){message('Ảnh quá lớn để lưu.',true);return;}
  const payload={pid:ed.pid,full:url.split(',')[1]};if(ed.kind!=='full')payload.kind=ed.kind;
  if(ed.kind==='full')imagesState.target=ed.pid;
  call('image_set',JSON.stringify(payload));
  closeImageEditor();
}
