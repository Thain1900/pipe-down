from pathlib import Path
from base64 import b64encode
from shutil import copyfile

source=Path("work/yard_bake")
output=Path("outputs")
def shot(name):
    return 'data:image/png;base64,'+b64encode((source/(name+'.png')).read_bytes()).decode()

items=[
    ('6_0','Millbank fruit stand',26),
    ('0_1','Orchard delivery bicycle',160),
    ('4_0','Pear Fizz machine',44),
    ('8_0','Telephone kiosk',30),
    ('7_0','Flower planter',89),
    ('3_1','Pip’s memorial bench',116),
    ('9_1','Hand pump and trough',69),
    ('1_1','Stone wheelbarrow',92),
    ('5_0','Firewood shelter',66),
    ('2_1','Municipal dumpster',90)]
assert sum(i[2] for i in items)==782
cards=''.join(f'''<button class="card" type="button">
  <img loading="lazy" alt="{name}" src="{shot('part'+num)}">
  <span><b>{name}</b><small>× {count}</small></span></button>''' for num,name,count in items)
html='''<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Dripton courtyards · Pipe Down! 0.14</title>
<style>
*{box-sizing:border-box}body{background:#131a1a;color:#f4efde;margin:auto;max-width:1240px;padding:3vw;font:16px/1.5 "Segoe UI",sans-serif}
header,span,nav{display:flex;align-items:center;justify-content:space-between;gap:8px}
header{border-top:3px solid #d6b269;padding-top:12px}small,header{font:600 14px Consolas,monospace;color:#e9bd71;letter-spacing:.09em;text-transform:uppercase}
h1{margin:.5em 0 .15em;font:normal clamp(42px,7vw,96px)/1.08 Georgia,serif;letter-spacing:-.05em}
p{color:#b6c2bd;margin:0 0 22px}img{display:block;width:100%;aspect-ratio:16/9;object-fit:cover}
main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(390px,100%),1fr));gap:20px;margin:20px 0 40px}
button{cursor:pointer;background:#242f2e;color:inherit;border:0;padding:12px;font:inherit}
button:focus-visible,button:hover{outline:2px solid #d6b269;outline-offset:3px;background:#35423e}
.card{padding:0;text-align:left}span{padding:14px 18px}small{white-space:nowrap}
dialog{background:#131a1a;color:inherit;border:0;width:min(95vw,1440px);padding:0}dialog::backdrop{background:#070e0ee8}
dialog img{object-fit:contain;max-height:75vh}nav{padding:10px;flex-wrap:wrap}strong{margin-right:auto}
</style>
<header>Pipe Down! <small>Windows &nbsp; / &nbsp; 0.14</small></header>
<h1>Dripton courtyards</h1>
<p>782 objects across 96 addresses in eight districts. Pigs can copy all ten designs with F.</p>
<img alt="Market cart and bench beside the river in the rain" src="'''+shot('street')+'''">
<main>'''+cards+'''</main>
<p>Captured in the game. Select a photo to enlarge it. Use the arrow keys to browse and Esc to close.</p>
<dialog aria-label="Full size views"><img alt=""><nav><strong></strong><button id="prev" aria-label="Previous">←</button><button id="next" aria-label="Next">→</button><button id="close">Close</button></nav></dialog>
<script>
const modal=document.querySelector('dialog'), pics=[...document.querySelectorAll('main img')];
let current=0;
function show(i){
 current=(i+pics.length)%pics.length;
 const im=pics[current], target=modal.querySelector('img');
 target.src=im.src;target.alt=im.alt;
 modal.querySelector('strong').textContent=im.alt;
 if(!modal.open) modal.showModal();
}
pics.forEach((img,i)=>img.parentNode.onclick=()=>show(i));
document.getElementById('prev').onclick=()=>show(current-1);
document.getElementById('next').onclick=()=>show(current+1);
document.getElementById('close').onclick=()=>modal.close();
modal.onkeydown=e=>{if(e.key==='ArrowLeft')show(current-1);if(e.key==='ArrowRight')show(current+1)};
</script></html>'''
(output/'Dripton Courtyards.html').write_text(html,encoding="utf-8")
copyfile(source/'street.png',output/'Dripton Courtyards.png')
