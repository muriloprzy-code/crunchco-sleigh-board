# SCO bugs found (candidates)

Environment: `supplychainorchestrator-community:2026.1-1.7.3` (IRIS 2026.1 Build 234U), namespace `SC`,
contest dataset loaded with `SC.Core.Util.DataLoader.LoadData`. Found during Stage 0 on 2026-12-07.
Status: BUG-1 and BUG-2 are claimed in the README Bonus Table. All three were reproduced again on a clean
install (`docker compose up -d --build`) on 2026-12-08 with the same results.

## BUG-1: `SalesOrderCube` marks orders shipped on the committed day as Late

**Where:** `SC.Core.Analytics.Cube.SalesOrderCube`, dimension `latestShipVsCommitted`,
`sourceExpression = ##class(SC.Core.Util.CubeUtil).getSOLateShipHours(%source.uid)`, `rangeExpression = (,8]:OnTime;(8,):Late;`.

**Problem:** `committedShipDate` is a date commitment, stored as midnight (`2026-12-07 00:00:00`) by SCO's own
loader. A shipment that leaves on that same day at 09:00 is 9 hours "late" and falls into `Late`.

**Steps to reproduce**

1. Load the contest dataset: `do ##class(SC.Core.Util.DataLoader).LoadData("<dir>/")`.
2. `write ##class(SC.Core.Util.CubeUtil).getSOLateShipHours("007084a5-e611-4390-84a6-bc30a333521a")`
   (committedShipDate `2026-12-07 00:00:00`, shipped `2026-12-07 09:00:00`) -> `9`.
3. MDX: `SELECT [Measures].[%COUNT] ON 0, [latestShipVsCommitted].[H1].[status].Members ON 1 FROM [SalesOrderCube]`
   -> OnTime 1,287, Late 1,933, Unknown 400.

**Expected:** comparing by day gives 2,075 on time and 1,145 late among the 3,220 shipped orders; 788 orders
shipped on the committed day are misclassified.

## BUG-2: `DataLoader` drops `TransportMode` and `LatestCoordinate` from shipment files

**Where:** `SC.Core.Util.DataLoader.LoadSalesShipment` / `LoadSupplyShipment`.

**Steps to reproduce**

1. Load the contest dataset as above. `salesShipments.csv` has 139 rows with `TransportMode` (e.g. `Truck`) and 270 with `LatestCoordinate`.
2. `SELECT COUNT(transportMode), COUNT(latestCoordinate) FROM SC_Data.SalesShipment` -> `0, 0`.
3. `SalesShipmentCube` `[transportMode].[H1].[mode]` shows only `Unknown` (4,204).

**Expected:** the columns exist in `SC_Data.SalesShipment` / `SupplyShipment` and should be loaded.

## BUG-3: `BOM.csv` cannot be loaded with SCO's own loader, and the failure is silent

`LoadData(dir)` loads 16 files but never `BOM.csv`, although `LoadBOM(dir)` exists. `SC_Data.BOM` stays empty
(39 rows in the file). Calling `SC.Core.Util.DataLoader.LoadBOM(dir)` on the contest folder does not help either:

1. it reads `bom.csv` (lower case), while the contest file is `BOM.csv` (Linux file names are case sensitive);
2. with the file renamed, `LOAD DATA` stops: `Invalid VALUE column, 'parentitemid' is not defined in header`
   (the header says `Parent Item Id`, `Unit of Measure`, `Is Alternate`, with spaces);
3. with the spaces removed, every row fails: `Field 'SC_Data.BOM.isAlternate' (value 'NO') failed validation`
   (the column is boolean; the file says `NO`/`YES`).

In all three cases `LoadBOM` prints `0 Rows Affected`, `BOM Loaded.` and returns `$$$OK`, so a caller cannot tell
that nothing was loaded. Reproduce (SC namespace, contest data in `/data/`):

```
set sc = ##class(SC.Core.Util.DataLoader).LoadBOM("/data/")
write sc, " ", ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.BOM").%Next()
```

Workaround in Sleigh Board (`CrunchCo.Installer.LoadBOM`, F5.1): a temporary copy named `bom.csv` with the header
spaces removed and `NO`/`YES` as `0`/`1`, loaded with `LoadBOM`, then the row count is checked (39).

## Notes (behavior, probably by design, not bugs)

- `ProductInventoryCube.expirationStatus` and `SupplyShipmentCube` `*VsCommitted`/`*VsRequested` for undelivered
  shipments are computed against the **system clock** at build time (`CubeUtil.getDaysBefore`,
  `getHoursLateWithDefaultActual`). With a fixed-date dataset the results change depending on when the cube is built
  (e.g. Expired = 6 lots on 2026-12-07, 8 at the dataset date 2026-12-11).
- The Workbench "Load sample data" loader expects headers equal to `SC_Data` column names, while the contest
  dataset uses the `SC.Core.Util.DataLoader` headers; loading the contest set through the Workbench would silently
  ignore columns such as the orders' `Status` and `PlacedDate` and the shipments' `DeliveryDate`. (Workbench, not SCO.)
