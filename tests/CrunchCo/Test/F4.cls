/// F4: the Sleigh Board (SDD section 9, acceptance F4.1 to F4.10): cubes and KPIs, and the page that shows them.
/// Expected values come from reference SQL written here, independently of the cubes, KPIs and services.
/// Rules (decisions Q3, Q4, Q8, Q16 to Q19):
/// - Stock buckets at the reference date: Expired (day < ref), Under 21 days (ref <= day < ref + 21),
///   21 to 45 days (ref + 21 <= day <= ref + 45), Over 45 days. Near-expiry % = Under 21 days / all stock.
/// - Sales orders due = committedShipDate <= ref. On time: complete (Closed / FullShip) and last shipment day
///   <= committed day. Late: complete and shipped after it, or incomplete with the committed day before ref.
///   Incomplete with committed day >= ref: pending (shown apart). Complete with a future committed day: not due.
Class CrunchCo.Test.F4 Extends %UnitTest.TestCase
{

Parameter CONTEST = "LOC-WARE-001";

Parameter OWN = "LOC-TEST-001";

Parameter INVCUBE = "SleighInventory";

Parameter SALESCUBE = "SleighSalesOrders";

Property Saved As %String [ MultiDimensional ];

Method OnBeforeOneTest(testname As %String) As %Status
{
	merge ..Saved = ^CrunchCo.Config
	do ##class(CrunchCo.Config).Reset()
	quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
	kill ^CrunchCo.Config
	merge ^CrunchCo.Config = ..Saved
	quit $$$OK
}

// ---------- F4.1 inventory cube ----------

Method TestInventoryCubeByExpiryBucket()
{
	for warehouse = ..#CONTEST, ..#OWN {
		set mdx = "SELECT [Measures].[Quantity] ON 0, [ExpiryBucket].[H1].[Bucket].Members ON 1 FROM ["_..#INVCUBE_"] %FILTER [Location].[H1].[Location].&["_warehouse_"]"
		set rs = ..RunMDX(mdx, .sc)
		do $$$AssertStatusOK(sc, "MDX by expiry bucket runs for "_warehouse)
		continue:$$$ISERR(sc)
		kill cube
		for r = 1:1:rs.%GetRowCount() {
			do rs.%GetOrdinalLabel(.names, 2, r)
			set cube($get(names(1))) = +rs.%GetOrdinalValue(1, r)
		}
		set expected = ..ReferenceBuckets(warehouse)
		for b = 1:1:4 {
			set name = $list(..BucketNames(), b)
			do $$$AssertEquals(+$get(cube(name)), $list(expected, b), warehouse_": "_name_" quantity matches SQL")
		}
	}
}

Method TestInventoryBucketsOwnDataset()
{
	// From data/own_dataset/README.md: expired A lots (10 + 40), 9 and 10 days (10 + 25),
	// exactly 21 days (60, in "21 to 45 days" like F2), 35 days (30), 40 days (80 + 50 + 50), Z has 0.
	do $$$AssertEquals($listtostring(..ReferenceBuckets(..#OWN)), "50,35,270,0", "Reference SQL on the own dataset")
	set rs = ..RunMDX("SELECT [Measures].[Quantity] ON 0 FROM ["_..#INVCUBE_"] WHERE ([Location].[H1].[Location].&["_..#OWN_"],[ExpiryBucket].[H1].[Bucket].&[21 to 45 days])", .sc)
	do $$$AssertStatusOK(sc)
	do $$$AssertEquals($select($isobject(rs): +rs.%GetOrdinalValue(1, 1), 1: ""), 270, "Lot with exactly 21 days left is in 21 to 45 days")
}

Method TestInventoryCubeOtherDimensions()
{
	for level = "[Product].[H1].[Product]", "[Lot].[H1].[Lot]", "[Location].[H1].[Location]" {
		set rs = ..RunMDX("SELECT [Measures].[Quantity] ON 0, NON EMPTY "_level_".Members ON 1 FROM ["_..#INVCUBE_"]", .sc)
		do $$$AssertStatusOK(sc, level_" answers")
		do:$isobject(rs) $$$AssertTrue(rs.%GetRowCount() > 0, level_" has members")
	}
	set rs = ..RunMDX("SELECT [Measures].[Quantity] ON 0 FROM ["_..#INVCUBE_"]", .sc)
	set sql = ##class(%SQL.Statement).%ExecDirect(, "SELECT SUM(quantity) FROM SC_Data.ProductInventory")
	do sql.%Next()
	do $$$AssertEquals(+rs.%GetOrdinalValue(1, 1), +sql.%GetData(1), "Cube total = SQL total")
}

// ---------- F4.2 NearExpiryStockPct ----------

Method TestNearExpiryKPIMatchesSQL()
{
	set expected = ..ReferenceBuckets(..#CONTEST)
	set total = $list(expected, 1) + $list(expected, 2) + $list(expected, 3) + $list(expected, 4)
	// $lb(NearExpiryPct, NearExpiryQuantity, TotalQuantity, ExpiredQuantity, Status, Health, WarningPct, CriticalPct)
	set kpi = ..KPI("NearExpiryStockPct", $lb("NearExpiryPct", "NearExpiryQuantity", "TotalQuantity", "ExpiredQuantity", "Status", "Health", "WarningPct", "CriticalPct"))
	do $$$AssertEquals($listget(kpi, 2), $list(expected, 2), "Near-expiry quantity")
	do $$$AssertEquals($listget(kpi, 3), total, "Total stock (expired included)")
	do $$$AssertEquals($listget(kpi, 4), $list(expected, 1), "Expired quantity shown apart")
	do $$$AssertEquals($listget(kpi, 1), $fnumber($list(expected, 2) / total * 100, "", 1), "Percentage, one decimal")
	do $$$AssertEquals($listget(kpi, 1), 49.8, "Contest data: 49.8%")
	do $$$AssertEquals($listget(kpi, 5), "CRITICAL", "49.8% is above 35%")
	do $$$AssertEquals($listget(kpi, 6), -1, "Health -1 = CRITICAL")
	do $$$AssertEquals($listget(kpi, 7)_"/"_$listget(kpi, 8), "20/35", "Limits shown")
}

Method TestNearExpiryLimitsAreConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("NearExpiryCriticalPct", 60))
	do $$$AssertEquals($listget(..KPI("NearExpiryStockPct", $lb("Status")), 1), "WARNING", "49.8% <= 60%: WARNING")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("NearExpiryWarningPct", 50))
	do $$$AssertEquals($listget(..KPI("NearExpiryStockPct", $lb("Status")), 1), "OK", "49.8% <= 50%: OK")
}

Method TestNearExpiryFollowsWarehouse()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	set kpi = ..KPI("NearExpiryStockPct", $lb("NearExpiryPct", "NearExpiryQuantity", "TotalQuantity", "Status"))
	do $$$AssertEquals($listtostring(kpi), "9.9,35,355,OK", "Own warehouse: 35 of 355 units")
}

// ---------- F4.3 SalesOrdersOnTimePct ----------

Method TestSalesOrdersKPIMatchesSQL()
{
	do ..ReferenceSales(.ref)
	set kpi = ..KPI("SalesOrdersOnTimePct", $lb("OnTimePct", "OnTimeSalesOrders", "LateSalesOrders", "TotalDue", "PendingSalesOrders", "Status", "Target", "WarningFloor", "Health"))
	do $$$AssertEquals($listget(kpi, 2), ref("OnTime"), "On-time orders match SQL")
	do $$$AssertEquals($listget(kpi, 3), ref("Late"), "Late orders match SQL")
	do $$$AssertEquals($listget(kpi, 4), ref("OnTime") + ref("Late"), "Total due = on time + late")
	do $$$AssertEquals($listget(kpi, 5), ref("Pending"), "Pending orders shown apart")
	do $$$AssertEquals($listget(kpi, 1), $fnumber(ref("OnTime") / (ref("OnTime") + ref("Late")) * 100, "", 1), "Percentage")
	do $$$AssertEquals($listget(kpi, 2)_"/"_$listget(kpi, 4), "2006/3172", "Contest data: 2,006 of 3,172 on time (1,166 late, 427 pending)")
	do $$$AssertEquals($listget(kpi, 6), "CRITICAL", "63.2% is below 85%")
	do $$$AssertEquals($listget(kpi, 7)_"/"_$listget(kpi, 8), "95/85", "Target and warning floor")
	// cube measures agree
	set rs = ..RunMDX("SELECT {[Measures].[OnTimeSalesOrders],[Measures].[LateSalesOrders],[Measures].[PendingSalesOrders]} ON 0 FROM ["_..#SALESCUBE_"]", .sc)
	do $$$AssertStatusOK(sc)
	do $$$AssertEquals(+rs.%GetOrdinalValue(1, 1)_"/"_(+rs.%GetOrdinalValue(2, 1))_"/"_(+rs.%GetOrdinalValue(3, 1)), ref("OnTime")_"/"_ref("Late")_"/"_ref("Pending"), "Cube measures OnTimeSalesOrders / LateSalesOrders / PendingSalesOrders")
}

/// The sales order cube is rebuilt by the installer and after a reference date change. While it builds, every
/// query on it fails with "Cube is locked for rebuilding", so the build must be short: one grouped query for all
/// ship dates, not one query per order (that took minutes and left the cube locked on a fresh install).
Method TestSalesCubeBuildsQuickly()
{
	set start = $zhorolog
	set sc = ##class(%DeepSee.Utils).%BuildCube("SleighSalesOrders", 0, 0)
	set seconds = $zhorolog - start
	do $$$AssertStatusOK(sc, "Sales order cube builds")
	do $$$AssertTrue(seconds < 20, "Sales order cube builds in under 20 s (took "_$fnumber(seconds, "", 1)_" s)")
	do $$$AssertEquals($data(^||CrunchCo.SalesShipDays), 0, "Ship date cache is dropped after the build")
	do ..TestSalesOrdersKPIMatchesSQL()
}

/// Outside a cube build the ship date still comes from SQL, so single order checks keep working.
Method TestShipDayWithoutCache()
{
	&sql(SELECT TOP 1 l.salesOrderId INTO :uid FROM SC_Data.SalesShipmentLine l JOIN SC_Data.SalesShipment s ON s.uid = l.salesShipmentId
		WHERE l.quantityShipped > 0 AND s.actualShipDate IS NOT NULL)
	do $$$AssertEquals(SQLCODE, 0, "Data has a shipped order")
	set direct = ##class(CrunchCo.Dashboard.SalesOrders).ShipDay(uid)
	do ##class(CrunchCo.Dashboard.SalesOrders).LoadShipDays()
	set cached = ##class(CrunchCo.Dashboard.SalesOrders).ShipDay(uid)
	do ##class(CrunchCo.Dashboard.SalesOrders).DropShipDays()
	do $$$AssertTrue(direct > 0, "Ship day found by SQL")
	do $$$AssertEquals(cached, direct, "Cached ship day equals the SQL one")
	do $$$AssertEquals(##class(CrunchCo.Dashboard.SalesOrders).ShipDay("NO-SUCH-ORDER"), "", "Unknown order has no ship day")
}

Method TestSalesOrderClassificationRules()
{
	set c = "CrunchCo.Dashboard.SalesOrders", ref = $zdateh("2026-12-11", 3)
	do $$$AssertEquals($classmethod(c, "Classify", "Closed", ref - 5, ref - 5, ref), "OnTime", "Shipped on the committed day")
	do $$$AssertEquals($classmethod(c, "Classify", "Closed", ref - 5, ref - 4, ref), "Late", "Shipped a day late")
	do $$$AssertEquals($classmethod(c, "Classify", "FullShip", ref, ref - 1, ref), "OnTime", "Due today, already shipped")
	do $$$AssertEquals($classmethod(c, "Classify", "FullShip", ref + 3, ref - 1, ref), "NotDue", "Shipped early, due later: out of the total (Q3)")
	do $$$AssertEquals($classmethod(c, "Classify", "PartialShip", ref - 5, ref - 6, ref), "Late", "Partial shipment past the date is late, even if a part left on time")
	do $$$AssertEquals($classmethod(c, "Classify", "PartialShip", ref + 2, ref - 1, ref), "Pending", "Partial, not due yet: pending")
	do $$$AssertEquals($classmethod(c, "Classify", "Open", ref - 1, "", ref), "Late", "Not shipped, date passed: late")
	do $$$AssertEquals($classmethod(c, "Classify", "Open", ref, "", ref), "Pending", "Not shipped, due today: pending (not late yet)")
	do $$$AssertEquals($classmethod(c, "Classify", "Open", "", "", ref), "NoCommittedDate", "No promised date: out of the total")
	do $$$AssertEquals($classmethod(c, "Classify", "Closed", ref - 2, "", ref), "NoShipDate", "Complete without a shipment day: out of the total")
}

Method TestSalesEdgeCasesInData()
{
	set ref = $zdateh("2026-12-11", 3)
	// a PartialShip order with a committed day in the past and a shipment before it: late
	set id = ..FirstOrder("o.orderStatus = 'PartialShip' AND DATE(o.committedShipDate) < ? AND "_..ShipDaySQL()_" <= DATE(o.committedShipDate)", ref)
	do $$$AssertTrue(id '= "", "Data has a partial order that shipped a part on time")
	do $$$AssertEquals(##class(CrunchCo.Dashboard.SalesOrders).ClassifyOrder(id, ref), "Late", "Incomplete past its date: late")
	// zero-quantity shipment lines do not count as a shipment
	set id = ..FirstOrder("EXISTS (SELECT 1 FROM SC_Data.SalesShipmentLine z WHERE z.salesOrderId = o.uid AND z.quantityShipped = 0)", "")
	do $$$AssertTrue(id '= "", "Data has zero-quantity shipment lines")
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT "_..ShipDaySQL()_" FROM SC_Data.SalesOrder o WHERE o.uid = ?", id)
	do rs.%Next()
	do $$$AssertEquals(##class(CrunchCo.Dashboard.SalesOrders).ShipDay(id), rs.%GetData(1), "Ship day ignores zero-quantity lines")
}

Method TestSalesTargetIsConfigurable()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("SalesOnTimeWarningFloor", 60))
	do $$$AssertEquals($listget(..KPI("SalesOrdersOnTimePct", $lb("Status")), 1), "WARNING", "63.2% >= 60%: WARNING")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("SalesOnTimeTarget", 60))
	do $$$AssertEquals($listget(..KPI("SalesOrdersOnTimePct", $lb("Status")), 1), "OK", "63.2% >= 60% target: OK")
}

// ---------- F4.4 revenue ----------

Method TestRevenueByProductSumsToTotal()
{
	set kpi = ##class(%DeepSee.Utils).%GetKPIClass("RevenueByProduct")
	do $$$AssertTrue(kpi '= "", "RevenueByProduct KPI exists")
	quit:kpi=""
	set sc = $classmethod(kpi, "%GetKPIValueArray", "RevenueByProduct", .values, $lb("Revenue"))
	do $$$AssertStatusOK(sc)
	set sum = 0, n = 0, s = ""
	for { set s = $order(values(s), 1, row) quit:s=""  set sum = sum + $list(row, 1), n = n + 1 }
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT SUM(value) FROM SC_Data.SalesOrderLine")
	do rs.%Next()
	do $$$AssertEquals($fnumber(sum, "", 2), $fnumber(rs.%GetData(1), "", 2), "Sum of products = total revenue")
	do $$$AssertEquals($fnumber(sum, "", 2), "361968.39", "Contest data: 361,968.39")
	do $$$AssertEquals(n, 8, "Eight gift baskets")
}

// ---------- Pack first and Fresh by Christmas ----------

Method TestPackFirstUsesF2()
{
	set kpi = ##class(%DeepSee.Utils).%GetKPIClass("PackFirst")
	do $$$AssertTrue(kpi '= "", "PackFirst KPI exists")
	quit:kpi=""
	set sc = $classmethod(kpi, "%GetKPIValueArray", "PackFirst", .values, $lb("ItemId", "Lot", "Expires", "DaysLeft", "Quantity"))
	do $$$AssertStatusOK(sc)
	set n = 0, s = "", previous = ""
	for {
		set s = $order(values(s), 1, row)
		quit:s=""
		set n = n + 1
		set next = ##class(CrunchCo.Batch.Service).NextBatch($list(row, 1))
		do $$$AssertEquals($list(row, 2), next.batchId, $list(row, 1)_": lot is the F2 next lot")
		do $$$AssertTrue('(previous ]] $list(row, 3)), "Sorted by expiration date")
		set previous = $list(row, 3)
	}
	do $$$AssertEquals(n, 5, "Five items")
}

Method TestFreshByChristmasBuckets()
{
	set kpi = ##class(%DeepSee.Utils).%GetKPIClass("FreshByChristmas")
	do $$$AssertTrue(kpi '= "", "FreshByChristmas KPI exists")
	quit:kpi=""
	set sc = $classmethod(kpi, "%GetKPIValueArray", "FreshByChristmas", .values, $lb("Quantity"))
	do $$$AssertStatusOK(sc)
	set expected = ..ReferenceBuckets(..#CONTEST), got = ""
	for i = 1:1:4 { set got = got_$lb(+$listget($get(values(i)), 1)) }
	do $$$AssertEquals($listtostring(got), $listtostring(expected), "Four buckets in order: Expired, Under 21, 21 to 45, Over 45")
}

// ---------- F4.5 to F4.10 the Sleigh Board page ----------

/// F4.5: the page is installed with the app and opens after login; the short link
/// http://host:port/csp/sleighboard/index.html forwards to it (IRIS serves no page at the bare app root).
Method TestPagePublished()
{
	set client = ""
	do $$$AssertStatusOK(##class(CrunchCo.Test.HttpClient).Open(.client))
	set response = client.Get(##class(CrunchCo.Board.Home).Path())
	do $$$AssertEquals($select($isobject(response): response.StatusCode, 1: ""), 200, "The page opens after login")
	do:$isobject(response) $$$AssertTrue(response.Data.Read(500000) [ "<h1>Sleigh Board</h1>", "It is the Sleigh Board")
	set response = client.Get(##class(CrunchCo.Board.Home).HomePath())
	do $$$AssertEquals($select($isobject(response): response.StatusCode, 1: ""), 200, "Short link answers")
	if $isobject(response) {
		set page = response.Data.Read(500000)
		set target = $zconvert(##class(CrunchCo.Board.Home).Path(), "O", "HTML")
		do $$$AssertTrue(page [ ("http-equiv=""refresh"" content=""0; url="_target_""""), "Short link forwards to the Sleigh Board page")
		do $$$AssertTrue(page [ ("href="""_target_""""), "Short link also offers a plain link")
		do $$$AssertTrue(page '[ "<script", "Short link needs no JavaScript")
	}
	do client.Close()
}

/// F4.8: one screen. The Sleigh Board is the page alone: no IRIS BI dashboard is installed and the page links to
/// none; its tabs come in reading order, today first, and the 12 blocks of the layout (SDD section 9, with F5.8)
/// are on it.
Method TestOneScreen()
{
	for name = "Sleigh Board/Sleigh Board.dashboard", "Sleigh Board/Sleigh Board Details.dashboard" {
		do $$$AssertNotTrue(##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(name), "No IRIS BI dashboard "_name)
	}
	do $$$AssertEquals(##class(%Dictionary.CompiledClass).%ExistsId("CrunchCo.Dashboard.SleighBoard"), 0, "No dashboard class")
	do $$$AssertEquals(##class(%Dictionary.CompiledClass).%ExistsId("CrunchCo.Monday.Page"), 0, "No second page")
	set tabs = "[""today"", ""Today""], [""suppliers"", ""Suppliers""], [""stock"", ""Stock""], [""humidity"", ""Humidity""], [""sales"", ""Sales""]"
	set script = ##class(CrunchCo.Board.Home).XData("Script")
	do $$$AssertTrue(script [ tabs, "Tabs in order: Today, Suppliers, Stock, Humidity, Sales")
	// Layout block (SDD) = title on the page: to-do, Frost Watch, near-expiry, sales and supplier on time, pack
	// first, Naughty or Nice, Fresh by Christmas, revenue, baskets, call list, use it or lose it.
	set titles = $listbuild("What to do first", "Frost Watch", "Near expiry", "Sales on time", "Suppliers on time", "Pack first",
		"On-time delivery by supplier", "Shelf life of the stock", "Revenue by gift basket", "Baskets this week", "Call list", "Use it or lose it")
	do $$$AssertEquals($listlength(titles), 12, "Twelve blocks")
	for i = 1:1:$listlength(titles) {
		do $$$AssertTrue(script [ $list(titles, i), "Block on the page: "_$list(titles, i))
	}
	do $$$AssertNotTrue(##class(CrunchCo.Board.Home).Html() [ "_DeepSee", "The page links to no IRIS BI page")
	do $$$AssertNotTrue(##class(CrunchCo.Board.Service).Board().%IsDefined("dashboard"), "The page data names no other screen")
}

/// F4.9: the palette of the visual identity, as CSS variables of the page, in a light and a dark theme; the
/// humidity chart takes its colors from the theme too.
Method TestPaletteApplied()
{
	set style = ##class(CrunchCo.Board.Home).XData("Style")
	set light = $piece(style, ":root[data-theme=dark]"), dark = $piece($piece(style, ":root[data-theme=dark]{", 2), "}")
	for pair = "bg:#F4F6F5", "card:#FFFFFF", "ink:#1F2A24", "ok:#2E7D4F", "warn:#B7791F", "crit:#C0392B" {
		do $$$AssertTrue(light [ ("--"_pair_";"), "Light theme --"_pair)
	}
	for pair = "bg:#0F1F18", "card:#16291F", "ink:#F2EFE6", "ok:#3DB97A", "warn:#D9A53A", "crit:#F06A60" {
		do $$$AssertTrue(dark [ ("--"_pair_";"), "Dark theme --"_pair)
	}
	set chart = $piece($piece(##class(CrunchCo.Board.Home).XData("Script"), "function chart()", 2), "function hoverChart(")
	do $$$AssertTrue(chart [ "<svg class=""chart""", "Humidity chart found")
	do $$$AssertNotTrue((chart [ "fill=""#") || (chart [ "stroke=""#") || (chart [ "fill:#"), "The chart has no fixed color")
}

/// F4.10: a button switches between the light and the dark theme without losing data or state. The theme is a
/// data-theme attribute set before the page is drawn (the saved choice, else the system setting); the button only
/// changes that attribute and keeps the choice, so the open tab and the chosen lot stay as they are.
Method TestDarkModeButton()
{
	set html = ##class(CrunchCo.Board.Home).Html()
	do $$$AssertTrue(html [ "<button class=""btn theme"" id=""theme""", "The header has the theme button")
	set boot = $find(html, "localStorage.getItem(""sleighboard.theme"")"), style = $find(html, "<style>")
	do $$$AssertTrue(boot && (boot < style), "The saved theme is applied before the style, so the page never flashes")
	do $$$AssertTrue(html [ "prefers-color-scheme: dark", "Without a saved choice, the system setting decides")
	set toggle = $piece($piece(##class(CrunchCo.Board.Home).XData("Script"), "function setTheme(", 2), "function themeButton(")
	do $$$AssertTrue(toggle [ "setAttribute(""data-theme"", t)", "The button switches the data-theme attribute")
	do $$$AssertTrue(toggle [ "localStorage.setItem(THEME, t)", "and keeps the choice")
	do $$$AssertNotTrue((toggle [ "load()") || (toggle [ "render()") || (toggle [ "reload"), "without reloading the data or redrawing the tab")
}

Method TestEveryStatusKPIShowsText()
{
	// F4.7: each KPI has a status text and a numeric health for the lamp (1 OK green, -0.5 WARNING light red, -1 CRITICAL red)
	for name = "WarehouseHumidity", "NearExpiryStockPct", "SalesOrdersOnTimePct", "OnTimeDelivery", "BasketsShip" {
		set row = ..KPI(name, $lb("Status", "Health"))
		do $$$AssertTrue($listfind($lb("OK", "WARNING", "CRITICAL", "NO DATA"), $listget(row, 1)), name_" status is text: "_$listget(row, 1))
		set health = $case($listget(row, 1), "OK": 1, "WARNING": -0.5, "CRITICAL": -1, : "")
		do $$$AssertEquals($listget(row, 2), health, name_" health matches its status")
	}
}

/// The page measures are also SCO Business KPIs (SCO KPI API), with the same numbers as the IRIS BI KPIs.
Method TestSCOBusinessKPIs()
{
	for name = "NearExpiryStock", "LateSalesOrders", "HumidityAlertsOpen" {
		do $$$AssertTrue($isobject(##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(name)), name_" is registered in SCO")
	}
	do ##class(CrunchCo.Humidity.AlertsCube).Refresh()
	new %request
	set %request = ##class(%CSP.Request).%New()
	set near = ..KPI("NearExpiryStockPct", $lb("NearExpiryQuantity", "TotalQuantity"))
	set value = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue("NearExpiryStock")
	set details = $select($isobject(value): value.values.%Get(0).details, 1: "")
	do $$$AssertEquals($select($isobject(details): details.rawValue, 1: ""), $list(near, 1), "SCO NearExpiryStock: units under 21 days")
	do $$$AssertEquals($select($isobject(details): details.baseValue, 1: ""), $list(near, 2), "SCO NearExpiryStock: all units")
	set late = ..KPI("SalesOrdersOnTimePct", $lb("LateSalesOrders"))
	set value = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue("LateSalesOrders")
	do $$$AssertEquals($select($isobject(value): value.values.%Get(0).value, 1: ""), $list(late, 1), "SCO LateSalesOrders = late orders on the page (1,166)")
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM CrunchCo_Humidity.Episode WHERE LocationId = ? AND ClosedAt IS NULL", ##class(CrunchCo.Config).Warehouse())
	do rs.%Next()
	set value = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue("HumidityAlertsOpen")
	do $$$AssertEquals($select($isobject(value): value.values.%Get(0).value, 1: ""), rs.%GetData(1), "SCO HumidityAlertsOpen = open alert episodes of the warehouse")
}

Method TestPageRoleReadsSCOOnly()
{
	// The page reads its KPIs as the logged-in user: F1 metrics and Pack first read SCO tables with dynamic SQL.
	// The page web application grants CrunchCo_Dashboard: SELECT on SC_Data, nothing more, and serves no IRIS BI page.
	set role = ##class(CrunchCo.Installer).#DASHBOARDROLE, user = "crunchco_f4_"_$job
	set path = ##class(CrunchCo.Board.Home).#WEBAPP
	new $namespace
	set $namespace = "%SYS"
	do ##class(Security.Users).Delete(user)
	do $$$AssertStatusOK(##class(Security.Users).Create(user, role, ##class(%PopulateUtils).StringMin(24, 24), "Sleigh Board F4 test"))
	for table = "SC_Data.SupplyShipment", "SC_Data.PurchaseOrder", "SC_Data.ProductInventory", "SC_Data.Supplier" {
		do $$$AssertEquals($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s", "SC"), 1, role_" can SELECT "_table)
	}
	do $$$AssertEquals($SYSTEM.SQL.Security.CheckPrivilege(user, 1, "SC_Data.ProductInventory", "u", "SC"), 0, role_" cannot UPDATE SCO data")
	set app = ##class(Security.Applications).%OpenId(path)
	do $$$AssertTrue($isobject(app) && 'app.DeepSeeEnabled, "The page web application serves no IRIS BI page")
	do:$isobject(app) $$$AssertTrue(app.MatchRoles.GetAt(1) [ (":"_role), "The page web application grants "_role)
	do ##class(Security.Users).Delete(user)
}

// ---------- helpers ----------

ClassMethod BucketNames() As %List
{
	quit $lb("Expired", "Under 21 days", "21 to 45 days", "Over 45 days")
}

/// $lb(expired, under21, from21to45, over45) quantities by reference SQL.
ClassMethod ReferenceBuckets(warehouse As %String, asOf As %String = "2026-12-11") As %List
{
	set ref = $zdateh(asOf, 3)
	set sql = "SELECT SUM(CASE WHEN DATE(expirationDate) < ? THEN quantity ELSE 0 END), SUM(CASE WHEN DATE(expirationDate) >= ? AND DATE(expirationDate) < ? THEN quantity ELSE 0 END), SUM(CASE WHEN DATE(expirationDate) >= ? AND DATE(expirationDate) <= ? THEN quantity ELSE 0 END), SUM(CASE WHEN DATE(expirationDate) > ? THEN quantity ELSE 0 END) FROM SC_Data.ProductInventory WHERE siteLocationId = ?"
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, ref, ref, ref + 21, ref + 21, ref + 45, ref + 45, warehouse)
	do rs.%Next()
	quit $lb(+rs.%GetData(1), +rs.%GetData(2), +rs.%GetData(3), +rs.%GetData(4))
}

/// Ship day of an order in SQL: last shipment day over lines that shipped something.
ClassMethod ShipDaySQL() As %String
{
	quit "(SELECT MAX(DATE(s.actualShipDate)) FROM SC_Data.SalesShipmentLine l JOIN SC_Data.SalesShipment s ON s.uid = l.salesShipmentId WHERE l.salesOrderId = o.uid AND l.quantityShipped > 0)"
}

/// counts(OnTime|Late|Pending) by reference SQL.
ClassMethod ReferenceSales(Output counts)
{
	kill counts
	set ref = $zdateh("2026-12-11", 3)
	set complete = "o.orderStatus IN ('Closed','FullShip')"
	set base = "SELECT COUNT(*) FROM SC_Data.SalesOrder o WHERE "
	set rs = ##class(%SQL.Statement).%ExecDirect(, base_complete_" AND DATE(o.committedShipDate) <= ? AND "_..ShipDaySQL()_" <= DATE(o.committedShipDate)", ref)
	do rs.%Next() set counts("OnTime") = rs.%GetData(1)
	set rs = ##class(%SQL.Statement).%ExecDirect(, base_"(("_complete_" AND DATE(o.committedShipDate) <= ? AND "_..ShipDaySQL()_" > DATE(o.committedShipDate)) OR (NOT "_complete_" AND DATE(o.committedShipDate) < ?))", ref, ref)
	do rs.%Next() set counts("Late") = rs.%GetData(1)
	set rs = ##class(%SQL.Statement).%ExecDirect(, base_"NOT "_complete_" AND DATE(o.committedShipDate) >= ?", ref)
	do rs.%Next() set counts("Pending") = rs.%GetData(1)
}

ClassMethod FirstOrder(where As %String, arg As %String) As %String
{
	set sql = "SELECT TOP 1 o.uid FROM SC_Data.SalesOrder o WHERE "_where_" ORDER BY o.uid"
	set rs = $select(arg = "": ##class(%SQL.Statement).%ExecDirect(, sql), 1: ##class(%SQL.Statement).%ExecDirect(, sql, arg))
	quit:'rs.%Next() ""
	quit rs.%GetData(1)
}

/// One KPI row (first series) for the given properties.
Method KPI(name As %String, props As %List) As %List
{
	set class = ##class(%DeepSee.Utils).%GetKPIClass(name)
	do $$$AssertTrue(class '= "", name_" KPI exists")
	quit:class="" ""
	set sc = $classmethod(class, "%GetKPIValueArray", name, .values, props)
	do $$$AssertStatusOK(sc, name_" computes")
	quit $get(values(1))
}

ClassMethod RunMDX(mdx As %String, Output sc As %Status) As %DeepSee.ResultSet
{
	set rs = ##class(%DeepSee.ResultSet).%New()
	set sc = rs.%PrepareMDX(mdx)
	quit:$$$ISERR(sc) ""
	set sc = rs.%Execute()
	quit:$$$ISERR(sc) ""
	quit rs
}

}
