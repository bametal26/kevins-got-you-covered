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
