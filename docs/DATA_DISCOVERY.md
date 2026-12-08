# Data Discovery (Stage 0)

Date: 2026-12-07. Environment: SCO Community Edition
`containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`
(IRIS for UNIX 2026.1 Build 234U), namespace `SC`, started from `../sc-developer-contest-setup/`.

Everything below was confirmed against the running instance unless marked **ASSUMPTION** or **OPEN**.

## 1. Environment and dataset load

| Item | Finding |
| --- | --- |
| Containers | `sco-ce-setup-sco-1` (SCO, superserver 1972) and `webgateway` (web, host port 52773 -> 80). The SCO image also runs its own web server on 52773 inside the container (HTTP 200 on `/csp/sys/UtilHome.csp`); the setup stack just does not publish it. Sleigh Board publishes 52773 directly and needs no Web Gateway (verified in Stage 1). Workbench at http://localhost:3000. |
| Dataset state after setup | `setup.sh` does **not** load the dataset. All `SC_Data` tables were empty. |
| How the dataset was loaded | SCO's own loader: `do ##class(SC.Core.Util.DataLoader).LoadData("/tmp/crunchco-dataset/")` after `docker cp dataset/. <container>:/tmp/crunchco-dataset/`. The contest CSV headers match this loader (they do **not** match the column names the Workbench "Load sample data" page expects). |
| Load result | Every file except `BOM.csv` loaded with row counts identical to the CSVs (table in section 2). `LoadData` does not call `LoadBOM`; BOM is not needed by any feature. |
| Cubes | The 8 SCO cubes were already built after the load (fact counts match the tables). |
| Embedded Python | Available: Python 3.12.3 (`##class(%SYS.Python).Import("sys")`). |
| IPM / ZPM | **Not installed** (`%IPM.Main` and `%ZPM.PackageManager` absent). Stage 1 must install it in the image. |
| Interoperability | Enabled in `SC` and `USER`. Production `SC.Core.BP.SCDefaultProduction` is **running** in `SC`. |
| SC databases | Namespace `SC` uses database `SC` for globals and routines. |

### Column mapping applied by `SC.Core.Util.DataLoader` (CSV header -> SQL column)

Confirmed by comparing CSV rows to loaded rows:

| CSV | CSV column | Loaded into |
| --- | --- | --- |
| supplyShipments / salesShipments | `ShipDate` | `actualShipDate` |
| | `ETA` | `estimatedTimeOfArrival` |
| | `DeliveryDate` | `actualTimeOfArrival` (**not** `deliveredDateTime`, which stays empty) |
| | `RequestedDeliveryDate` | `requestedTimeOfArrival` |
| | `CommittedDeliveryDate` | `committedTimeOfArrival` |
| | `TransportMode`, `LatestCoordinate` | **dropped** (columns stay empty; see SCO_BUGS.md) |
| purchaseOrders / salesOrders | `Status` / `PlacedDate` / `ShipTo` | `orderStatus` / `orderPlacedDate` / `shipToLocationId` |
| | `RequestShipDate` / `RequestedDeliveryDate` | `requestedShipDate` / `requestedDeliveryDate` |
| salesOrders | `CommittedShipDate` / `CommittedDeliveryDate` | `committedShipDate` / `committedDeliveryDate` |
| productInventory | `LocationId` / `UoM` / `ExpirationDate` | `siteLocationId` / `quantityUom` / `expirationDate` |
| locations | `Coordinates` | `coordinates` (text `"lat, lon"`; `latitude`/`longitude` stay empty) |
| *Lines | `OrderId` / `ShipmentId` / `OrderLineId` / `Quantity` | `purchaseOrderId`/`salesOrderId`, `supplyShipmentId`/`salesShipmentId`, `purchaseOrderLineId`/`salesOrderLineId`, `quantityShipped` |

Date-only CSV values are stored as timestamps at `00:00:00`; shipment timestamps in the dataset are all `09:00:00`.

## 2. Relevant tables

All tables are in SQL schema `SC_Data`, class package `SC.Data` (e.g. `SC.Data.SupplyShipment`).
Every table has `ID` (bigint, row id), `uid` (varchar, **primary key**, the business id),
`recordCreatedTime` and `lastUpdatedTime`. Only the columns that carry data or matter to the SDD are listed;
the full column dump is reproducible with `INFORMATION_SCHEMA.COLUMNS`.

| Table | Rows | Key columns used by Sleigh Board (type) | Notes |
| --- | --- | --- | --- |
| `Location` | 17 | `uid`, `name`, `type` (Warehouse/Customer/Supplier), `street`, `city`, `stateProvince`, `postalCode`, `country`, `coordinates` varchar(128) | 1 warehouse, 10 customers, 6 supplier sites |
| `Product` | 24 | `uid`, `name`, `type` (Product/Part), `productCategory`, `productFamily`, `productBrand`, `standardCost` numeric, `shelfLife` | 8 baskets (`PROD001-008`), 16 parts (`PART001-016`). `standardCost`, `movingAverageCost`, `shelfLife` all **empty** |
| `Supplier` | 6 | `uid` (`SUP-0001..6`), `name`, `type`, `status`, `primaryLocationId` | |
| `Customer` | 10 | `uid`, `name`, `primaryLocationId` | |
| `Carrier` | 3 | `uid`, `name` | |
| `ProductInventory` | 120 | `uid` varchar(256) PK, `productId` NOT NULL, `siteLocationId` NOT NULL, `quantity` numeric, `quantityUom`, `expirationDate` timestamp, `lotNumber` varchar(128), `inventoryValue` numeric, `quantityReserved` | One row = one lot. `lotNumber`, `inventoryValue`, `quantityReserved`, `status` are **empty** |
| `PurchaseOrder` | 1,510 | `uid`, `supplierId`, `orderStatus`, `orderPlacedDate`, `shipToLocationId`, `orderValue`, `requestedShipDate`, `requestedDeliveryDate`, `committedDeliveryDate` | `committedDeliveryDate`/`committedShipDate` **empty** |
| `PurchaseOrderLine` | 2,974 | `uid`, `purchaseOrderId`, `lineNumber`, `productId`, `quantity`, `value`, `status` | all `Active` |
| `SupplyShipment` | 1,777 | `uid`, `supplierId`, `status`, `carrierId`, `originLocationId`, `destinationLocationId`, `actualShipDate`, `estimatedTimeOfArrival`, `actualTimeOfArrival`, `requestedTimeOfArrival`, `committedTimeOfArrival` | |
| `SupplyShipmentLine` | 2,786 | `uid`, `supplyShipmentId`, `purchaseOrderId`, `purchaseOrderLineId`, `productId`, `quantityShipped` | each shipment belongs to exactly one PO |
| `SalesOrder` | 3,620 | `uid`, `customerId`, `orderStatus`, `orderPlacedDate`, `orderValue`, `requestedShipDate`, `requestedDeliveryDate`, `committedShipDate`, `committedDeliveryDate` | `orderValue` = sum of line values for every order |
| `SalesOrderLine` | 7,161 | `uid`, `salesOrderId`, `productId`, `quantity`, `value` | every line has quantity 1; `value` = unit price |
| `SalesShipment` | 4,204 | same date columns as `SupplyShipment`, plus `customerId` | |
| `SalesShipmentLine` | 6,625 | `uid`, `salesShipmentId`, `salesOrderId`, `salesOrderLineId`, `productId`, `quantityShipped` | 380 lines with `quantityShipped = 0` |
| `Issue` | 0 | `uid` PK, `description` **varchar(128)**, `issueData` varchar(512), `triggerType`, `triggerObjectId`, `impactedObjectType`, `impactedObjectId`, `severity` int, `urgency` int, `status`, `issueCategory`, `source`, `processName`, `closeTime`, `resolutionNote` | SCO Issue Management |
| Also loaded | | `InventoryThreshold` 24, `DemandPlan` 38 | not used by the SDD |

Referential integrity: no orphan shipment lines (to orders, order lines or shipments).

## 3. How SCO models the business concepts

### Promised vs actual delivery (F1)

- Actual delivery: `SupplyShipment.actualTimeOfArrival` (set for all 1,667 `Delivered`, null for all 110 `Shipped`).
- Two "promised" candidates exist on the shipment, both always filled:
  - `requestedTimeOfArrival`: identical (same date) to `PurchaseOrder.requestedDeliveryDate` for all 1,777 shipments.
  - `committedTimeOfArrival`: the supplier's commitment (later than requested in 586 shipments, earlier in 999).
- `PurchaseOrder` has no committed date in this dataset.
- Granularity: 1 shipment -> 1 PO; 943 POs have 1 shipment, 417 have 2. Natural fact = one **supply shipment**.

On-time rate per supplier, delivered shipments only (`actual <= promised`):

| Supplier | Delivered | vs requested | vs committed | Avg days late vs committed | Max |
| --- | --- | --- | --- | --- | --- |
| SUP-0001 North Pole Confections | 304 | 94.4% | 55.6% | -0.1 | 8 |
| SUP-0002 Golden Oven Bakery | 292 | **63.7%** | 56.5% | -0.1 | 8 |
| SUP-0003 Cocoa Ridge Chocolatiers | 276 | 89.5% | 67.0% | -0.7 | 7 |
| SUP-0004 Harvest Hollow Nut Co. | 259 | 92.7% | 61.8% | -0.3 | 7 |
| SUP-0005 Prairie Crunch Snacks | 267 | **59.6%** | 57.3% | -0.2 | 7 |
| SUP-0006 Ribbon & Box Packaging | 269 | 97.4% | 60.2% | -0.5 | 7 |

Against `requested` the data tells a clear story (two chronically late suppliers); against `committed` every
supplier sits at 55-67%. **OPEN question Q1** (section 8).

"At risk": 110 `Shipped` shipments not yet arrived; 23 have `requestedTimeOfArrival` before 2026-12-11
(22 against committed). No PO without shipment is overdue (all 150 `Open` POs have
`requestedDeliveryDate` after the reference date).

### Order status values (exact, case-sensitive values stored)

| Entity | Values (count) |
| --- | --- |
| `PurchaseOrder.orderStatus` | `Closed` 1,250, `FullShip` 60, `PartialShip` 50, `Open` 150 |
| `SalesOrder.orderStatus` | `Closed` 2,950, `FullShip` 150, `PartialShip` 120, `Open` 400 |
| `SupplyShipment.status` / `SalesShipment.status` | `Delivered`, `Shipped` |
| Order lines | all `Active` |

SQL comparisons on these columns are case-insensitive by default (`SQLUPPER` collation); `GROUP BY` shows them uppercased.
There is no "Late" status: lateness must be computed from dates.

### Lot and expiration (F2, F4)

- One `ProductInventory` row is one lot. `lotNumber` is empty, so the only lot identifier is **`uid`** (a UUID).
- 16 products (parts only), 1 location (`LOC-WARE-001`), 120 lots, total quantity 122,783.
- `expirationDate` is a full timestamp (e.g. `2026-12-14 11:53:00`) and never null.
- One lot has `quantity = 0` (`PART001`, uid `3a96c0df-...`). No negative quantities.
- Within each product every lot has a different expiration date, so the F2 tie-break never fires on the contest data
  (the own dataset must cover it).
- Baskets (`PROD*`) have no inventory: F2 for them returns `NO_ELIGIBLE_BATCH` (0 lots).

Expiration buckets at reference date 2026-12-11 with a 21-day window (`< 2027-01-01`):

| Bucket | Lots | Quantity |
| --- | --- | --- |
| Expired (`< 2026-12-11`) | 8 | 5,091 |
| Within 21 days | 51 | 61,189 (49.8% of stock) |
| 22 to 45 days (`< 2027-01-26`) | 42 | |
| More than 45 days | 19 | |

Products with expired stock: PART004, 007, 008, 013, 014, 015, 016.

### Sales order timeliness (F4.3)

- Promised date: `SalesOrder.committedShipDate` (always filled). Actual: `MAX(SalesShipment.actualShipDate)` over the order's shipment lines.
- 3,220 orders have shipments (2,236 with one, 984 with two); 400 `Open` orders have none.
- Shipped orders, compared **by date**: 2,075 on time, 1,145 late. Compared by timestamp: only 1,287 on time,
  because 788 orders ship on the committed day at 09:00 while the commitment is stored at 00:00.
  **Comparison must be by date.**
- Unshipped orders with `committedShipDate < 2026-12-11`: 11 (late). `committedShipDate <= 2026-12-11`: 3,163 orders in total.
- 68 shipped orders have a `committedShipDate` after the reference date (shipped early). **OPEN question Q3.**
- Partial shipments: 104 of 221 lines of `PartialShip` orders are unshipped; zero-quantity shipment lines exist (380).

### Warehouse location (F3)

- `SC_Data.Location` uid `LOC-WARE-001`, "CrunchCo Distribution Center", 1500 Sweetwater Rd, Harrisburg, PA 17111.
- Coordinates only in the text column `coordinates` = `"40.264070, -76.795410"`; `latitude`/`longitude` are empty.
  F3.1 must parse this string; the configured default should be the same pair.

### Revenue (F4.4)

`SUM(SalesOrderLine.value)` = 361,968.39 USD (equals `SUM(SalesOrder.orderValue)`). By product, from `SalesOrderLineCube`:
Winter Wonderland 79,641.15; Chocolate Deluxe 53,091.15; Office Party 50,370.84; Nutcracker 43,991.20;
Gingerbread House Kit 38,781.38; Classic Cookie 38,510.37; Peppermint Lovers 31,491.00; Fireside 26,091.30.

### Sensitive products for F3.6 (from `Product.name` / `productFamily`)

Candy canes `PART001`, peppermint bark `PART002`, cookies and gingerbread `PART003`-`PART006` (family `Baked`).
**ASSUMPTION:** default sensitive list = `PART001`-`PART006`; the SDD names cookies, candy canes and gingerbread (configurable).

## 4. Data quality findings

| Check | Result |
| --- | --- |
| Null delivery date on delivered shipments | 0 |
| Arrival before ship date | 0 |
| Ship or arrival before PO placed | 0 |
| Arrival after reference date | 0 (latest supply arrival `2026-12-11 09:00`) |
| Partial supply deliveries | 18 PO lines received less than ordered; 32 lines of `PartialShip` POs not received; none over-received |
| Lots without expiration | 0 |
| Lots with zero quantity | 1 |
| Product cost | empty for all products, so inventory **value** cannot be computed |
| Dataset reference date | Confirmed **2026-12-11**: latest PO/SO placed date, latest ship date and latest arrival are all 2026-12-11; open orders and forecast run to 2027-01-31 |

## 5. What SCO already provides

### Analytics cubes (class package `SC.Core.Analytics.Cube`)

| Cube | Facts | Useful members | Fit for Sleigh Board |
| --- | --- | --- | --- |
| `SupplyShipmentCube` | 1,777 | `supplier.H1.name`, `status`, `actualVsRequestedDelivery`, `actualVsCommittedDelivery` (Early/OnTime/Late, OnTime = within +-8 h), `actualShipDate` year/quarter/month | Only `%COUNT` measure, no delay-days measures, no week level. Undelivered shipments get a status computed against the current system time (`getHoursLateWithDefaultActual`). F1 needs its own cube. |
| `ProductInventoryCube` | 120 | `expirationStatus` (Expired / Expiring = next 7 days / Good), measures `totalQuantity`, `totalValue`, `availableQuantity` | `expirationStatus` uses the **system clock** (`CubeUtil.getDaysBefore`), and a 7-day window. `totalValue` is null (no cost). F4.1 needs its own cube or buckets computed from the reference date. |
| `SalesOrderCube` | 3,620 | `latestShipVsCommitted` (OnTime/Late/Unknown), `orderStatus` (Closed/Open), `totalOrderValue` | `latestShipVsCommitted` classifies same-day shipments as Late (see SCO_BUGS.md). Not usable as is for F4.3. |
| `SalesOrderLineCube` | 7,161 | `productFamily.H1.productName`, measure `lineValue` | **Usable as is for F4.4** (revenue by product). |
| `SalesShipmentCube`, `IssueCube`, `ConsolidatedInventoryCube`, `PredictedInventoryCube` | | | Not needed |

### Business KPIs

- SCO's "Business KPI" is **not** a `%DeepSee.KPI` class. It is a row in `SC_Core_Analytics_KPI.KpiDefinition`
  (classes `SC.Core.Analytics.KPI.KpiDefinition` + `DeepseeKpiSpec`), created through
  `POST /api/SC/scbi/v1/kpi/definitions`. It is computed from a cube with MDX conditions (single member key per
  condition in this release), `valueType` raw or percentage, `watchingThreshold` (yellow) / `warningThreshold` (red),
  and can raise Issues (`issueKpi`). Values at `GET /api/SC/scbi/v1/kpi/values/{name}`.
- No KPI definitions exist yet. No `%DeepSee.KPI` subclasses exist in `SC` besides system ones.

### Dashboards

No SCO sample dashboard in `SC` (only the Interoperability `Ens/Analytics/ActivityVolumeAndDuration.dashboard`).

### REST APIs (web applications in `SC`)

`/api/SC/scdata/v1` (data, incl. issues), `/api/SC/scbi/v1` (KPI), `/api/SC/scai/v1`, `/api/SC/scmodel/v1`,
`/api/SC/sccs/v1`, `/api/SC/scsam/v1`, plus `/csp/sc`. These are spec-first apps (`*.spec` classes with OpenAPI 2.0 XData).

### Issue Management: creating an issue by code

- REST: `POST /api/SC/scdata/v1/issues` (resource `SC_Data_API:WRITE`), body schema `issue`:
  `uid` (required), `description`, `triggerType` (enum `KPI`, `externalEvent`, `BPL`, `API`), `triggerObjectId`,
  `impactedObjectType`, `impactedObjectId`, `severity`, `closeTime`, `status`.
- In-process: `SC.Core.API.Data.IssueApiImpl.CreateIssue(body As %DynamicObject)`, `UpdateIssue(issueId, body)`;
  closing: `SC.Core.API.KPI.IssueApiImpl.CloseIssue(issueId, body, .statusCode)`. Persistent class `SC.Data.Issue`.
- `description` is limited to **128 characters**; the sensitive-product list (F3.6) must go into `issueData` (512) or be shortened.
- Not exercised yet (no issue was created during discovery, to keep the data clean). **OPEN:** confirm in Stage 4 which `status` values SCO's UI expects.
- **Confirmed in Stage 4:** `status` VALUELIST is `open`, `workflow`, `workflow action triggered`, `workflow action success`,
  `workflow action error`, `closed`; `resolutionType` VALUELIST is `manual`, `bpl`, `noLongerValid`; `severity` and
  `urgency` are integers (no documented scale; Sleigh Board uses severity 2, an assumption).
  `IssueApiImpl.CreateIssue` / `UpdateIssue` need a `%response` object (they set an HTTP status). Date fields in the JSON
  body must be ISO 8601 (`2026-12-11T08:00:00Z`): an ODBC timestamp is rejected (ERROR #9406).
  `SC.Core.API.KPI.IssueApiImpl.CloseIssue` closes with `resolutionType` `manual` and ignores the body; Sleigh Board
  closes through `UpdateIssue` (`status` `closed`, `resolutionType` `noLongerValid`, `resolutionNote`, `closeTime`).

### Interoperability

`SC.Core.BP.SCDefaultProduction` runs in `SC`. SCO's own "Data Integration" pattern (as used by the Workbench)
adds business hosts to this running production through `Ens.Config.Production` / `Ens.Config.Item` and
`Ens.Director.UpdateProduction`, without recompiling the production class.

## 6. IRIS BI customization (F4.9, F4.10)

Confirmed from the class definitions in this instance:

- Dashboard (`%DeepSee.Dashboard.Definition`): `title`, `backgroundColor`, `backgroundImage`, `backgroundOpacity`,
  `titleBarColor`, `titleBarTextColor`, `titleBarFont`, `titleBarOpacity`, `selectedTitleBar*`, `widgetBorders*`,
  `companyName`, `companyLogo`, `companyStyle`, `scheme`, `showTitleBar`, grid layout.
- Widget (`%DeepSee.Dashboard.Widget`): `title`, `backgroundColor`, `opacity`, `colorToolbar`, `dataColorList`
  (series colors), `theme`, `themeOverrides`, `properties`, position and size.
- No built-in dark-mode switch was found (no portal theme setting stored). **Likely F4.10 path 2 or 3**; to be
  confirmed visually in Stage 5. The full palette appears achievable at dashboard and widget level; scorecard
  and meter range colors still need a visual check.

## 7. Community Idea and interactive API docs (I7)

- Idea: https://ideas.intersystems.com/ideas/DPI-I-767, "Automatically Expose Interactive API Documentation".
  Checked 2026-12-07: status **Community Opportunity** (since 2025-08-20), **6 votes**, 5 comments, created
  2025-07-01 by Ashok Kumar Thangavel, categories "Initial Developer Experience" / "InterSystems Products".
  No comment reports an implementation; the author said he is considering a FastAPI-style `/docs`. Recheck before 2026-12-20.
  Rechecked 2026-12-07 (Stage 3): unchanged, still **Community Opportunity**, 6 votes, no published implementation
  in the comments. Recheck again before 2026-12-20.
- What IRIS already provides (GREST_intro, GREST_discover_doc):
  - Spec-first REST (`%REST.Spec` + generated `.disp` + `.impl`) and manual `%CSP.REST` dispatch classes.
  - `/api/mgmnt/v2/{ns}/{app}` serves the OpenAPI spec **only for spec-first apps**; the docs state these calls
    ignore manually-coded REST services. `%REST.API.GetRESTApps` / `GetAllRESTApps` likewise ignore them.
  - No built-in Swagger UI; the docs suggest pointing a third-party Swagger UI at the spec URL.
  - `%iKnow.REST.Utils` exists here (`GenerateSwaggerYAML(.yaml, restClass, basePath)`, `GetSwagger(ns)`),
    internal/deprecated: reference only.
- What the base class adds: OpenAPI generated from a **manual** dispatch class's `UrlMap` (+ method signatures),
  served at `<app>/openapi.json`, and a local Swagger UI at `<app>/docs`, by inheritance only.
- Swagger UI license: **Apache-2.0**, with a `NOTICE` file ("swagger-ui, Copyright 2020-2021 SmartBear Software Inc.")
  that must ship with the redistributed files. Files usually needed: `swagger-ui.css`, `swagger-ui-bundle.js`,
  `swagger-ui-standalone-preset.js`. **Pinned in Stage 3:** `swagger-ui-dist` 5.36.0 (npm tarball, sha512 checked);
  shipped files `swagger-ui-bundle.js`, `swagger-ui.css`, `favicon-32x32.png` plus `LICENSE`, `NOTICE` and
  `swagger-ui-bundle.js.LICENSE.txt` in `web/swagger-ui/` (the standalone preset is not needed). See `THIRD_PARTY_LICENSES.md`.

## 8. Decisions proposed and open questions for the author

### Namespace (approved: use `SC`)

Decision: install Sleigh Board in the **`SC` namespace**, code in package `CrunchCo`.
Reasons: the `SC.Data` classes, SCO cubes, Business KPI engine and Issue API live there; a separate namespace would
need package and global mappings to the `SC` database, and a production of its own would collide with SCO's
interoperability runtime globals if mapped to the same database. F3 hosts are added to `SC.Core.BP.SCDefaultProduction`
idempotently, the same way SCO Data Integration does it. Trade-off: the installer changes SCO's production
configuration (adds its own items, never changes or removes SCO items). Approved (Q6).

### Questions (the SDD says to stop and ask)

**Status: all recommendations below were APPROVED by the author on 2026-12-07.** Stage 0 exit criterion met.

| # | Question | Decision (approved) |
| --- | --- | --- |
| Q1 | F1 "promised date": `requestedTimeOfArrival` (= PO requested delivery date) or `committedTimeOfArrival`? | `requestedTimeOfArrival`: it is the date CrunchCo asked for on the PO, it is the only promise present on the PO, and it separates good from bad suppliers. Use one definition only. |
| Q2 | Compare dates by day or by timestamp? | By **day** (`DATE()`), for F1 and F4.3. Timestamps mix 00:00 and 09:00 artificially. |
| Q3 | F4.3: shipped orders with a future `committedShipDate` (68). Count them in the total (on time) or leave them out? | Leave out: the total is "orders due by the reference date" (`committedShipDate <= ref`), shipped or not. |
| Q4 | F4.2: no cost in the data. Use quantity? | Yes, quantity (units), as the SDD fallback allows. |
| Q5 | F1.1/F1.3 and F4.2/F4.3: SCO "Business KPI" (`KpiDefinition`) vs `%DeepSee.KPI` class. | Both: `%DeepSee.KPI` classes for the dashboard (they can use the reference date), and register `OnTimeDelivery` as an SCO Business KPI over our cube too, so the SCO feature is visibly used. |
| Q6 | Namespace `SC` and adding F3 hosts to SCO's running production. | Approve as proposed above. |
| Q7 | F2 batch id: lots have no `lotNumber`. Return `uid` as `batchId`? | Yes; return `lotNumber` too when present (own dataset can fill it). |
| Q8 | F2.4 boundary and timestamps: is "expires exactly in 21 days" by day? | Compare `DATE(expirationDate) >= ref + 21` (inclusive by day), per SDD F2.4. |
| Q9 | F3.6: `Issue.description` is 128 chars. | Short description + full product list in `issueData`. |
| Q10 | IPM is not in the image. Install it in the Dockerfile from a pinned release file vendored in the repo (no network at runtime; network only at build) or download at build? | Download a pinned IPM release at build time; document it. |

## 9. Reproduce this discovery

```bash
cd ../sc-developer-contest-setup && ./setup.sh
docker cp dataset/. sco-ce-setup-sco-1:/tmp/crunchco-dataset/
docker exec -i sco-ce-setup-sco-1 iris session IRIS -U SC
SC> do ##class(SC.Core.Util.DataLoader).LoadData("/tmp/crunchco-dataset/")
```

Then run the SQL in this document from the SQL shell (`do $system.SQL.Shell()`).
