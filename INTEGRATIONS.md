# Integrations

Checked against provider pages on 2026-12-28. "Checked" means the documentation was read. **No provider has been called live yet**; that is what `npm run feasibility` is for.

## Verdict

The product is feasible for one person at low cost, with one structural weakness: **no official, self-serve API gives an individual live flight prices across airlines for comparison.** Every route to that data has a catch. The design therefore treats flight data as replaceable and never lets one provider become the product.

## Matrix

| Provider | Gives us | Individual access | Cost | Main catch | Use |
|---|---|---|---|---|---|
| [SerpApi](https://serpapi.com/pricing) | Google Flights (multi-airport, multi-city, bags, price history), Google Hotels, vacation rentals, Travel Explore | Self-serve | 250 searches/mo free, then $25 for 1,000 | Scrapes Google. See "SerpApi risk" | **Yes, personal phase only** |
| [Nuitee Connect](https://docs.nuitee.com/docs/faq) (was LiteAPI) | Contracted hotel rates, tax breakdown, cancellation terms, reviews with sentiment | Self-serve; production key needs a card on file | Rates free within 5,000 searches per booking and fair use; place lookup $0.01 | You can only buy its rate through Nuitee, not on a normal website | **Yes: availability check and price benchmark** |
| [Parallel Flights](https://docs.parallel.ai/api-reference/search/flight-search) | One-way and round-trip fares with airline links | Self-serve | $5 per 1,000 | No multi-city or baggage; its docs do not name the data source; some results have no price | **Yes: second opinion on fares** |
| [Claude API](https://platform.claude.com/docs/en/about-claude/pricing) web search and fetch | Deals, restaurants, events, policies, with source links | Self-serve | $10 per 1,000 searches plus tokens; fetch is tokens only | Finds advertised offers, not live inventory | **Yes** |
| [Google Places and Routes](https://developers.google.com/maps/billing-and-pricing/pricing) | Opening hours, ratings, travel times | Self-serve, billing account | Free per month: 10,000 basic, 5,000 Pro, 1,000 Enterprise calls per product | Names, addresses and reviews may not be saved; must not sit beside a non-Google map | **Yes, from Milestone 4** |
| [Frankfurter](https://frankfurter.dev/) | Reference exchange rates | No key | Free | Published once or a few times a day, not card rates | **Yes** |
| [Resend](https://resend.com/pricing.md) | Email alerts | Self-serve | 3,000/mo free, 100/day | | **Yes, from Milestone 3** |
| [Duffel](https://duffel.com/pricing) | Bookable airline fares | Test mode self-serve; live needs business verification | $3 per order; $0.005 per search over 1,500 per booking | [Agreement](https://duffel.com/services-agreement) bars metasearch use and is for "business operations" | Later, only if we sell tickets |
| [Nuitee Flights](https://docs.nuitee.com/docs/getting-access-to-flights) | Bookable fares | Sandbox yes; production on request | EUR 0.005 per search over 1,500 per booking | They may ask for use case and traffic | Later candidate |
| [Travelpayouts data API](https://support.travelpayouts.com/hc/en-us/articles/203956163-Aviasales-Data-API) | Cached fares other people found | Self-serve token | Free | 2 to 7 days old, so never a live price | Optional idea source |
| [Viator](https://partnerresources.viator.com/travel-commerce/affiliate/basic-access/golden-path/) | Tours, spa and boat experiences | Affiliate account | Not stated on the pages read | Affiliate relationship; must never affect ranking | Evaluate in Milestone 4 |
| [Tripadvisor Content](https://tripadvisor-content-api.readme.io/reference/faq) | Reviews | Self-serve | 5,000 calls/mo free | [Terms](https://docs.terra.tripadvisor.com/docs/api-master-terms) allow AI use only for internal, non-commercial grounding | No |
| [Amadeus Self-Service](https://www.phocuswire.com/amadeus-shut-down-self-service-apis-portal-developers) | | **Closed 17 July 2026** | | Enterprise only now | No |
| [Skyscanner](https://www.partners.skyscanner.net/contact/travel-api) | | No: 100,000 monthly users minimum | | Excludes non-commercial individuals | No |
| [Booking.com Demand](https://developers.booking.com/demand/docs/getting-started/prerequisites) | | No: managed affiliate partners only | | | No |
| [Expedia Rapid](https://partner.expediagroup.com/en-us/join-us/rapid-api) | | Reviewed case by case | | | Not for the MVP |
| Kiwi Tequila | | No: [reported](https://parallel.ai/articles/flight-search-api) invitation only since May 2024 | | Secondary source | No |

Many tutorials still recommend Amadeus. They are out of date.

## SerpApi risk

Approved by Lavanya on 2026-12-28 **for personal use only** ([DECISIONS.md](DECISIONS.md), D3).

- It collects Google results by scraping, which strains our "respect provider terms" rule. We are choosing this knowingly.
- Google sued SerpApi in December 2025. Two complaints were dismissed, and Google dropped the case on 17 December 2026 **without prejudice**, so it can sue again ([report](https://ppc.land/google-drops-its-serpapi-lawsuit-after-363-days-and-two-dismissals/)).
- SerpApi's [legal shield](https://serpapi.com/us-legal-shield) starts at the $150 Production plan and never covers how we use the data. Its pricing page lists the shield on every plan; the shield page itself says otherwise, so assume we are not covered.
- `provider_configs.allowed_modes` marks it `personal`. Code must refuse to use it when `APP_MODE=commercial`.

## The hotel booking trap

A Nuitee rate can be real and available yet impossible for you to buy at that price on any website, because it is sold through Nuitee's own booking flow. So:

- Google Hotels results and the hotel's own site provide the **bookable** price and link.
- Nuitee confirms availability, refund terms and fees, and shows whether the public price looks fair.
- Offers carry `bookable_by_user`. A benchmark rate is never shown as something you can book.
- Rates below Nuitee's suggested selling price [must not be public](https://docs.nuitee.com/docs/revenue-management-and-commission), so they stay behind login.

## What each scenario can and cannot get

| Need | Source | Confidence before testing |
|---|---|---|
| NYC flights, 4 airports in one search | SerpApi | High. Risk: Chicago crowds out Appleton and Green Bay, so we re-search any missing airport |
| Manhattan hotel, all-in total | Google Hotels, checked with Nuitee | High. A [city rule](https://www.nyc.gov/site/dca/news/007-26/mamdani-administration-bans-hotel-hidden-fees-and-unexpected-credit-card-holds) in force since 21 February 2026 requires total prices including mandatory fees |
| Chicago to Barcelona, home from Mallorca | SerpApi multi-city | Medium. Second leg needs a follow-up search |
| Mallorca villa, private pool, 3 separate beds | Google Hotels vacation rentals | **Low for beds.** Bedroom count is filterable; "three separate beds" must be confirmed on the listing |
| Barcelona to Mallorca ferry | Web search and operator sites | Medium. About 6.5 to 8.5 h to Palma ([Ferryhopper](https://www.ferryhopper.com/en/ferry-routes/direct/ferry-barcelona-mallorca)). No API |
| "Where can we go for $2,500?" | SerpApi Travel Explore | Medium. Its open-date search covers only the next 6 months |
| Universal Orlando tickets and packages | Web research on official pages | **Advertised prices only.** No accessible API found |
| Cancun all-inclusive | Hotel rates filtered by meal plan, plus web research | Medium for rooms, **low for flight-inclusive packages**. Member-only sites such as Costco Travel stay off limits |
| Promo codes | Web search | Finding: medium. **Proving a code works: not automatable.** Only a checkout proves it |

## Search arithmetic

SerpApi counts each step separately. A round trip takes one search for outbound options, one more for the return, and one more for booking links and bags.

| Work | Searches |
|---|---|
| One NYC research run: 1 to 3 outbound, 3 x 2 follow-ups, 1 hotel list, 5 hotel details | 13 to 15 |
| One daily watch, per month | about 30 |

The free 250 covers roughly **four daily watches and eight full runs a month**. Checking a trip that is six months away every 2 to 3 days instead of daily stretches it further.

## Storage rules

| Source | Keep | Do not keep |
|---|---|---|
| Google Places / Routes | Place ID; coordinates for 30 days | Names, addresses, reviews, hours |
| SerpApi | Normalised price facts, link, time | Raw payloads past 31 days (our rule, matching their own retention) |
| Nuitee | Our price observations | Raw payloads; confirm hotel-content caching terms before storing content |
| Web pages | Link, title, excerpt up to 600 characters | Full articles |

Reviews labelled as coming from Tripadvisor inside Nuitee are not sent to Claude until the licence is confirmed. Use Nuitee's own sentiment scores instead.

## Not verified

- Live quality, coverage and price accuracy of every provider above.
- Whether a SerpApi price covers the whole party or one traveler. The docs do not say. The feasibility check tests it.
- Whether the date-grid (Flights Calendar) search costs one credit.
- Current Google Maps terms on passing Places data to an AI model as input. The terms ban training and most storage and do not mention prompts. Re-read before Milestone 4.
