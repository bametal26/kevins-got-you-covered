"""Make the clean-address page copies (services.html etc., served as /services) from index.html.
Each copy is the same page with its own title, description, canonical link and starting view."""
import os,re,html
ROOT=os.path.dirname(os.path.abspath(__file__))
SITE='https://kevinsgotyoucoveredmi.com'
PAGES=[  # view id, folder, title, description
 ('v-services','services',"Services | Kevin's Got You Covered","Small repairs and installs around the house in Macomb County, MI: drywall, painting, doors, TV mounting, assembly, floors and more. Call or text Kevin at (586) 275-7067."),
 ('v-work','our-work',"Our Work | Kevin's Got You Covered","Real jobs Kevin has done for local homeowners in Macomb County, MI: floors, basement coating, kitchens, fences, decks and more."),
 ('v-cost','real-cost',"Real Cost | Kevin's Got You Covered","What home repairs really cost, Kevin's Money News, local gas prices and real store deals for Macomb County homeowners."),
 ('send','send-photos',"Send Photos | Kevin's Got You Covered","Send Kevin a few photos of the job and get your price. Local handyman for Macomb County, MI, open 24/7."),
 ('community','ask-a-pro',"Ask a Pro | Kevin's Got You Covered","Ask a home repair question and get answers from Kevin and your neighbors in Macomb County, MI."),
 ('jobs','jobs',"Local Jobs | Kevin's Got You Covered","Local jobs in Macomb County, MI: contractors and companies hiring for a day or a season, and neighbors with skills looking for work. Every post is checked first."),
 ('deals','deals',"Deals & Safety | Kevin's Got You Covered","Gas Watch for Macomb County, real store deals, money saving apps, and a quick way to check registered sex offenders near you on the official State Police map."),
 ('neighbors','community',"Community | Kevin's Got You Covered","Deals your Macomb County neighbors found, Ask a Pro, Neighbor News and local jobs, all in one place."),
 ('permits','permits',"Local Permit Offices in Macomb County | Kevin's Got You Covered","Phone numbers, hours and permit pages for Macomb County city, township and village building departments, from each town's own website."),
 ('review','review',"Leave a Review | Kevin's Got You Covered","Had Kevin do a job? Leave him a Google review in about a minute. Tap what stood out, change the words how you like, and post."),
 ('about','about',"About Kevin | Kevin's Got You Covered","Meet Kevin, a one-man handyman born and raised in Mount Clemens, serving all of Macomb County, MI. The guy you call is the guy who shows up."),
]
# ONE page list for the whole site. The main page's top bar and menu, and nav.js (calculator, 404, new pages), are made from it.
LINKS=[('/','Home','home'),('/services','Services','services'),('/our-work','Our work','work'),('/real-cost','Real cost','cost'),('/deals','Deals & Safety','deals'),('/community','Community','neighbors'),
 ('/ask-a-pro','Ask a Pro','community'),('/jobs','Jobs','jobs'),('/calculator','Calculator',None),('/permits','Permits','permits'),('/send-photos','Send photos','send'),('/review','Leave a review','review'),('/about','About','about')]
import json
navsrc=open(os.path.join(ROOT,'nav.src.js'),encoding='utf-8').read()
open(os.path.join(ROOT,'nav.js'),'w',encoding='utf-8').write(navsrc.replace('__LINKS__',json.dumps([[h,t,1 if h in ['/','/services','/our-work','/deals','/community','/calculator','/about'] else 0] for h,t,_ in LINKS])))
def lk(h,t,tab,li=False):
    t=t.replace('&','&amp;');a=f'<a href="{h}"'+(f' data-tab="{tab}"' if tab else '')+(' role="listitem"' if not li else '')+f'>{t}</a>'
    return f'<li>{a}</li>' if li else a
ix=open(os.path.join(ROOT,'index.html'),encoding='utf-8').read()
TOP=['/','/services','/our-work','/deals','/community','/calculator','/about']  # the only tabs across the top; the rest live in the menu
ix=re.sub(r'<div class="links" role="list">.*?</div>','<div class="links" role="list">'+''.join(lk(*l) for l in LINKS if l[0] in TOP)+'</div>',ix,count=1,flags=re.S)
ix=re.sub(r'(<div class="menu-head">.*?</div>\s*)<ul>.*?</ul>',lambda m:m.group(1)+'<ul>'+''.join(lk(*l,li=True) for l in LINKS)+'</ul>',ix,count=1,flags=re.S)
open(os.path.join(ROOT,'index.html'),'w',encoding='utf-8').write(ix)
src=open(os.path.join(ROOT,'index.html'),encoding='utf-8').read()
def sub1(pat,rep,s):
    n=len(re.findall(pat,s));assert n==1,(pat,n);return re.sub(pat,lambda m:rep,s)
for vid,folder,title,desc in PAGES:
    s=src;url=f'{SITE}/{folder}';t=title.replace('&','&amp;').replace('"','&quot;');d=desc.replace('&','&amp;').replace('"','&quot;')
    s=sub1(r'<title>.*?</title>',f'<title>{t}</title>',s)
    s=sub1(r'<meta name="description" content="[^"]*">',f'<meta name="description" content="{d}">',s)
    s=sub1(r'<link rel="canonical" href="[^"]*">',f'<link rel="canonical" href="{url}">',s)
    s=sub1(r'<meta property="og:title" content="[^"]*">',f'<meta property="og:title" content="{t}">',s)
    s=sub1(r'<meta property="og:description" content="[^"]*">',f'<meta property="og:description" content="{d}">',s)
    s=sub1(r'<meta property="og:url" content="[^"]*">',f'<meta property="og:url" content="{url}">',s)
    s=sub1(r'<meta name="twitter:title" content="[^"]*">',f'<meta name="twitter:title" content="{t}">',s)
    s=sub1(r'<meta name="twitter:description" content="[^"]*">',f'<meta name="twitter:description" content="{d}">',s)
    s=sub1(r'<div class="view on" id="home"','<div class="view" id="home"',s)
    s=sub1(rf'<div class="view" id="{vid}"',f'<div class="view on" id="{vid}"',s)
    open(os.path.join(ROOT,folder+'.html'),'w',encoding='utf-8').write(s)  # GitHub Pages serves /about from about.html with no redirect
urls=['/']+['/'+p[1] for p in PAGES]+['/calculator']  # calculator.html is its own page
sm='<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'+''.join(f'  <url><loc>{SITE}{u}</loc></url>\n' for u in urls)+'</urlset>\n'
open(os.path.join(ROOT,'sitemap.xml'),'w').write(sm)
open(os.path.join(ROOT,'robots.txt'),'w').write(f'User-agent: *\nAllow: /\nDisallow: /admin.html\n\nSitemap: {SITE}/sitemap.xml\n')
print('built',len(PAGES),'pages')
