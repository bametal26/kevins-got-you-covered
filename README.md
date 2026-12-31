# Kevin's Got You Covered

One-page website for Kevin's Got You Covered, a handyman serving Macomb County, Michigan.

- Live site: https://kevinsgotyoucoveredmi.com (GitHub Pages, custom domain in `CNAME`)
- Everything is in `index.html`: no build step, no outside scripts.

## Adding job photos

1. Shrink the photo to about 1200 px wide and strip its location data, then put it in `photos/`.
2. In `index.html`, find the `WORK` list (search for `const WORK=`) and add one line:

Before and after (shows as a drag slider):

    {pair:['before-file.jpg','after-file.jpg'], alt:['What the before shows','What the after shows'], cap:'What Kevin did', tags:['outdoor']},

Single photo:

    {src:'file.jpg', alt:'What the photo shows', cap:'Short caption', tags:['indoor']},

Tags are `outdoor` or `indoor`; pairs also show under the Before & After filter on their own. Only post Kevin's own work, and leave out licensed-trade jobs (electrical, plumbing, gas, HVAC).

## Customer upload form (Tally)

Customers send photos, screenshots, sketches and store links through a free Tally form. Submissions go to Kevin's Gmail.

- Full-size form link: https://tally.so/r/X5EyGd
- Form id: X5EyGd (embedded in the "Found something you want installed?" box, `id="buy"`)
- To change the questions, sign in to Tally with Kevin's Gmail and edit the form. The site picks up changes on its own.

## Page layout (tabs)

The page is one file, split into tabs: Home, Services, Our work, Real cost, Send photos, Ask a Pro, About.
Each tab is a `<div class="view">` in index.html. All the text is in the HTML, so Google can read it. JavaScript shows one tab at a time.
Links like `#services`, `#cost`, `#buy` or `#measure` open the right tab.

## Real cost calculator

Materials only. Kevin quotes labor job by job, so the tool never shows a labor dollar amount.
Customers type their own measurements and store prices; nothing is made up.

## Market watch ticker

TradingView ticker tape, loaded only when the visitor scrolls near the bottom. Symbols are in the `cfg` list in the ticker script (search `embed-widget-ticker-tape`).
If TradingView doesn't load, the ticker hides itself. The green KGYC chip is our own and is not a real stock.

## Community Center (Ask a Pro tab)

Uses Cusdis comments. Steps:
1. Make a free account at cusdis.com with Kevin's Gmail and add a website.
2. Copy the App ID from the Cusdis dashboard.
3. In index.html, search `CUSDIS_APP_ID='CUSDIS_APP_ID'` and paste the App ID in place of the second `CUSDIS_APP_ID`.
The tab has 9 topic rooms (Windows & Doors, Floors, and so on). Each room opens room.html in a frame with its own Cusdis thread (page id community-<room>). Links like #community/windows open a room.
Until the App ID is set, each room says "This room opens soon" with a Text Kevin link. Approve or delete posts in the Cusdis dashboard.

## Cartoon Kevin videos (Home tab)

The top of the Home tab has a video player. Clips play in order, then loop back to the first.
1. Put the MP4 in a `video/` folder (keep it small, no sound).
2. In index.html, search `const KEVIN_CLIPS=[` and add one line per clip:
   `{src:'video/kevin-tv-mount.mp4',cap:'Mounting a TV'},`
With no clips, the still picture `photos/cartoon-kevin-superhero.png` shows.

## Kevin's trusted pros
Shown on Home (under "Why people call Kevin") and on About. Edit the `PROS` list near the end of index.html: one line per pro, with `what`, `who`, `say`, and optional `phone:'586-...'` or `link:'https://...'`. List only licensed pros for licensed trades (electric, plumbing, HVAC). No logos.

## Kevin's Money News (Real cost tab, top; teaser on Home)
Edit `MONEY_NEWS` near the end of index.html once a week: `checked` date, store `deals` (real prices from the store's own page only: t, now, was, url, note, pick:1 for Kevin's pick; empty list shows "Deals coming soon"), `gas` (AAA Michigan page), `tips`, `food`, `movers` (empty = hidden; facts with a source, "Not investment advice"), `salvation.show` (false until Kevin OKs it).
