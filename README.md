# Apphera

Apphera is a social media monitoring and engagement platform. It tracks
organizations, keywords and campaigns across the web, collects mentions,
reviews, rankings and blog posts, and turns them into analytics that help
automate social media engagement.

## Features

- **Organizations & accounts:** manage the businesses you monitor, grouped by account.
- **Keywords & campaigns:** track keywords per market and bundle them into campaigns.
- **Analytics:** campaign results, date ranges, saved queries, hourly distributions and keyword aggregates.
- **Reviews, rankings & competitors:** store and query reviews, reviewers, search rankings and competitor links.
- **Crawlers (Sidekiq jobs):**
  - `PostWorker` / `BlogFinder` read an organization's RSS/Atom feed and store the latest post.
  - `WebserverDetector` records the site's platform (the `generator` meta tag, e.g. WordPress).
  - `MagicClass` extracts contact emails, descriptions and mobile viewport info from websites.
- **JSON API (`/api/v1`)** for partners to manage accounts, organizations, keywords, campaigns, analytics and social publishing.
- **Social & search integrations:** Facebook, Instagram, X, YouTube, Foursquare, Yelp and web/news search (see [Integrations](#integrations)).
- **Web app:** sign up and sign in with email or with Google, Facebook, X/Twitter or Microsoft accounts.
- **Admin console (`/admin`):** ActiveAdmin for organizations, campaigns, keywords, rankings and admin users, plus the Sidekiq dashboard at `/admin/sidekiq`.

## Stack

Ruby 3.3 · Rails 8.0 · PostgreSQL 14+ · Redis 7 · Sidekiq 7 · Devise/OmniAuth · ActiveAdmin · Sprockets

## Quick start (Docker)

```sh
cp .env.example .env          # optional: add OAuth keys, SMTP, etc.
docker compose up --build
```

This starts the web app on http://localhost:3000, a Sidekiq worker, PostgreSQL and Redis.
The database is created and migrated automatically.

## Local development

Requirements: Ruby 3.2+, PostgreSQL, Redis, and Node.js (used by ExecJS to minify assets).

```sh
bin/setup                     # installs gems, creates .env, prepares the database
bin/rails db:seed             # creates admin@example.com / password and prints an API token
bin/rails server              # http://localhost:3000
bundle exec sidekiq           # background jobs
```

`DATABASE_URL` and `REDIS_URL` in `.env` point the app at your services.

## Configuration

All configuration comes from environment variables; nothing secret is stored in the repository.
See [`.env.example`](.env.example) for the full list:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL`, `REDIS_URL` | PostgreSQL and Redis connections |
| `SECRET_KEY_BASE` | Required in production (`bin/rails secret`) |
| `APP_HOST`, `MAILER_SENDER` | Host used in emails and the sender address |
| `SMTP_*` | Outgoing mail in production |
| `EXCEPTION_RECIPIENTS` | Email addresses that receive error reports |
| `GOOGLE_*`, `FACEBOOK_*`, `TWITTER_*`, `MICROSOFT_*` | Social login credentials |
| `RAILS_FORCE_SSL`, `RAILS_ASSUME_SSL` | Set to `false` when not behind a TLS proxy |

## API

The API returns JSON by default; no `.json` suffix is needed. Each API partner (`ApiPartner`) has a
token, which you send as a bearer token (or as a `token` parameter):

```sh
curl -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/v1/accounts

curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
     -d '{"account":{"name":"Acme"}}' http://localhost:3000/api/v1/accounts
```

Partners only see the accounts they own and the data under them. List endpoints paginate with HTTP Range headers
(`Range-Unit: items`, `Range: 0-99`) and return `Content-Range` and `Link` headers. See `config/routes.rb` for every endpoint.

## Tests

```sh
bundle exec rspec
```

The suite covers the web pages, sign-in (including OAuth), the admin console, API authentication and
data access, the crawlers, and every integration (external APIs are stubbed with WebMock; Redis is required). CI runs it on every push (`.github/workflows/ci.yml`).

## Integrations

Each integration is enabled by its environment variable (see `.env.example`); jobs run on Sidekiq.

| Area | Provider / library | What Apphera does | Config |
| --- | --- | --- | --- |
| Facebook Pages | Graph API v26 via `koala` | Post to Pages (text, link, photo, scheduled), read feeds & comments, comment, reply, delete, page settings, store user & Page tokens (long-lived exchange) | `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` |
| Facebook search | Graph API `pages/search` | Find Pages matching a keyword, scored with the sentiment lexicon | needs the *Page Public Metadata Access* feature |
| Instagram | Instagram Graph API via `koala` | Collect recent public media for a keyword's hashtag | `INSTAGRAM_BUSINESS_ACCOUNT_ID`, `INSTAGRAM_ACCESS_TOKEN` |
| Messenger | Send API via `koala` | `rake messenger:send` / `messenger:profile` | `FACEBOOK_PAGE_ACCESS_TOKEN` |
| X / Twitter | X API v2 via `x` (OAuth 1.0a) | Post, reply, retweet, read the home timeline; per-partner app keys and per-user tokens | stored through `/api/v1/twitter/...` |
| Tweet analytics | Apphera Twitter ingestion service | Stored-tweet search, analytics, follower stats | `APPHERA_TWITTER_API`, `APPHERA_TWITTER_API_KEY` |
| Web & news search | Brave Search API | Keyword rankings per market, news, an organization's web presence and review-site listings, competitor discovery | `BRAVE_SEARCH_API_KEY` |
| Places | Foursquare Places API | Venues around an organization | `FOURSQUARE_SERVICE_KEY` |
| Video | YouTube Data API v3 (`google-apis-youtube_v3`) | Videos and statistics per keyword | `YOUTUBE_API_KEY` |
| Local businesses | Yelp Fusion API | Business search (`GET /api/v1/yelp`) | `YELP_API_KEY` |
| Sentiment | `classifier-reborn` (Redis) + word lexicon | Train/classify text (`/senti`, `/behavior`), lexicon scoring (`/sentiments`) | uses `REDIS_URL` |

Some providers' APIs have changed, which limits what Apphera can offer:

- Facebook no longer allows posting to personal timelines or searching public posts. Apphera posts to Pages and searches Pages instead.
- Foursquare no longer reports checkin or user counts. Apphera records tip counts when your plan includes them.
- Google+ was shut down in 2019, so its endpoints return `410 Gone`.
- Zomato no longer has a public API, so the review crawl endpoint returns `501`.
- Yelp, X and Brave are paid APIs.

## License

GNU Affero General Public License v3 (AGPL-3.0), which also applies to software-as-a-service use.
