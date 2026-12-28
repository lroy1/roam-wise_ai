# Integrations

Checked against provider pages on 2026-12-28. "Checked" means the documentation was read. **No provider has been called live yet**; that is what `npm run feasibility` is for.

## Verdict

The product is feasible for one person at low cost. **Flight data has a catch everywhere:** the one official free source (Amadeus Travel Builder) is a limited beta covering 22 airlines, and the wide-coverage sources either scrape Google or do not say where their fares come from. So we combine them, treat each as replaceable, and never let one become the product.

**Order of use for flights:** Amadeus Travel Builder first if you get a key, Ignav to fill the gaps (American, and airports Amadeus misses), SerpApi only as a cross-check. **SerpApi is still needed** for villas, open-destination search and hotel prices with booking links.

## Matrix

| Provider | Gives us | Individual access | Cost | Main catch | Use |
|---|---|---|---|---|---|
| [SerpApi](https://serpapi.com/pricing) | Google Flights (multi-airport, multi-city, bags, price history), Google Hotels, vacation rentals, Travel Explore | Self-serve | 250 searches/mo free, then $25 for 1,000 | Scrapes Google. See "SerpApi risk" | **Yes, personal phase only** |
| [Amadeus Travel Builder](https://github.com/AmadeusITGroup/amadeus-travel-toolkit/tree/main/plugins/amadeus-travel-builder) | Live fares, multi-city, included checked bags, airline links; also tours and activities | Request form; [limited beta seats](https://amadeus.com/en/engineering-blog/articles/amadeus-travel-builder-plugin-claude-code) | Free, limits not published | [22 airlines](https://github.com/AmadeusITGroup/amadeus-travel-toolkit/blob/main/plugins/amadeus-travel-builder/skills/flight-search/references/merchants.md): Delta and United yes; American, Southwest, Allegiant, Iberia, Lufthansa no. "No monetization opportunity" today | **Yes, first choice if accepted** |
| [Ignav](https://ignav.com/pricing) | Live fares, [multi-city up to 4 legs](https://ignav.com/docs/search), bag costs, booking links | Self-serve, no card | 1,000 requests free once, then $2 per 1,000 | Does not say where fares come from or list its airlines. Small vendor, no company details in its [terms](https://ignav.com/terms) | **Yes, fills the gaps** |
| [Nuitee Connect](https://docs.nuitee.com/docs/faq) (was LiteAPI) | Contracted hotel rates, tax breakdown, cancellation terms, reviews with sentiment | Self-serve; production key needs a card on file | Rates free within 5,000 searches per booking and fair use; place lookup $0.01 | You can only buy its rate through Nuitee, not on a normal website | **Yes: availability check and price benchmark** |
| [Parallel Flights](https://docs.parallel.ai/api-reference/search/flight-search) | One-way and round-trip fares with airline links | Self-serve | $5 per 1,000 | No multi-city or baggage; its docs do not name the data source; some results have no price | Not now: Ignav does more for less |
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

## Amadeus Travel Builder and Ignav

Checked 2026-12-28 from documentation only; neither has been called.

- **This is not the old Amadeus Self-Service API**, which closed in July. It is a new, separate beta with its own key.
- **Price comparison:** Amadeus's own documentation describes the flight search as for "a flight comparison feature" and "fare aggregation tooling". The binding terms sit behind the request form and have **not been read**. Read them before accepting, looking for limits on storing prices and on scheduled checks.
- **Appleton and Green Bay:** Delta and United serve both ([Appleton traffic report](https://atwairport.com/wp-content/uploads/2026/09/July-Airline-Statistics_2026.pdf), [Green Bay routes](https://www.flightconnections.com/flights-to-green-bay-grb)), so Amadeus should return something from each. It would miss American at both, and Allegiant, the largest airline at Appleton.
- **Ignav's terms** let us store and publish returned fares and only bar reselling the API itself. But with an undisclosed source we cannot tell whether it is any cleaner than SerpApi, so it gets the same personal-only switch until they answer that question.
- Neither searches several home airports in one request, so four airports cost four requests.

## Why not have an AI agent browse the sites?

- **It breaks the rules we set.** Google's [terms](https://policies.google.com/terms?hl=en-US) bar automated access that ignores its robots instructions. Travel sites also use bot checks, which we do not bypass.
- **Airlines are reacting.** United's contract of 11 November 2026 [bars AI agents from making or changing tickets](https://ppc.land/united-bans-ai-agents-from-buying-its-tickets-seats-and-upgrades/) and lets it cancel such bookings. Reports read it as still allowing price searches. We only link out, and you book yourself.
- **It costs more and is less reliable.** Each page read uses AI tokens, layouts change, and a misread price looks just like a real one. An API call is a fraction of a cent and returns a labelled number.
- **Where agents do belong:** open-web research on deals, restaurants, events and policies. That is already in the design.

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
| NYC flights from 4 airports | Amadeus and Ignav, checked with SerpApi | High. No single source covers every airline |
| Manhattan hotel, all-in total | Google Hotels, checked with Nuitee | High. A [city rule](https://www.nyc.gov/site/dca/news/007-26/mamdani-administration-bans-hotel-hidden-fees-and-unexpected-credit-card-holds) in force since 21 February 2026 requires total prices including mandatory fees |
| Chicago to Barcelona, home from Mallorca | Amadeus and Ignav, SerpApi as backup | Medium. Amadeus says some airlines return no booking link for these trips |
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

Those figures assume SerpApi does everything. With flights on Amadeus or Ignav, a run needs about 6 SerpApi searches and flight watches need none. Ignav's 1,000 free requests cover about 100 to 200 runs, or one daily watch for almost three years; after that a daily watch costs about 6 cents a month.

On SerpApi alone, the free 250 covers roughly **four daily watches and eight full runs a month**. Checking a trip that is six months away every 2 to 3 days instead of daily stretches it further.

## Storage rules

| Source | Keep | Do not keep |
|---|---|---|
| Google Places / Routes | Place ID; coordinates for 30 days | Names, addresses, reviews, hours |
| SerpApi | Normalised price facts, link, time | Raw payloads past 31 days (our rule, matching their own retention) |
| Ignav | Fares, indefinitely per its terms | |
| Amadeus Travel Builder | Undecided until its terms are read. Its docs advise searching again instead of storing | |
| Nuitee | Our price observations | Raw payloads; confirm hotel-content caching terms before storing content |
| Web pages | Link, title, excerpt up to 600 characters | Full articles |

Reviews labelled as coming from Tripadvisor inside Nuitee are not sent to Claude until the licence is confirmed. Use Nuitee's own sentiment scores instead.

## Not verified

- Amadeus Travel Builder: its terms, usage limits, and whether a seat is still open.
- Ignav: data source, airline list, and who runs it.
- Live quality, coverage and price accuracy of every provider above.
- Whether a SerpApi price covers the whole party or one traveler. The docs do not say. The feasibility check tests it.
- Whether the date-grid (Flights Calendar) search costs one credit.
- Current Google Maps terms on passing Places data to an AI model as input. The terms ban training and most storage and do not mention prompts. Re-read before Milestone 4.
