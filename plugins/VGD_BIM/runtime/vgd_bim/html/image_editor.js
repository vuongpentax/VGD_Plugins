'use strict';
// Trình sửa / ghi chú ảnh: chuột phải vào ô ảnh → "Sửa / ghi chú ảnh…". Vẽ lên canvas HTML5 ngay trong cửa sổ BIM.
// Ruby gửi ảnh hiện có dạng data URL (sự kiện image_edit_data); lưu thì gộp ghi chú vào ảnh (cỡ gốc) rồi ghi đè bằng lệnh image_set có sẵn.
// Mỗi ghi chú là một đối tượng trong ed.shapes (vẽ lại từ đầu mỗi lần) nên chọn, dời, đổi cỡ, đổi màu, xóa từng cái được; lịch sử là bản chụp của cả danh sách.
// Dùng các hàm chung của app.js / images.js (node, button, call, message, PNG_SAFE_CHARS) vào lúc gọi.
// Thanh công cụ gọn: hàng 1 chỉ có biểu tượng (tên hiện khi rê chuột) + thao tác; hàng 2 là tùy chọn của công cụ (màu, độ dày, kiểu nét).
const EDITOR_TOOLS=[['select','⌖','Chọn: bấm ghi chú để dời, đổi cỡ, đổi màu, xóa'],['pen','✎','Bút vẽ tay'],['line','╱','Đường thẳng'],['arrow','➚','Mũi tên'],['rect','▭','Khung chữ nhật'],['ellipse','◯','Hình tròn'],['highlight','▮','Tô sáng'],['text','T','Chữ'],['step','①','Số bước (tự tăng)'],['blur','▦','Làm mờ (che thông tin)']];
// Kiểu nét: mẫu gạch / hở tính theo bề dày nét; svg là mẫu xem trước trong danh sách chọn.
const EDITOR_DASHES=[['solid','Liền',[],''],['dash','Nét đứt',[3,3],'6 4'],['dot','Chấm',[0.1,2.5],'1 4'],['dashdot','Gạch-chấm',[3,2.5,0.1,2.5],'8 4 1 4'],['dashdotdot','Gạch-chấm-chấm',[3,2.5,0.1,2.5,0.1,2.5],'8 4 1 4 1 4']];
const EDITOR_DASH_TOOLS=new Set(['pen','line','arrow','rect','ellipse']); // loại ghi chú có nét viền; tô sáng, làm mờ, chữ, số bước thì không
const EDITOR_COLORS=['#e53935','#fdd835','#43a047','#1e88e5','#000000','#ffffff'];
const EDITOR_BOX=new Set(['rect','ellipse','highlight','blur']);   // kéo từ góc này sang góc kia, có 4 góc để đổi cỡ
const EDITOR_LINE=new Set(['line','arrow']);                       // hai đầu để đổi
let imageEditor=null;
// Nét vẽ theo cỡ ảnh gốc: ảnh lớn thì nét dày tương ứng để nhìn rõ khi thu nhỏ trong bảng.
const editorUnit=canvas=>Math.max(1,Math.max(canvas.width,canvas.height)/500);
const editorLight=color=>color==='#ffffff'||color==='#fdd835';
function drawShape(ctx,s,unit){
  ctx.save();ctx.strokeStyle=ctx.fillStyle=s.color;ctx.lineWidth=s.size*unit;ctx.lineCap=ctx.lineJoin='round';
  const dash=EDITOR_DASH_TOOLS.has(s.type)&&EDITOR_DASHES.find(d=>d[0]===s.dash);if(dash&&dash[2].length)ctx.setLineDash(dash[2].map(k=>k*ctx.lineWidth));
  if(s.type==='pen'){ctx.beginPath();s.points.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));if(s.points.length===1)ctx.lineTo(s.points[0][0]+0.01,s.points[0][1]);ctx.stroke();}
  else if(s.type==='line'){ctx.beginPath();ctx.moveTo(s.x1,s.y1);ctx.lineTo(s.x2,s.y2);ctx.stroke();}
  else if(s.type==='rect')ctx.strokeRect(s.x1,s.y1,s.x2-s.x1,s.y2-s.y1);
  else if(s.type==='ellipse'){ctx.beginPath();ctx.ellipse((s.x1+s.x2)/2,(s.y1+s.y2)/2,Math.abs(s.x2-s.x1)/2,Math.abs(s.y2-s.y1)/2,0,0,Math.PI*2);ctx.stroke();}
  else if(s.type==='highlight'){ctx.globalAlpha=0.35;ctx.fillRect(s.x1,s.y1,s.x2-s.x1,s.y2-s.y1);}
  else if(s.type==='blur'){ // làm mờ kiểu mosaic vùng chữ nhật: lấy chính ảnh đang vẽ (nền + ghi chú bên dưới), thu nhỏ rồi phóng lại không làm mịn
    const x=Math.max(0,Math.min(s.x1,s.x2)),y=Math.max(0,Math.min(s.y1,s.y2)),w=Math.min(ctx.canvas.width-x,Math.abs(s.x2-s.x1)),h=Math.min(ctx.canvas.height-y,Math.abs(s.y2-s.y1));
    if(w>=1&&h>=1){
      const cell=Math.max(4,Math.round(s.size*unit*2.5)),tmp=document.createElement('canvas');tmp.width=Math.max(1,Math.round(w/cell));tmp.height=Math.max(1,Math.round(h/cell));
      tmp.getContext('2d').drawImage(ctx.canvas,x,y,w,h,0,0,tmp.width,tmp.height);
      ctx.imageSmoothingEnabled=false;ctx.drawImage(tmp,0,0,tmp.width,tmp.height,x,y,w,h);
    }
  }
  else if(s.type==='arrow'){
    const a=Math.atan2(s.y2-s.y1,s.x2-s.x1),head=Math.max(10,s.size*unit*4);
    ctx.beginPath();ctx.moveTo(s.x1,s.y1);ctx.lineTo(s.x2,s.y2);ctx.stroke();ctx.setLineDash([]);
    ctx.beginPath();ctx.moveTo(s.x2,s.y2);ctx.lineTo(s.x2-head*Math.cos(a-0.45),s.y2-head*Math.sin(a-0.45));ctx.lineTo(s.x2-head*Math.cos(a+0.45),s.y2-head*Math.sin(a+0.45));ctx.closePath();ctx.fill();
  }
  else if(s.type==='step'){
    const r=stepRadius(s,unit);ctx.beginPath();ctx.arc(s.x1,s.y1,r,0,Math.PI*2);ctx.fill();
    ctx.fillStyle=editorLight(s.color)?'#000000':'#ffffff';ctx.font=`bold ${Math.round(r*1.15)}px sans-serif`;ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(String(s.n||1),s.x1,s.y1+r*0.06);
  }
  else if(s.type==='text'){
    const px=textPx(s,unit);ctx.font=`bold ${px}px sans-serif`;ctx.textBaseline='top';
    s.text.split('\n').forEach((line,i)=>{ // viền trắng hoặc đen đối nghịch để chữ đọc được trên mọi nền
      ctx.lineWidth=Math.max(2,px/6);ctx.strokeStyle=editorLight(s.color)?'#000':'#fff';ctx.strokeText(line,s.x1,s.y1+i*px*1.2);ctx.fillText(line,s.x1,s.y1+i*px*1.2);
    });
  }
  ctx.restore();
}
const stepRadius=(s,unit)=>(8+s.size*2)*unit;
const textPx=(s,unit)=>Math.round((10+s.size*4)*unit);
// Khung bao của ghi chú (tọa độ ảnh) để chọn và vẽ khung chọn.
function shapeBounds(ctx,s,unit){
  if(s.type==='pen'){const xs=s.points.map(p=>p[0]),ys=s.points.map(p=>p[1]);return [Math.min(...xs),Math.min(...ys),Math.max(...xs),Math.max(...ys)];}
  if(s.type==='step'){const r=stepRadius(s,unit);return [s.x1-r,s.y1-r,s.x1+r,s.y1+r];}
  if(s.type==='text'){const px=textPx(s,unit),lines=s.text.split('\n');ctx.save();ctx.font=`bold ${px}px sans-serif`;const w=Math.max(...lines.map(l=>ctx.measureText(l).width));ctx.restore();return [s.x1,s.y1,s.x1+w,s.y1+lines.length*px*1.2];}
  return [Math.min(s.x1,s.x2),Math.min(s.y1,s.y2),Math.max(s.x1,s.x2),Math.max(s.y1,s.y2)];
}
function distToSegment(px,py,x1,y1,x2,y2){
  const dx=x2-x1,dy=y2-y1,len=dx*dx+dy*dy,t=len?Math.max(0,Math.min(1,((px-x1)*dx+(py-y1)*dy)/len)):0;
  return Math.hypot(px-(x1+t*dx),py-(y1+t*dy));
}
function shapeHit(ctx,s,x,y,tol,unit){
  const [l,t,r,b]=shapeBounds(ctx,s,unit),inside=x>=l-tol&&x<=r+tol&&y>=t-tol&&y<=b+tol;
  if(!inside)return false;
  if(s.type==='pen'){const p=s.points;if(p.length===1)return Math.hypot(x-p[0][0],y-p[0][1])<=tol+s.size*unit;for(let i=1;i<p.length;i++)if(distToSegment(x,y,p[i-1][0],p[i-1][1],p[i][0],p[i][1])<=tol+s.size*unit/2)return true;return false;}
  if(EDITOR_LINE.has(s.type))return distToSegment(x,y,s.x1,s.y1,s.x2,s.y2)<=tol+s.size*unit/2;
  if(s.type==='rect'){const e=tol+s.size*unit/2;return x<=l+e||x>=r-e||y<=t+e||y>=b-e;} // khung rỗng: chọn ở cạnh
  return true;
}
function shapeMove(s,dx,dy){
  if(s.type==='pen')s.points=s.points.map(([x,y])=>[x+dx,y+dy]);
  else{s.x1+=dx;s.y1+=dy;if(s.x2!==undefined){s.x2+=dx;s.y2+=dy;}}
}
// Điểm kéo đổi cỡ: hai đầu của đường / mũi tên, bốn góc của khung / tròn / tô sáng / làm mờ.
function shapeHandles(s){
  if(EDITOR_LINE.has(s.type))return [['p1',s.x1,s.y1],['p2',s.x2,s.y2]];
  if(EDITOR_BOX.has(s.type))return [['a',s.x1,s.y1],['b',s.x2,s.y1],['c',s.x1,s.y2],['d',s.x2,s.y2]];
  return [];
}
function shapeResize(s,handle,x,y){
  if(handle==='p1'||handle==='a'||handle==='c')s.x1=x;else s.x2=x;
  if(handle==='p1'||handle==='a'||handle==='b')s.y1=y;else s.y2=y;
}
function editorRender(ed,extra){
  if(ed.refreshOptions)ed.refreshOptions();
  const ctx=ed.canvas.getContext('2d'),unit=editorUnit(ed.canvas);
  ctx.clearRect(0,0,ed.canvas.width,ed.canvas.height);ctx.drawImage(ed.bg,0,0);
  let step=0;
  ed.shapes.concat(extra?[extra]:[]).forEach(s=>{if(s.type==='step')s.n=++step;drawShape(ctx,s,unit);});
  const sel=ed.shapes[ed.selected];
  if(sel&&!ed.hideSelection){ // khung chọn chỉ vẽ trên màn hình, không bao giờ vào ảnh lưu
    const [l,t,r,b]=shapeBounds(ctx,sel,unit),k=ed.canvas.width/Math.max(1,ed.canvas.getBoundingClientRect().width),pad=4*k;
    ctx.save();ctx.strokeStyle='#1e88e5';ctx.lineWidth=1.5*k;ctx.setLineDash([6*k,4*k]);ctx.strokeRect(l-pad,t-pad,r-l+2*pad,b-t+2*pad);ctx.setLineDash([]);
    ctx.fillStyle='#ffffff';shapeHandles(sel).forEach(([,hx,hy])=>{ctx.beginPath();ctx.rect(hx-4*k,hy-4*k,8*k,8*k);ctx.fill();ctx.stroke();});
    ctx.restore();
  }
}
function editorPoint(ed,e){const r=ed.canvas.getBoundingClientRect();return [(e.clientX-r.left)*ed.canvas.width/r.width,(e.clientY-r.top)*ed.canvas.height/r.height];}
// Lịch sử: bản chụp danh sách ghi chú trước mỗi thay đổi (Hoàn tác / Làm lại đi qua đúng các bản chụp này).
const editorClone=shapes=>JSON.parse(JSON.stringify(shapes));
function editorRemember(ed){ed.past.push(editorClone(ed.shapes));ed.future=[];if(ed.past.length>100)ed.past.shift();}
function editorRestore(ed,from,to){
  commitEditorText(ed);if(!from.length)return;
  to.push(editorClone(ed.shapes));ed.shapes=from.pop();ed.selected=ed.selected!=null&&ed.selected<ed.shapes.length?ed.selected:null;editorRender(ed);
}
function openImageEditor(data){
  closeImageEditor();
  const bg=new Image();
  bg.onerror=()=>message('Không đọc được ảnh để ghi chú.',true);
  bg.onload=()=>buildImageEditor(data,bg);
  bg.src=data.url;
}
function buildImageEditor(data,bg){
  const canvas=node('canvas');canvas.width=bg.naturalWidth;canvas.height=bg.naturalHeight;
  const ed=imageEditor={pid:data.pid,kind:data.kind,bg,canvas,shapes:[],past:[],future:[],selected:null,tool:'pen',color:EDITOR_COLORS[0],size:3,dash:'solid',drag:null,textBox:null};
  const root=node('div',undefined,'ied');root.setAttribute('role','dialog');root.setAttribute('aria-label','Sửa / ghi chú ảnh');
  const bar=node('div',undefined,'ied-bar'),toolRow=node('div',undefined,'ied-row'),optRow=node('div',undefined,'ied-row ied-opts'),toolButtons={};
  const setTool=key=>{commitEditorText(ed);ed.tool=key;if(key!=='select')ed.selected=null;EDITOR_TOOLS.forEach(([k])=>toolButtons[k].classList.toggle('on',k===key));canvas.style.cursor=key==='select'?'default':'crosshair';editorRender(ed);};
  EDITOR_TOOLS.forEach(([key,glyph,title])=>{const b=button(glyph,()=>setTool(key),'ied-tool');b.type='button';b.title=title;b.setAttribute('aria-label',title);b.dataset.tool=key;toolButtons[key]=b;toolRow.append(b);});
  toolButtons.pen.classList.add('on');
  // Đổi màu / độ dày / kiểu nét khi đang chọn một ghi chú thì áp cho ghi chú đó (một bước hoàn tác cho mỗi lần đổi); không chọn gì thì áp cho nét vẽ tiếp theo.
  const applyToSelected=change=>{const s=ed.shapes[ed.selected];if(!s)return;editorRemember(ed);change(s);editorRender(ed);};
  const color=node('input');color.type='color';color.value=ed.color;color.title='Màu nét';
  const setColor=c=>{ed.color=c;color.value=c;applyToSelected(s=>{s.color=c;});};
  color.onchange=()=>setColor(color.value);
  const swatches=EDITOR_COLORS.map(c=>{const b=button('',()=>setColor(c));b.style.cssText=`background:${c};width:22px;min-height:0;height:22px;padding:0;`;b.title=c;b.type='button';return b;});
  const size=node('input');size.type='range';size.min='1';size.max='10';size.value=String(ed.size);size.title='Độ dày nét / cỡ chữ';
  size.oninput=()=>{ed.size=Number(size.value);const s=ed.shapes[ed.selected];if(s){if(!size._remembered){editorRemember(ed);size._remembered=true;}s.size=ed.size;editorRender(ed);}};
  size.onchange=()=>{size._remembered=false;};
  // Kiểu nét: danh sách chọn có xem trước từng kiểu (select thường không vẽ được nét mẫu).
  const dashWrap=node('div',undefined,'ied-dash'),dashList=node('div',undefined,'ied-dash-list');dashList.hidden=true;
  const dashSample=(d,wide)=>{const svg=document.createElementNS('http://www.w3.org/2000/svg','svg');svg.setAttribute('width',wide?'64':'48');svg.setAttribute('height','10');svg.setAttribute('aria-hidden','true');const l=document.createElementNS('http://www.w3.org/2000/svg','line');l.setAttribute('x1','1');l.setAttribute('x2',wide?'63':'47');l.setAttribute('y1','5');l.setAttribute('y2','5');l.setAttribute('stroke','currentColor');l.setAttribute('stroke-width','2');if(d[3])l.setAttribute('stroke-dasharray',d[3]);svg.append(l);return svg;};
  const dashBtn=button('',()=>{dashList.hidden=!dashList.hidden;},'ied-dash-btn');dashBtn.type='button';dashBtn.title='Kiểu nét';dashBtn.setAttribute('aria-haspopup','listbox');
  const showDash=()=>{const d=EDITOR_DASHES.find(x=>x[0]===ed.dash)||EDITOR_DASHES[0];dashBtn.replaceChildren(dashSample(d,false));dashBtn.title='Kiểu nét: '+d[1];};
  EDITOR_DASHES.forEach(d=>{const o=button('',()=>{ed.dash=d[0];dashList.hidden=true;showDash();applyToSelected(s=>{s.dash=d[0];});},'ied-dash-opt');o.type='button';o.dataset.dash=d[0];o.title=d[1];o.setAttribute('aria-label',d[1]);o.append(dashSample(d,true));dashList.append(o);});
  showDash();dashWrap.append(dashBtn,dashList);
  ed.onOutside=e=>{if(!dashWrap.contains(e.target))dashList.hidden=true;};
  document.addEventListener('pointerdown',ed.onOutside,true);
  // Chỉ hiện kiểu nét khi công cụ (hoặc ghi chú đang chọn) có nét viền, để thanh tùy chọn không thừa nút.
  ed.refreshOptions=()=>{const s=ed.shapes[ed.selected],type=ed.tool==='select'?(s&&s.type):ed.tool;dashWrap.hidden=!EDITOR_DASH_TOOLS.has(type);size.hidden=type==='blur'||(ed.tool==='select'&&!s);};
  const undo=button('↶',()=>editorRestore(ed,ed.past,ed.future),'ied-tool');undo.title='Hoàn tác (Ctrl+Z)';
  const redo=button('↷',()=>editorRestore(ed,ed.future,ed.past),'ied-tool');redo.title='Làm lại (Ctrl+Y)';
  const del=button('⌫',()=>deleteSelected(ed),'ied-tool');del.title='Xóa ghi chú đang chọn (Delete)';
  const clear=button('🗑',()=>{commitEditorText(ed);if(ed.shapes.length){editorRemember(ed);ed.shapes=[];ed.selected=null;editorRender(ed);}},'ied-tool');clear.title='Xóa hết ghi chú';
  const save=button('Lưu (ghi đè ảnh)',()=>saveImageEditor(ed),'primary');
  const cancel=button('Hủy',()=>closeImageEditor());
  [undo,redo,del,clear,save,cancel].forEach(b=>{b.type='button';});
  undo.dataset.act='undo';redo.dataset.act='redo';del.dataset.act='delete';clear.dataset.act='clear';
  toolRow.append(node('span',undefined,'ied-sep'),undo,redo,del,clear,node('span',undefined,'ied-grow'),save,cancel);
  optRow.append(color,...swatches,size,dashWrap);
  bar.append(toolRow,optRow);
  const stage=node('div',undefined,'ied-stage');stage.append(canvas);ed.stage=stage;
  root.append(bar,stage);document.body.append(root);ed.root=root;
  editorRender(ed);
  canvas.onpointerdown=e=>{
    if(e.button!==0)return;
    const [x,y]=editorPoint(ed,e),k=canvas.width/canvas.getBoundingClientRect().width,tol=8*k,unit=editorUnit(canvas),ctx=canvas.getContext('2d');
    if(ed.tool==='text'){startEditorText(ed,e);return;}
    commitEditorText(ed);canvas.setPointerCapture(e.pointerId);
    if(ed.tool==='select'){
      const sel=ed.shapes[ed.selected];
      const grip=sel&&shapeHandles(sel).find(([,hx,hy])=>Math.hypot(x-hx,y-hy)<=tol*1.3);
      if(grip){editorRemember(ed);ed.drag={mode:'resize',handle:grip[0],shape:sel};return;}
      let hit=null;for(let i=ed.shapes.length-1;i>=0;i--)if(shapeHit(ctx,ed.shapes[i],x,y,tol,unit)){hit=i;break;}
      ed.selected=hit;
      if(hit!==null){const s=ed.shapes[hit];ed.color=s.color;color.value=s.color;ed.size=s.size;size.value=String(s.size);ed.dash=s.dash||'solid';showDash();editorRemember(ed);ed.drag={mode:'move',shape:s,x,y,moved:false};}
      editorRender(ed);return;
    }
    ed.selected=null;
    if(ed.tool==='step'){editorRemember(ed);ed.shapes.push({type:'step',color:ed.color,size:ed.size,x1:x,y1:y});ed.selected=null;editorRender(ed);return;}
    ed.drag=ed.tool==='pen'?{mode:'draw',shape:{type:'pen',color:ed.color,size:ed.size,dash:ed.dash,points:[[x,y]]}}:{mode:'draw',shape:{type:ed.tool,color:ed.color,size:ed.size,dash:ed.dash,x1:x,y1:y,x2:x,y2:y}};
  };
  canvas.onpointermove=e=>{
    const d=ed.drag;if(!d)return;const [x,y]=editorPoint(ed,e);
    if(d.mode==='draw'){if(d.shape.type==='pen')d.shape.points.push([x,y]);else{d.shape.x2=x;d.shape.y2=y;}editorRender(ed,d.shape);}
    else if(d.mode==='move'){shapeMove(d.shape,x-d.x,y-d.y);d.x=x;d.y=y;d.moved=true;editorRender(ed);}
    else if(d.mode==='resize'){shapeResize(d.shape,d.handle,x,y);editorRender(ed);}
  };
  canvas.onpointerup=()=>{
    const d=ed.drag;if(!d)return;ed.drag=null;
    if(d.mode==='draw'){editorRemember(ed);ed.shapes.push(d.shape);}
    else if(d.mode==='move'&&!d.moved)ed.past.pop(); // chỉ bấm chọn, không dời: bỏ bản chụp lịch sử thừa
    editorRender(ed);
  };
  ed.onKey=e=>{
    if(e.key==='Escape'){e.preventDefault();if(ed.textBox){ed.textBox.remove();ed.textBox=null;}else closeImageEditor();}
    else if(ed.textBox)return;
    else if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='z'){e.preventDefault();(e.shiftKey?redo:undo).click();}
    else if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='y'){e.preventDefault();redo.click();}
    else if((e.key==='Delete'||e.key==='Backspace')&&ed.selected!==null){e.preventDefault();deleteSelected(ed);}
  };
  document.addEventListener('keydown',ed.onKey,true);
}
function deleteSelected(ed){
  if(ed.selected===null||!ed.shapes[ed.selected])return;
  editorRemember(ed);ed.shapes.splice(ed.selected,1);ed.selected=null;editorRender(ed);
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
  if(text){editorRemember(ed);ed.shapes.push({type:'text',color:ed.color,size:ed.size,x1:Number(box.dataset.x),y1:Number(box.dataset.y),text:text.slice(0,500)});editorRender(ed);}
}
function closeImageEditor(){
  if(!imageEditor)return;
  document.removeEventListener('keydown',imageEditor.onKey,true);document.removeEventListener('pointerdown',imageEditor.onOutside,true);imageEditor.root.remove();imageEditor=null;
}
// Gộp ghi chú vào ảnh ở cỡ gốc (không có khung chọn); quá lớn so với giới hạn của Ruby (~8 MB) thì thu nhỏ dần như khi dán ảnh.
function saveImageEditor(ed){
  commitEditorText(ed);
  if(!ed.shapes.length){message('Chưa có ghi chú nào để lưu.',true);return;}
  ed.hideSelection=true;editorRender(ed);ed.hideSelection=false;
  let scale=1,url=ed.canvas.toDataURL('image/png');
  editorRender(ed);
  while(url.length>PNG_SAFE_CHARS&&scale>0.2){
    scale*=0.8;const out=node('canvas');out.width=Math.max(1,Math.round(ed.canvas.width*scale));out.height=Math.max(1,Math.round(ed.canvas.height*scale));
    ed.hideSelection=true;editorRender(ed);ed.hideSelection=false;
    out.getContext('2d').drawImage(ed.canvas,0,0,out.width,out.height);url=out.toDataURL('image/png');
  }
  if(url.length>PNG_SAFE_CHARS){message('Ảnh quá lớn để lưu.',true);return;}
  const payload={pid:ed.pid,full:url.split(',')[1]};if(ed.kind!=='full')payload.kind=ed.kind;
  if(ed.kind==='full')imagesState.target=ed.pid;
  call('image_set',JSON.stringify(payload));
  closeImageEditor();
}
