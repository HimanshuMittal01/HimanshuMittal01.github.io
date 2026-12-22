# himanshumittal.com

Source for [www.himanshumittal.com](https://www.himanshumittal.com): writing, projects and a CV. Built with [Eleventy](https://www.11ty.dev/) and deployed on Vercel.

## Run locally

```sh
yarn install   # or: npx yarn@1 install
yarn start     # http://localhost:8080, reloads on save
```

`yarn build` writes the site to `_site/`. Use Yarn, not npm, so `yarn.lock` stays the only lockfile.

## Where things live

| Path | What |
| --- | --- |
| `src/index.html` | Homepage: hero and experience |
| `src/_data/experience.json` | Experience entries |
| `src/_data/breadth.json` | Every entry on `/projects/`. `tag` is research, industry, startup or side; `featured` (a number for order) plus `result` puts an entry in the Selected cards |
| `src/posts/published/` | Posts, one folder each, served at `/writing/<folder>/` |
| `src/posts/draft/` | Drafts: never built |
| `src/_data/site.json` | Site URL, description and social profiles used in meta tags |
| `src/_layouts/`, `src/assets/css/` | Templates and styles |

## Adding a post

Create `src/posts/published/<slug>/<slug>.md` with:

```yaml
---
title: "Post title"
summary: "One or two sentences. Used on /writing/, in search results and in the feed."
date: 2026-01-31
---
```

It appears on `/writing/`, in `/feed.xml` and in `/sitemap.xml` automatically.
