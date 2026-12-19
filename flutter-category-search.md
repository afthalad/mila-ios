# Category search, new categories and the what's-new popup — Flutter spec

What the `category-store-filter` branch adds to the iOS app (commits `2da6677` → `4255bd0`), written so the same behaviour can be built in Flutter. Source of truth for the data is `PricePilot/ProductCategory.swift` and `PricePilot/Models.swift`.

## Why the change

Before: tapping a category fired an immediate search for a random keyword, against all 58 stores.
After: tapping a category opens a page of popular products for it, and a search started there only queries the stores that sell that category. Fewer stores means a faster result.

## 1. Categories

27 browsable categories plus an `all` sentinel. Order matters — the cover sheet is indexed by it.

```
laptops, phones, tablets, monitors,
desktops, components, gaming, cameras,
audio, televisions, smartwatches, wearables,
appliances, kitchen, home, furniture,
beauty, fashion, shoes, sports,
bicycles, automobile, books, toys,
pets, baby, tools,
all
```

New in this branch: `pets`, `baby`, `tools`. `auto` was renamed to `automobile` and its product list widened (engine oil, car battery, wiper blade, car shampoo added).

Each category carries:

- `name` — the display string, also the localization key.
- `stores` — the retailers to query.
- `popularProducts` — the list shown on the category page; tapping one searches it.
- `titleHints` — words that must appear in a result title, to keep a monitor out of a laptop search.

## 2. Stores per category

Reusable groups:

```
computers   = [laptopLK, nanotek, gameStreet, chama, incotech, myTechPoint, clickMart]
appleShops  = [idealz, appleAsia, appleMe, simplyTek]
electronics = [abans, singer, softlogic, singhagiri]
marketplaces= [daraz, kapruka, wasi, wish]
phoneStores = [lifeMobile, idealz, doctorMobile, geniusMobile, celltronics,
               appleAsia, smartMobile, simplyTek, appleMe, techmart]
```

| Category | Stores |
|---|---|
| laptops, desktops | computers + appleShops + electronics + marketplaces |
| monitors, components | computers + marketplaces |
| phones, tablets, smartwatches, wearables | phoneStores + electronics + marketplaces + clickMart |
| gaming | computers + gameInk + electronics + marketplaces |
| cameras | cameraStores + electronics + marketplaces |
| audio | phoneStores + computers + electronics + marketplaces |
| televisions, appliances, kitchen, home, furniture | electronics + marketplaces + clickMart |
| beauty | beautyStores + odel + daraz + kapruka |
| fashion | fashionStores + daraz + kapruka |
| shoes | shoeStores + odel + daraz |
| sports | sportsStores + daraz + kapruka |
| bicycles | sportsStores + singer + abans + daraz + kapruka |
| automobile | greasemonkey + maxbo + elecshop + electronics + marketplaces |
| books | vijithaYapa + kapruka + daraz |
| toys | toyshop + kapruka + daraz + wish |
| pets | petStores + kapruka + daraz |
| baby | babyStores + kapruka + daraz + wish |
| tools | maxbo + elecshop + marketplaces |
| all | every retailer |

The list is de-duplicated while keeping first-seen order. In Dart:

```dart
List<Retailer> get stores {
  final seen = <Retailer>{};
  return _storesFor(this).where(seen.add).toList();
}
```

## 3. New retailers

Nine stores were added. `platform` decides which scraper runs.

| Retailer | Display name | Host | Platform |
|---|---|---|---|
| greasemonkey | Greasemonkey | greasemonkey.lk | WooCommerce |
| maxbo | Maxbo | maxbo.lk | WooCommerce |
| elecshop | Elecshop | elecshop.lk | WooCommerce |
| myPets | MyPets.lk | mypets.lk | Shopify |
| petmart | Petmart | petmart.lk | Shopify |
| petBay | PetBay | petbay.lk | Shopify |
| babyKingdom | Baby Kingdom | babykingdom.lk | Shopify |
| babyCare | BabyCare.lk | babycare.lk | WooCommerce |
| kidzCare | KidzCare | kidzcare.lk | WooCommerce |

Groups: `petStores = [myPets, petmart, petBay]`, `babyStores = [babyKingdom, babyCare, kidzCare]`. All nine are "focused" stores (narrow catalogs, matched less strictly), plus `greasemonkey`.

Each store needs a square icon asset, as `assets/store_icons/<name>.png`.

## 4. Popular products for the new categories

```
pets:  royal canin, pedigree dog food, whiskas cat food, drools,
       cat litter, dog shampoo, dog leash, cat toy
baby:  baby stroller, baby diapers, baby car seat, feeding bottle,
       baby walker, baby carrier, baby wipes, high chair
tools: cordless drill, angle grinder, impact drill, tool kit,
       jigsaw, pressure washer, multimeter, screwdriver set
automobile: engine oil, car battery, 70mai dash cam, tyre inflator, jump starter,
       car shampoo, car vacuum cleaner, motorbike helmet, car phone holder, wiper blade
```

Title hints for the new ones:

```
pets:  pet, dog, cat, puppy, kitten, bird, fish, litter, leash, collar
baby:  baby, infant, toddler, newborn, diaper, stroller, pram, feeding, walker, nursery
tools: drill, grinder, saw, tool, wrench, spanner, screwdriver, hammer,
       multimeter, washer, blower, sander, welding
automobile: car, auto, vehicle, motor, bike, headlight, tyre, tire, battery, engine,
       oil, wiper, helmet, dash cam, inflator, jump starter, holder
```

The rest are unchanged — copy them from `ProductCategory.swift`.

## 5. Screens and flow

**Home**
- Hero, search field, then a draggable sheet with recent searches and the category grid (3 columns, 6 visible, "See all" expands).
- Section subtitle: *For faster search, select a category*.
- Typing in the home field and submitting searches **all** stores (`category = all`).
- Tapping a category cover **navigates** to the category page. It does not search.

**Category page** (`CategoryView.swift`)
- Large title = category name, standard back button.
- Its own search field, placeholder *Search in {category}*, submitting searches that term within the category's stores.
- A "Popular" list of that category's products; each row is a magnifier icon, the product name, a chevron. Tapping searches it.
- Rows animate in with a staggered appear animation.

**Results**
- Unchanged, except ordering: out-of-stock offers now sort **after** every in-stock offer, and only then by price.

```dart
offers.sort((a, b) {
  final aOut = a.stock == Stock.outOfStock, bOut = b.stock == Stock.outOfStock;
  if (aOut != bOut) return aOut ? 1 : -1;
  return comparePrice(a, b);
});
```

- Progress text reads `{completed} of {stores.length} stores checked`, where `stores` is the category's list, not all 58.
- Cancelling a search returns to the category page it was started from and clears the typed term.
- Leaving results for home resets the category to `all`.

## 6. Covers

- Most covers are cropped from one sprite sheet, `assets/images/covers.png`, 1536×1024, a 6-column grid of 256px cells indexed by the category's position in the enum.
- A category may instead have its own image, `assets/images/cover_<name>.png`. Pets, Baby and Tools use this (512×512 PNG, CC0 photos).
- Lookup order: own image, then the sheet cell if the index fits, otherwise an icon fallback — a tinted square with a symbol (`pets` → paw, `baby` → stroller, `tools` → wrench, default → bag).
- Read the sheet's row count from its height rather than hard-coding it, so a taller sheet needs no code change.
- Cover tile: square image, 22px continuous corner radius, 1px border, label below, one line, shrink to 0.7 if needed.

## 7. What's-new popup

Shown over the home screen on first launch after an update, dimmed backdrop, tap outside to dismiss.

Three slides in a `PageView` with custom dots (active dot is a 22×8 capsule, others 8×8 circles):

1. Badge **NEW** (green), title *Faster category search*, text *Tap a category to see popular products. Mila searches only the stores that sell them, so you get results faster.*, picture: the Phones, Laptops and TVs covers.
2. Badge **NEW** (green), title *New categories*, text *Now you can also compare prices for Automobile, Pets, Baby and Tools, with new stores for each.*, picture: the Automobile, Pets, Baby and Tools covers.
3. Badge **TIP** (yellow), no title, text *Want the exact product and the real lowest price? We recommend typing its exact name.*, picture: a bad query note, a sketched arrow, a good query note.

Primary button reads *Next*, and *Got it* on the last slide; *Got it* marks it seen. A *Close* text button below dismisses without marking.

Persist with `shared_preferences`, key `mila.tips.whatsNew.seen`. Change the key to show it again after a future update.

## 8. Home footer

A single bar pinned to the bottom of the category sheet, inside the safe area: *Updated at: {time}* on the left, the savings total on the right when it is above zero. Background is a blur (`BackdropFilter`, equivalent of `.ultraThinMaterial`) with no border, so the grid scrolls under it instead of being cut by a hard line.

## 9. Localization

Three languages: English, Sinhala, Tamil. New keys this branch adds:

```
Automobile, Pets, Baby, Tools
Popular, Search in %@, Search this product, Search selected stores
For faster search, select a category
Faster category search
Tap a category to see popular products. Mila searches only the stores that sell them, so you get results faster.
New categories
Now you can also compare prices for Automobile, Pets, Baby and Tools, with new stores for each.
NEW, Next, Got it
Hang on! Mila is still checking stores for the lowest price.
```

Take the Sinhala and Tamil values from `PricePilot/Localizable.xcstrings`.

## 10. Suggested Flutter layout

```
lib/
  models/retailer.dart          enum, display name, host, platform, focused
  models/product_category.dart  enum, name, stores, popularProducts, titleHints
  data/category_covers.dart     sheet cropping and per-category image lookup
  screens/home_screen.dart      hero, sheet, grid, footer
  screens/category_screen.dart  search field and popular list
  screens/results_screen.dart   offers, sorting, progress
  widgets/category_cover.dart
  widgets/whats_new_sheet.dart
  services/search_service.dart  one client for every store request
  services/tip_prompt.dart      shared_preferences flag
```

Keep every store request going through the one client, so headers, timeouts and error handling live in a single place.

## 12. Analytics — PostHog

The iOS app on this branch sends events to PostHog. Mirror the same event names in Flutter so one dashboard covers both apps.

No database and no accounts: the SDK makes an anonymous id per install. Person profiles are turned off, so every event is anonymous, which is also the cheaper rate past the free 1M events a month.

**Setup**

```dart
await Posthog().setup(PostHogConfig(apiKey)
  ..host = 'https://eu.i.posthog.com'
  ..personProfiles = PostHogPersonProfiles.never);
```

Read the key from `--dart-define=POSTHOG_API_KEY=...`, never hard-coded. If the key is missing, skip setup and let the app run without analytics — that is what the iOS side does, so debug builds stay out of the data.

On iOS the same two values come from the `PostHogApiKey` and `PostHogHost` keys in `Info.plist`, which read the `POSTHOG_API_KEY` and `POSTHOG_HOST` build settings.

**Events**

| Event | Properties | Fired when |
|---|---|---|
| `search` | `category`, `stores` | a search starts, from anywhere |
| `search_finished` | `category`, `offers` | the last store answers |
| `search_cancelled` | `category`, `checked` | the user backs out mid-search |
| `category_opened` | `category` | a category cover is tapped on home |
| `popular_product_tapped` | `category`, `product` | a row on the category page is tapped |
| `category_search_typed` | `category` | a term is typed on the category page |
| `offer_opened` | `store`, `lowest` | an offer sheet is opened |
| `whats_new_finished` | — | the popup is completed with *Got it* |

`category` is the enum name, `stores` the number queried. Never send the raw search term — `product` is only sent for the fixed popular-product list, which contains no user input.

**What the numbers answer**

- Searches per day and per category: the `search` event count.
- Whether the new flow is used: a funnel of `category_opened` → `popular_product_tapped` → `offer_opened`.
- Whether the store filter helps: `stores` on `search` against time to `search_finished`.
- Dead categories: ones that never appear in `category_opened`.

**Feedback**

Surveys are turned on in the SDK config, so feedback needs no form and no backend. The about sheet has a **Feedback** button next to LinkedIn and Email: it closes the sheet and captures `feedback_requested`. In PostHog, build a survey with that event as its trigger and it appears over the home screen.

| Event | Fired when |
|---|---|
| `feedback_requested` | the Feedback button in the about sheet is tapped |

The same button belongs in the Flutter app, with `surveys` enabled in its config.

A public board with voting is not part of PostHog; use Featurebase or Canny if you want users to upvote each other's requests.

Declare analytics in the App Store privacy answers either way.

## 11. Checks before calling it done

- A search from the home field still hits all stores; a search from a category page hits only that category's list, and the progress count matches.
- Out-of-stock offers appear after in-stock ones at every sort order.
- Pets, Baby and Tools show photos, not icons; every other cover still matches its label.
- The popup appears once on a fresh install, all three slides swipe, and it stays away after *Got it* and a restart.
- All new strings render in Sinhala and Tamil.
- Events reach PostHog from a build with a key, and the app runs normally with no key set.
