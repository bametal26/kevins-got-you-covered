/* Kevin's Got You Covered shared header for pages outside the main site file (calculator, 404, new pages).
   Put <div id="kgyc-nav"></div><script src="/nav.js"></script> right after <body>. The page list comes from build_pages.py. */
(function(){
'use strict';
var LINKS=[["/", "Home", 1], ["/services", "Services", 1], ["/our-work", "Our work", 1], ["/real-cost", "Real cost", 0], ["/deals", "Deals & Safety", 1], ["/community", "Community", 1], ["/ask-a-pro", "Ask a Pro", 0], ["/jobs", "Jobs", 0], ["/calculator", "Calculator", 1], ["/permits", "Permits", 0], ["/send-photos", "Send photos", 0], ["/review", "Leave a review", 0], ["/about", "About", 1]];
var host=document.getElementById('kgyc-nav');if(!host)return;
var css='.kn-top,.kn-menu{text-align:left}.kn-top{position:sticky;top:0;z-index:40;background:#b3261e;color:#fff;display:flex;align-items:center;justify-content:space-between;gap:10px;padding:calc(10px + env(safe-area-inset-top,0px)) max(4vw,14px) 10px;font-family:Archivo,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}'+
'.kn-l{display:flex;align-items:center;gap:10px;min-width:0}'+
'.kn-btn{width:48px;height:48px;border-radius:12px;border:2px solid #fff;background:transparent;display:grid;place-content:center;gap:5px;cursor:pointer;padding:0;flex:0 0 auto}'+
'.kn-btn span{display:block;width:22px;height:3px;border-radius:2px;background:#fff;transition:transform .25s,opacity .25s}'+
'.kn-btn[aria-expanded=true] span:nth-child(1){transform:translateY(8px) rotate(45deg)}.kn-btn[aria-expanded=true] span:nth-child(2){opacity:0}.kn-btn[aria-expanded=true] span:nth-child(3){transform:translateY(-8px) rotate(-45deg)}'+
'.kn-logo{display:flex;align-items:center;gap:8px;font-weight:900;font-size:17px;text-decoration:none;color:#fff;min-width:0}.kn-logo svg{width:32px;height:32px;flex:none}.kn-logo span{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}'+
'.kn-links{display:flex;gap:2px;font-weight:700;font-size:15px}.kn-links a{color:#fff;text-decoration:none;padding:8px 10px;border-radius:10px;white-space:nowrap}.kn-links a:hover{background:rgba(255,255,255,.16)}.kn-links a[aria-current=page]{background:#fff;color:#b3261e}'+
'.kn-call{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 16px;border-radius:10px;background:#fff;color:#b3261e;font-weight:900;text-decoration:none;white-space:nowrap;flex:0 0 auto}.kn-call svg{width:20px;height:20px}'+
'@media(max-width:1360px){.kn-links{display:none}}@media(max-width:560px){.kn-call span{display:none}.kn-call{width:48px;padding:0;justify-content:center;border-radius:12px}}'+
'.kn-shade{position:fixed;inset:0;background:rgba(0,0,0,.45);z-index:60}'+
'.kn-menu{position:fixed;top:0;left:0;bottom:0;width:min(86vw,340px);background:var(--bg,#fff);color:var(--ink,#1c1c1c);z-index:61;padding:calc(16px + env(safe-area-inset-top,0px)) 18px calc(18px + env(safe-area-inset-bottom,0px));display:flex;flex-direction:column;gap:10px;box-shadow:8px 0 28px rgba(0,0,0,.3);overflow-y:auto;animation:knin .25s ease;padding-left:18px;padding-right:18px;box-sizing:border-box;font-family:Archivo,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}'+
'@keyframes knin{from{transform:translateX(-100%)}to{transform:none}}@media(prefers-reduced-motion:reduce){.kn-menu{animation:none}.kn-btn span{transition:none}}'+
'.kn-shade[hidden],.kn-menu[hidden]{display:none!important}'+
'.kn-head{display:flex;align-items:center;justify-content:space-between;font-size:18px}.kn-x{width:48px;height:48px;border:0;background:var(--soft,#f4f1ec);color:inherit;border-radius:12px;font-size:28px;cursor:pointer}'+
'.kn-menu ul{list-style:none;margin:6px 0;padding:0;display:grid;gap:4px}.kn-menu ul a{display:flex;align-items:center;min-height:52px;padding:0 14px;border-radius:12px;text-decoration:none;font-weight:800;font-size:18px;color:inherit}'+
'.kn-menu ul a[aria-current=page]{background:#b3261e;color:#fff}.kn-menu ul a:not([aria-current]):hover{background:var(--soft,#f4f1ec)}'+
'.kn-cta{display:grid;gap:10px;margin-top:6px}.kn-cta a{display:flex;align-items:center;justify-content:center;min-height:50px;border-radius:12px;font-weight:900;text-decoration:none}.kn-y{background:#ffd84d;color:#1c1c1c}.kn-r{background:#b3261e;color:#fff}'+
'.kn-note{color:var(--muted,#555);font-size:14px;text-align:center;margin:0}'+
'@media(prefers-color-scheme:dark){.kn-menu{background:var(--bg,#141313);color:var(--ink,#f2efe9)}.kn-x,.kn-menu ul a:not([aria-current]):hover{background:var(--soft,#1f1d1c)}}';
var st=document.createElement('style');st.textContent=css;document.head.appendChild(st);
var path=location.pathname.replace(/\.html$/,'').replace(/\/index$/,'/')||'/';
function cur(h){return h===path||(h!=='/'&&path.indexOf(h+'/')===0)}
function items(cls){return LINKS.map(function(l){return '<a href="'+l[0]+'"'+(cur(l[0])?' aria-current="page"':'')+'>'+l[1]+'</a>'})}
var phone='<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M6.6 10.8a15.1 15.1 0 0 0 6.6 6.6l2.2-2.2c.3-.3.7-.4 1-.2 1.1.4 2.3.6 3.6.6.6 0 1 .4 1 1V20c0 .6-.4 1-1 1A17 17 0 0 1 3 4c0-.6.4-1 1-1h3.5c.6 0 1 .4 1 1 0 1.3.2 2.5.6 3.6.1.3 0 .7-.2 1z"/></svg>';
host.innerHTML='<nav class="kn-top" aria-label="Main"><div class="kn-l"><button type="button" class="kn-btn" aria-expanded="false" aria-controls="kn-menu" aria-label="Open menu"><span></span><span></span><span></span></button>'+
 '<a class="kn-logo" href="/" aria-label="Kevin\'s Got You Covered, home"><svg viewBox="0 0 40 40" aria-hidden="true"><path d="M4 21 20 7l16 14" fill="none" stroke="#ffd84d" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><path d="M9 19v15h22V19" fill="#fff"/><path d="M17 34v-8h6v8" fill="#b3261e"/></svg><span>Kevin\'s Got You Covered</span></a></div>'+
 '<div class="kn-links">'+LINKS.filter(function(l){return l[2]}).map(function(l){return '<a href="'+l[0]+'"'+(cur(l[0])?' aria-current="page"':'')+'>'+l[1]+'</a>'}).join('')+'</div>'+
 '<a class="kn-call" href="tel:+15862757067" aria-label="Call Kevin at (586) 275-7067">'+phone+'<span>(586) 275-7067</span></a></nav>'+
 '<div class="kn-shade" hidden></div><div class="kn-menu" id="kn-menu" role="dialog" aria-modal="true" aria-label="Menu" hidden><div class="kn-head"><b>Menu</b><button type="button" class="kn-x" aria-label="Close menu">×</button></div>'+
 '<ul>'+items().map(function(a){return '<li>'+a+'</li>'}).join('')+'</ul>'+
 '<div class="kn-cta"><a class="kn-y" href="tel:+15862757067">Call Kevin</a><a class="kn-r" href="sms:+15862757067?&body=Hi%20Kevin%2C%20I%20found%20you%20on%20your%20website.%20">Text Kevin</a></div><p class="kn-note">Open 24/7 · Macomb County</p></div>';
var btn=host.querySelector('.kn-btn'),menu=host.querySelector('.kn-menu'),shade=host.querySelector('.kn-shade'),x=host.querySelector('.kn-x');
function f(){return Array.prototype.slice.call(menu.querySelectorAll('a,button'))}
function open(){menu.hidden=false;shade.hidden=false;btn.setAttribute('aria-expanded','true');btn.setAttribute('aria-label','Close menu');document.body.style.overflow='hidden';(menu.querySelector('[aria-current]')||f()[0]).focus()}
function close(){if(menu.hidden)return;menu.hidden=true;shade.hidden=true;btn.setAttribute('aria-expanded','false');btn.setAttribute('aria-label','Open menu');document.body.style.overflow='';btn.focus({preventScroll:true})}
btn.addEventListener('click',function(){menu.hidden?open():close()});x.addEventListener('click',close);shade.addEventListener('click',close);
menu.addEventListener('click',function(e){if(e.target.closest('a'))close()});
document.addEventListener('keydown',function(e){if(menu.hidden)return;if(e.key==='Escape'){e.preventDefault();close()}
 if(e.key==='Tab'){var L=f(),a=L[0],z=L[L.length-1];if(e.shiftKey&&document.activeElement===a){e.preventDefault();z.focus()}else if(!e.shiftKey&&document.activeElement===z){e.preventDefault();a.focus()}}});
})();
