"""Make the 'Handyman in <town>' pages (handyman-<slug>.html). Run after build_pages.py; it also adds them to sitemap.xml."""
import os,re,json,html
ROOT=os.path.dirname(os.path.abspath(__file__));SITE='https://kevinsgotyoucoveredmi.com'
ix=open(os.path.join(ROOT,'index.html'),encoding='utf-8').read()
PERM={p['t']:p for p in json.loads(re.search(r'\(function\(\)\{var P=(\[.*?\]);',ix,re.S).group(1))}
SV={ # service: one line
'drywall':("Drywall patching","Doorknob holes, nail pops, cracks over doors, patched, sanded and ready to paint."),
'paint':("Painting","Rooms, trim, doors and touch-ups. Buy your own paint and save."),
'doors':("Doors, locks and hardware","Sticking doors, latches that miss, new locks and storm door closers."),
'tv':("TV mounting","Mounted into the studs and leveled. No outlet moves, that's an electrician's job."),
'assembly':("Furniture assembly","Dressers, desks, bed frames and shelves, put together right and anchored."),
'floor':("Flooring repair","Lifting planks, bad boards and transitions."),
'caulk':("Caulking and weatherstripping","Tubs, showers, windows and doors. Stops drafts and water."),
'gutter':("Gutter cleaning and repair","One-story homes. Clean gutters and downspouts that carry water away."),
'fence':("Fence and deck repair","Loose posts, broken boards, sagging gates and loose rails."),
'drain':("Yard drainage fixes","Downspout extensions and grading so water heads away from the house."),
'rot':("Rotted wood repair","Trim, sills and boards that went soft, cut out and replaced."),
'trim':("Small carpentry and trim","Baseboard, door casing and the little jobs bigger outfits skip."),
'honey':("Honey-do lists","Save up the small stuff and Kevin knocks it out in one visit."),
'shelves':("Custom shelving","Garage, closet and basement shelves, screwed into the studs."),
'detect':("Battery smoke and CO detectors","Swapped and tested. Hardwired detectors go to a licensed electrician."),
'move':("Moving help","Heavy items moved, carefully."),
'tree':("Tree planting and yard cleanup","Spring and fall planting, cleanup after storms."),
'window':("Window repair","Sticky windows, broken locks and drafts."),
}
TOWNS=[
('mount-clemens','Mount Clemens','city',"Kevin was born and raised in Mount Clemens and has lived here his whole life. It's home base, so when you call from Mount Clemens, you're calling a neighbor.",['doors','drywall','paint','trim','caulk','honey'],["How do I patch a small hole in drywall","My door won't latch","Do I need a permit for my project"]),
('clinton-township','Clinton Township','township',"Clinton Township borders Mount Clemens, Kevin's hometown, so it's right next door for him. From the older neighborhoods to the newer subs, the small fixes add up, and that's the work he likes.",['honey','tv','assembly','drywall','fence','gutter'],["How do I mount a TV on the wall","My fence gate sags or drags","How do I clean my gutters"]),
('macomb-township','Macomb Township','township',"Macomb Township is a short drive from Mount Clemens. Plenty of newer homes here still need the little things done: shelves hung, TVs mounted, nail pops fixed, and furniture put together.",['tv','shelves','assembly','drywall','paint','honey'],["Nail pops in my drywall","How do I hang shelves or closet organizers","How do I paint a room the right way"]),
('harrison-township','Harrison Township','township',"Harrison Township sits on Lake St. Clair right next to Mount Clemens. Wind off the lake finds every gap, so caulk, weatherstripping, decks and fences are worth keeping up with.",['caulk','fence','rot','doors','window','gutter'],["Cold air coming in around my door","How do I stain or seal my deck","My deck boards are rotted or soft"]),
('sterling-heights','Sterling Heights','city',"Sterling Heights is a short drive from Mount Clemens, and Kevin is glad to come out. Got a list of small jobs nobody wants to touch? That's exactly what he's for.",['honey','drywall','doors','tv','floor','paint'],["My door sticks or rubs at the top","My laminate or vinyl floor is lifting or buckling","How do I fix a big hole in drywall"]),
('shelby-township','Shelby Township','township',"Shelby Township is up in the north part of the county, and Kevin covers it. Garages, basements and closets here can always use more storage, and bigger homes mean bigger honey-do lists.",['shelves','assembly','tv','drywall','fence','tree'],["How do I hang something heavy on the wall","When should I plant trees or shrubs in Michigan","What tools should every homeowner have"]),
('chesterfield-township','Chesterfield Township','township',"Chesterfield Township is up the road from Mount Clemens along Anchor Bay. Kevin helps with the outside work like fences, decks and drainage, and the inside fixes too.",['fence','drain','caulk','doors','drywall','tree'],["Water pools by my foundation","My fence post is leaning or loose","Do I need to call before I dig"]),
('st-clair-shores','St. Clair Shores','city',"St. Clair Shores runs along Lake St. Clair. Lake weather is hard on paint, caulk and wood, so Kevin keeps a close eye on rot, drafts and peeling paint.",['rot','caulk','paint','window','doors','trim'],["Paint is peeling or bubbling","My windows are drafty","How do I caulk around windows and trim"]),
('roseville','Roseville','city',"Roseville is in the south part of the county, and Kevin works there too. Older doors, windows and floors get tired, and a few small repairs can make a house feel new again.",['doors','window','floor','drywall','caulk','honey'],["My window is hard to open or slide","My floor squeaks","Cracks in my walls or ceiling"]),
('warren','Warren','city',"Warren is down at the south end of Macomb County, and Kevin's glad to make the drive. Small repairs, installs and honey-do lists are his thing, with a fair price before he starts.",['honey','doors','drywall','paint','fence','detect'],["How do I change a door lock or deadbolt","My smoke or carbon monoxide detector keeps beeping","How do I pick a good contractor"]),
('new-baltimore','New Baltimore','city',"New Baltimore sits on Anchor Bay in the north-east corner of the county. Kevin helps with decks, fences, caulk and storm prep, plus all the small stuff inside.",['fence','caulk','rot','gutter','doors','honey'],["My deck railing is loose","How do I keep my outdoor faucet from freezing","How do I winterize my house"]),
('fraser','Fraser','city',"Fraser is a small city close to Clinton Township and Roseville, an easy trip for Kevin. Tell him what's on your list and he'll give you a straight price before any work starts.",['drywall','doors','floor','tv','assembly','honey'],["My door squeaks","How do I replace one damaged floor board","How do I hang something heavy on the wall"]),
]
qa=open(os.path.join(ROOT,'quick-answers.js'),encoding='utf-8').read()
QA={}
for m in re.finditer(r'q:"((?:[^"\\]|\\.)*)",alt:"(?:[^"\\]|\\.)*",a:"((?:[^"\\]|\\.)*)"',qa):QA[m.group(1)]=m.group(2)
E=html.escape;TEL='+15862757067'
CSS="""body{margin:0;font:17px/1.55 system-ui,-apple-system,Segoe UI,Roboto,sans-serif;color:#1c1c1c;background:#fff}main{max-width:860px;margin:0 auto;padding:22px 18px 60px}h1{font-size:clamp(1.9rem,6vw,2.6rem);line-height:1.1;margin:.3em 0}h2{font-size:1.35rem;margin:1.6em 0 .5em;color:#8f1d17}.lead{font-size:1.1rem}.top{display:flex;gap:16px;align-items:center}.top img{width:96px;height:96px;border-radius:50%;border:4px solid #b3261e;flex:0 0 auto}.cta{display:flex;flex-wrap:wrap;gap:10px;margin:16px 0}.b{display:inline-flex;justify-content:center;align-items:center;min-height:48px;padding:10px 18px;border-radius:12px;font-weight:800;text-decoration:none;flex:1 1 180px}.b.r{background:#b3261e;color:#fff}.b.y{background:#ffd34d;color:#1c1c1c}.b.o{border:2px solid #b3261e;color:#b3261e}ul.sv{list-style:none;padding:0;display:grid;gap:10px;grid-template-columns:repeat(auto-fit,minmax(min(100%,250px),1fr))}ul.sv li{background:#f4f1ec;border-radius:12px;padding:12px 14px}ul.sv b{display:block}.pm{background:#f4f1ec;border-left:5px solid #1f3a5f;border-radius:10px;padding:12px 14px}.pm a{color:#1f5fa0}.qa{border-left:5px solid #b3261e;padding:4px 0 4px 12px;margin:0 0 14px}.qa h3{margin:0 0 4px;font-size:1.05rem}.qa p{margin:0}.note{font-size:.9rem;color:#555}.towns{display:flex;flex-wrap:wrap;gap:8px;padding:0;list-style:none}.towns a{display:inline-block;padding:6px 10px;border-radius:8px;background:#f4f1ec;color:#1c1c1c;text-decoration:none;font-weight:600}footer{text-align:center;padding:24px 16px;font-size:.92rem;color:#555;border-top:1px solid #d9d3c9}footer a{color:#b3261e}@media(prefers-color-scheme:dark){body{background:#151515;color:#eee}ul.sv li,.pm,.towns a{background:#242424;color:#eee}h2{color:#ff8a80}.note,footer{color:#bbb}.pm a{color:#8ab4f8}}"""
def page(slug,name,kind,intro,svcs,faqs):
    url=f'{SITE}/handyman-{slug}';t=f"Handyman in {name}, MI | Kevin's Got You Covered"
    d=f"Local handyman serving {name}, MI and all of Macomb County. Small repairs and installs, a fair price before work starts, open 24/7. Call or text Kevin at (586) 275-7067."
    p=PERM.get(name)
    if p:
        ph=p['ph']+((' ext. '+p['x']) if p.get('x','').isdigit() else ((', '+p['x']) if p.get('x') else ''))
        pm=f"<p><b>{E(name)} {E(p['o'])}</b><br><a href=\"tel:+1{re.sub(r'\\D','',p['ph'])}\">{E(ph)}</a>"+(f"<br>{E(p['h'])}" if p.get('h') else '')+f"<br><a href=\"{E(p['u'])}\" target=\"_blank\" rel=\"noopener\">{E(name)} permit page</a></p>"
    else:
        pm=f"<p>{E(name)}'s building office isn't on our Permits page yet. Call {E(name)} City Hall and ask for the building department.</p>"
    pm+="<p class=\"note\">From the town's own website. Kevin doesn't pull permits, so check with your town before you start. All towns are on our <a href=\"/permits\">Permits page</a>.</p>"
    sv=''.join(f'<li><b>{E(SV[k][0])}</b>{E(SV[k][1])}</li>' for k in svcs)
    fq=''.join(f'<div class="qa"><h3>{E(q)}</h3><p>{E(QA[q])}</p></div>' for q in faqs)
    others=''.join(f'<li><a href="/handyman-{s}">{E(n)}</a></li>' for s,n,*_ in TOWNS if s!=slug)
    sms='sms:'+TEL+'?&body='+('Hi%20Kevin%2C%20I%27m%20in%20'+name.replace(' ','%20').replace('.','')+'%20and%20found%20you%20on%20your%20website.%20')
    ld={"@context":"https://schema.org","@type":"HandymanService","name":"Kevin's Got You Covered","url":url,"telephone":"+1-586-275-7067","image":SITE+"/icons/apple-touch-icon.png","openingHoursSpecification":{"@type":"OpeningHoursSpecification","dayOfWeek":["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"],"opens":"00:00","closes":"23:59"},"areaServed":[{"@type":"City","name":f"{name}, MI"},{"@type":"AdministrativeArea","name":"Macomb County, MI"}],"description":f"One-man handyman for small repairs and installs in {name} and all of Macomb County, Michigan."}
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{E(t)}</title><meta name="description" content="{E(d)}"><link rel="canonical" href="{url}">
<meta property="og:title" content="{E(t)}"><meta property="og:description" content="{E(d)}"><meta property="og:url" content="{url}"><meta property="og:type" content="website"><meta property="og:site_name" content="Kevin's Got You Covered"><meta property="og:image" content="{SITE}/icons/social-card.jpg"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630"><meta property="og:image:alt" content="Cartoon Kevin giving a thumbs up next to the business name and phone number">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="{E(t)}"><meta name="twitter:description" content="{E(d)}"><meta name="twitter:image" content="{SITE}/icons/social-card.jpg"><meta name="twitter:image:alt" content="Cartoon Kevin giving a thumbs up next to the business name and phone number">
<link rel="icon" href="/favicon.ico" sizes="48x48"><link rel="apple-touch-icon" href="/icons/apple-touch-icon.png"><meta name="theme-color" content="#b3261e">
<script type="application/ld+json">{json.dumps(ld)}</script>
<style>{CSS}</style></head>
<body><div id="kgyc-nav"></div><script src="/nav.js" defer></script>
<main>
<div class="top"><img src="/icons/apple-touch-icon.png" alt="Cartoon Kevin" width="96" height="96"><div><p class="note" style="margin:0">Kevin's Got You Covered · Macomb County</p><h1>Handyman in {E(name)}, MI</h1></div></div>
<p class="lead">{E(intro)}</p>
<p>Kevin is a one-man handyman: the guy you call is the guy who shows up. He quotes each job before any work starts, and you can buy your own materials to save money. Open 24/7, after-hours rates apply.</p>
<div class="cta"><a class="b y" href="tel:{TEL}">Call Kevin · (586) 275-7067</a><a class="b r" href="{sms}">Text Kevin</a></div>
<h2>Jobs Kevin can help with in {E(name)}</h2>
<ul class="sv">{sv}</ul>
<p><a href="/services">See every service</a> · <a href="/our-work">See Kevin's work</a></p>
<p class="note">Kevin doesn't do electrical, plumbing, gas or HVAC work for hire. For those, call a licensed pro.</p>
<h2>Permits in {E(name)}</h2>
<div class="pm">{pm}</div>
<h2>Quick answers from Kevin</h2>
{fq}
<p>Got a different question? <a href="/ask-a-pro">Ask it on Ask a Pro</a>, free, and Kevin or a neighbor will answer.</p>
<div class="cta"><a class="b y" href="tel:{TEL}">Call Kevin</a><a class="b r" href="{sms}">Text Kevin</a><a class="b o" href="/send-photos">Send photos for a price</a></div>
<h2>Other towns Kevin serves</h2>
<ul class="towns">{others}</ul>
</main>
<footer>© 2027 Kevin's Got You Covered · Macomb County Handyman · <a href="tel:{TEL}">(586) 275-7067</a> · <a href="/review">Leave a review</a></footer>
</body></html>
"""
for t in TOWNS:
    for q in t[5]: assert q in QA,(t[1],q)
    open(os.path.join(ROOT,f'handyman-{t[0]}.html'),'w',encoding='utf-8').write(page(*t))
sm=open(os.path.join(ROOT,'sitemap.xml')).read()
add=''.join(f'  <url><loc>{SITE}/handyman-{t[0]}</loc></url>\n' for t in TOWNS if f'/handyman-{t[0]}<' not in sm)
sm=sm.replace('</urlset>',add+'</urlset>');open(os.path.join(ROOT,'sitemap.xml'),'w').write(sm)
print('towns',len(TOWNS))
