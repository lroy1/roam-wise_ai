# Roamwise AI

A personal, independent travel advisor: finds the best whole trip for the money, shows where every price came from, and keeps watching.

**Status: Milestone 0.** There is no app yet. This repository holds the design and a check that tells us whether the travel data is good enough to build on.

| Read | For |
|---|---|
| [PRODUCT.md](PRODUCT.md) | What we are building, and what we are not |
| [INTEGRATIONS.md](INTEGRATIONS.md) | Which travel data is really available, cost and limits |
| [ARCHITECTURE.md](ARCHITECTURE.md) | How it works, database, monthly cost |
| [ROADMAP.md](ROADMAP.md) | Milestones and what "done" means |
| [DECISIONS.md](DECISIONS.md) | Choices made and why |
| [PROGRESS.md](PROGRESS.md) | Where things stand |

## Accounts

### Now, for the data check

| Account | Get | Cost | Notes |
|---|---|---|---|
| [Claude Console](https://platform.claude.com) | API key | Pay as you go | **Your Claude Pro plan does [not include this](https://support.claude.com/en/articles/9876003).** Add a small balance, turn off auto-reload and set a monthly limit |
| [Nuitee Connect](https://connect.nuitee.com) | **Production** API key | Free for hotel searches | Hotels and villas. Needs a card on file for a production key. The sandbox key works but returns test rates |
| [Amadeus Travel Builder](https://eu1.ironcladapp.com/public-launch/6aaa463f6f95614fe0f6db9d) | API key by email | Free beta | **Optional.** Limited seats, so apply early. Read the terms on the form for rules on storing prices and scheduled checks |
| [Ignav](https://ignav.com/signup) | API key | 1,000 free requests, no card | Flights and open-destination search |
| [Parallel](https://platform.parallel.ai) | API key | $5 credit a month with a card on file | **Optional.** Second opinion on hotels and Mallorca rentals. Use above the credit is charged to the card |

### Later

| When | Account | Cost |
|---|---|---|
| Milestone 1 | Supabase project; Azure subscription (Container Apps); GitHub (you have it) | Free tiers |
| Milestone 3 | Resend, plus a domain you own for sending email | Free, plus the domain |
| Milestone 4 | Google Cloud project with Places and Routes enabled | Free allowance; needs billing on. Set daily quotas |

Do not wait for Amadeus: run the check without it and add the key when it arrives. You do not need SerpApi, Skyscanner, Booking.com, Expedia or Duffel.

## Run the data check on your Mac

In Terminal:

```bash
node -v        # needs v22.9 or newer. If older or missing: brew install node
git clone https://github.com/lroy1/roam-wise_ai.git
cd roam-wise_ai
npm install
cp .env.example .env
open -e .env   # paste your keys after the = signs, save, close
npm run feasibility
```

It uses at most 12 of your free Ignav requests, 5 Amadeus searches, 2 Nuitee searches, 6 Parallel searches (about $0.03, only if you add that key) and well under $0.50 of Claude, and books nothing. Checks without a key are skipped. To see what it will do first: `npm run feasibility:plan`.

It ends with **GO** or **NOT YET** and saves `feasibility/results/latest.md`. Your keys are never written there, so it is safe to paste back to Claude. Git ignores both that folder and `.env`.

| Message | Meaning |
|---|---|
| `HTTP 401` | Key is wrong or has a stray space |
| `HTTP 429` | Monthly or hourly limit reached |
| `SKIPPED` | That key is empty in `.env` |

## Tests

```bash
npm test                    # the data check, using invented data
./docs/database/test.sh     # the database design; needs Docker Desktop running
```
