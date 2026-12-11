# PricePilot — Sri Lankan product price comparison

SwiftUI iOS 17+ source project. Open `PricePilot.xcodeproj` in Xcode. The project uses SwiftSoup via Swift Package Manager, SwiftData for search history and result cache, URLSession for HTML responses, and a WKWebView fallback for Chama's client-rendered search page. No backend is required.

## Retailers

| Store | Search page template | Example product | Search handling |
| --- | --- | --- | --- |
| Laptop.lk | `https://laptop.lk/search?q={query}&type=product` | `https://laptop.lk/products/asus-tuf-gaming-a15-fa506ncq-ryzen-7` | URLSession + SwiftSoup; product cards and variant availability |
| Nanotek | `https://www.nanotek.lk/search?q={query}` | `https://www.nanotek.lk/product/asus-tuf-gaming-a15-2026-fa506ncq-ryzen-7-rtx-3050` | URLSession + SwiftSoup; `li.ty-catPage-productListItem` |
| GameStreet | `https://www.gamestreet.lk/search.php?searchText={query}` | `https://www.gamestreet.lk/product_view.php?pid=MjM4Ng%3D%3D` | URLSession + SwiftSoup; `.product_title` and `.redPrice` |
| Chama Computers | `https://www.chamacomputers.lk/search?query={query}` | `https://www.chamacomputers.lk/products/laptops/asus%20tuf%20gaming%20a15%20fa507nu%20%7C%20ryzen%207-7735hs%20%7C%20rtx%204050%206gb%20%7C%2016gb%20ram%20%7C%20512gb%20nvme%20%7C%2015.6%22%20fhd%20144hz%20%7C%20win%2011` | WKWebView waits for `h3 a[href*='/products/']`, then SwiftSoup |
| Incotech | `https://incotech.lk/shop?search={query}` | `https://incotech.lk/product/asus-tuf-gaming-a15-2026-fa506ncq-ryzen-7-rtx-3050` | URLSession + SwiftSoup; `.card-product` |

URLs are generated with `URLComponents` for correct query escaping. The examples were observed on the retailers' pages in December 2026. Search results can legitimately be empty, especially for broad model families such as FA507 that include several full SKUs. A page may change its markup at any time.

## User flow

1. Three categories appear on launch. After 550 ms without editing a nonempty query, or immediately on Done, all 24 appear inline. Clearing the query restores three.
2. Tap a category to search five retailers. A centered progress view cycles through pending stores until comparison is complete. The national savings footer is unavailable until verified purchase data is connected.
3. Parse product cards, filter unrelated products, and fetch details for up to 12 highly relevant listings per store to fill missing specifications and identify cash prices. Pick the single strongest match from each store; among equally relevant listings, prefer the cheaper priced one.
4. Show up to five results, one per store, ordered by displayed LKR price. The user can switch between low to high and high to low; the lowest priced listing that is not explicitly out of stock is highlighted separately. A savings figure appears for laptops only if a higher priced available listing has the same confirmed full model, CPU, GPU, RAM and storage. Cached results never present a savings figure.
5. Results use compact offer rows. Tap a listing for its known extracted specifications and open the retailer's original page to buy.
6. Store recent searches and the latest nonempty result set in SwiftData. If live searches fail and no fresh offers remain, show the cached result with an explicit stale warning.

## Matching and price rules

- A query containing a model token requires that model in the listing. A full model match is distinguished from a family prefix match. `FA507NU` and `FA507NVR` are separate products.
- Best-match selection favors exact model over model family, then the number of query words in the title. Selected category title hints exclude obvious cross-category products. An unpriced store match appears after priced results in either sort direction and is excluded from the lowest-price highlight.
- Cross-store equivalence requires the same full model, CPU, GPU, RAM, and storage. Missing details do not prove equivalence.
- Price sorting uses a product's cash price when the product page explicitly states it; otherwise it uses the advertised listing price. Card, bank, installment, and delivery charges may differ. Prices and stock are informational and must be confirmed at checkout.
- The app never submits orders, stores credentials, or bypasses website access controls.

## Build

```sh
cd PricePilot
xcodegen generate  # optional; PricePilot.xcodeproj is included
open PricePilot.xcodeproj
```

In Xcode, allow Swift Package Manager to resolve SwiftSoup from its public repository, choose the `PricePilot` scheme, and run on an iOS 17+ simulator or device. The bundle ID is `lk.pricepilot.app`; change it and select your development team for a physical iPhone.

## Current validation and limits

- XcodeGen generated the project and `swiftc -frontend -parse` accepted all Swift sources.
- A full Xcode build could not complete in this execution environment: package resolution could not reach `github.com`, and CoreSimulator was unavailable. Compile and device behavior remain to be verified after SwiftSoup resolves in Xcode.
- Retailer DOM structures were examined in rendered pages, but this project does not include full saved raw HTML response fixtures. Verify actual URLSession responses and selectors on the target device before release. Chama specifically needs runtime rendering; other stores may also change.
- This version checks the first search results page and enriches at most 12 relevant listings per store. It does not paginate full catalogs, run background refreshes, or guarantee every listing is found.
- All 24 categories can be selected and searched, but the retailer parsers were originally validated on laptops. Other categories depend on each store carrying those products and retaining the same card markup. Their matching and coverage need device verification; a category may have no matching offers.
- Retailer terms and automated-access rules should be reviewed before App Store distribution. If a store blocks requests, the UI shows its failure rather than evading the block.
