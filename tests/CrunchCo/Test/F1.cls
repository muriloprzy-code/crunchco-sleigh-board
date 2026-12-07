/// F1: supplier on-time delivery KPI (SDD section 6, acceptance F1.1 to F1.5).
/// Expected values come from reference SQL written here, independently of CrunchCo.Supplier.Metrics,
/// and from the hand-made scenarios in data/own_dataset/README.md (warehouse LOC-TEST-001).
Class CrunchCo.Test.F1 Extends %UnitTest.TestCase
{

Parameter CONTEST = "LOC-WARE-001";

Parameter OWN = "LOC-TEST-001";

Parameter CUBE = "SupplierDeliveries";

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

// ---------- F1.1 cube ----------

Method TestCubeAnswersBySupplier()
{
	for warehouse = ..#CONTEST, ..#OWN {
		set mdx = "SELECT {[Measures].[TotalDeliveries],[Measures].[OnTimeDeliveries]} ON 0, NON EMPTY [Supplier].[H1].[Supplier].Members ON 1 FROM ["_..#CUBE_"] %FILTER [Warehouse].[H1].[Warehouse].&["_warehouse_"]"
		set rs = ..RunMDX(mdx, .sc)
		do $$$AssertStatusOK(sc, "MDX by supplier runs for "_warehouse)
		continue:$$$ISERR(sc)
		do $$$AssertTrue(rs.%GetRowCount() > 0, "MDX returns supplier rows for "_warehouse)
	}
}

Method TestCubeHasProductMonthWeekDimensions()
{
	for level = "[Product].[H1].[Product]", "[PromisedDate].[H1].[Month]", "[PromisedDate].[H2].[Week]" {
		set rs = ..RunMDX("SELECT [Measures].[TotalDeliveries] ON 0, NON EMPTY "_level_".Members ON 1 FROM ["_..#CUBE_"]", .sc)
		do $$$AssertStatusOK(sc, "MDX by "_level_" runs")
		continue:$$$ISERR(sc)
		do $$$AssertTrue(rs.%GetRowCount() > 0, level_" has members")
	}
}

// ---------- F1.2 measures vs reference SQL ----------

Method TestCubeMeasuresMatchReferenceSQL()
{
	do ..ReferenceBySupplier(..#CONTEST, .ref)
	do $$$AssertEquals($order(ref("")) '= "", 1, "Reference SQL found contest suppliers")
	set mdx = "SELECT {[Measures].[TotalDeliveries],[Measures].[OnTimeDeliveries],[Measures].[LateDeliveries],[Measures].[AvgDelayDays],[Measures].[MaxDelayDays]} ON 0, NON EMPTY [Supplier].[H1].[Supplier].Members ON 1 FROM ["_..#CUBE_"] %FILTER [Warehouse].[H1].[Warehouse].&["_..#CONTEST_"]"
	set rs = ..RunMDX(mdx, .sc)
	do $$$AssertStatusOK(sc, "Measures MDX runs")
	quit:$$$ISERR(sc)
	set rows = rs.%GetRowCount()
	set supplierCount = 0, s = "" for { set s = $order(ref(s)) quit:s=""  set supplierCount = supplierCount + 1 }
	do $$$AssertEquals(rows, supplierCount, "One cube row per supplier with deliveries")
	for row = 1:1:rows {
		kill names
		do rs.%GetOrdinalLabel(.names, 2, row)
		set id = ..SupplierIdByName(names(1))
		do $$$AssertEquals(rs.%GetOrdinalValue(1, row), $list(ref(id), 1), id_" total deliveries")
		do $$$AssertEquals(rs.%GetOrdinalValue(2, row), $list(ref(id), 2), id_" on-time deliveries")
		do $$$AssertEquals(rs.%GetOrdinalValue(3, row), $list(ref(id), 3), id_" late deliveries")
		do $$$AssertTrue(..Close(rs.%GetOrdinalValue(4, row), $list(ref(id), 4)), id_" average delay "_rs.%GetOrdinalValue(4, row)_" vs "_$list(ref(id), 4))
		do $$$AssertEquals(+rs.%GetOrdinalValue(5, row), +$list(ref(id), 5), id_" max delay")
	}
}

Method TestServiceMatchesReferenceSQL()
{
	do ..ReferenceBySupplier(..#CONTEST, .ref)
	set stats = ##class(CrunchCo.Supplier.Metrics).SupplierStats(..#CONTEST)
	set iter = stats.%GetIterator()
	set seen = 0
	while iter.%GetNext(, .row) {
		set id = row.supplierId
		continue:'$data(ref(id))
		set seen = seen + 1
		do $$$AssertEquals(row.totalDeliveries, $list(ref(id), 1), id_" total")
		do $$$AssertEquals(row.onTimeDeliveries, $list(ref(id), 2), id_" on time")
		do $$$AssertEquals(row.lateDeliveries, $list(ref(id), 3), id_" late")
		do $$$AssertTrue(..Close(row.onTimeRate, 100 * $list(ref(id), 2) / $list(ref(id), 1)), id_" on-time rate")
		do $$$AssertTrue(..Close(row.avgDelayDays, $list(ref(id), 4)), id_" average delay (Embedded Python) "_row.avgDelayDays_" vs "_$list(ref(id), 4))
		do $$$AssertEquals(+row.maxDelayDays, +$list(ref(id), 5), id_" max delay")
		do $$$AssertEquals(+row.p90DelayDays, +$list(ref(id), 6), id_" P90 delay (Embedded Python)")
	}
	do $$$AssertEquals(seen, 6, "All 6 contest suppliers checked")
}

Method TestPythonDelayStats()
{
	set out = {}.%FromJSON(##class(CrunchCo.Supplier.Metrics).DelayStats("[1,2,3,10]"))
	do $$$AssertEquals(out.count, 4, "count")
	do $$$AssertTrue(..Close(out.avg, 4), "average of 1,2,3,10 is 4")
	do $$$AssertEquals(out.max, 10, "max")
	do $$$AssertEquals(out.p90, 10, "P90 nearest rank of 4 values is the 4th")
	set out = {}.%FromJSON(##class(CrunchCo.Supplier.Metrics).DelayStats("[1,2,3,4,5,6,7,8,9,10]"))
	do $$$AssertEquals(out.p90, 9, "P90 nearest rank of 1..10 is 9")
	set out = {}.%FromJSON(##class(CrunchCo.Supplier.Metrics).DelayStats("[]"))
	do $$$AssertEquals(out.count, 0, "Empty list: count 0")
	do $$$AssertEquals(out.avg, 0, "Empty list: average 0 (no late delivery)")
	do $$$AssertEquals(out.p90, 0, "Empty list: P90 0")
}

// ---------- F1.3 KPI ----------

Method TestKPIValueMatchesReferenceSQL()
{
	do ..ReferenceBySupplier(..#CONTEST, .ref)
	set (total, ontime) = 0, s = ""
	for { set s = $order(ref(s)) quit:s=""  set total = total + $list(ref(s), 1), ontime = ontime + $list(ref(s), 2) }
	do ..KPIValues("OnTimeDelivery", .v)
	do $$$AssertTrue(..Close(v("OnTimeRate"), 100 * ontime / total), "KPI on-time rate "_v("OnTimeRate")_" matches reference "_(100 * ontime / total))
	do $$$AssertEquals(v("OnTimeDeliveries"), ontime, "KPI on-time deliveries")
	do $$$AssertEquals(v("TotalDeliveries"), total, "KPI total deliveries")
	do $$$AssertEquals(v("Target"), 90, "KPI target defaults to 90")
	set expected = ##class(CrunchCo.Supplier.Metrics).StatusFor(v("OnTimeRate"))
	do $$$AssertEquals(v("Status"), expected, "KPI status text is "_expected)
}

Method TestStatusBands()
{
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(95), "OK", "95% with target 90 is OK")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(90), "OK", "Exactly on target is OK")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(85), "WARNING", "85% is WARNING (floor 80)")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(80), "WARNING", "Exactly on the floor is WARNING")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(79.9), "CRITICAL", "Below the floor is CRITICAL")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(""), "NO DATA", "No rate is NO DATA")
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("OnTimeTarget", 80))
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("OnTimeWarningFloor", 70))
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(85), "OK", "Changing the target changes the band without recompiling")
	do $$$AssertEquals(##class(CrunchCo.Supplier.Metrics).StatusFor(75), "WARNING", "Changing the floor changes the band")
}

Method TestKPIFollowsConfiguredWarehouse()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	do ..KPIValues("OnTimeDelivery", .v)
	// Own dataset: T001 0/4, T002 3/3, T003 0/1, T005 1/2 -> 4 of 10
	do $$$AssertEquals(v("TotalDeliveries"), 10, "Own warehouse has 10 counted deliveries")
	do $$$AssertEquals(v("OnTimeDeliveries"), 4, "Own warehouse has 4 on-time deliveries")
	do $$$AssertTrue(..Close(v("OnTimeRate"), 40), "Own warehouse on-time rate is 40%")
	do $$$AssertEquals(v("Status"), "CRITICAL", "40% is CRITICAL")
}

Method TestSCOBusinessKPIRegistered()
{
	set def = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName("OnTimeDelivery")
	do $$$AssertTrue($isobject(def), "OnTimeDelivery is registered as an SCO Business KPI")
	quit:'$isobject(def)
	do $$$AssertEquals(def.deepseeKpiSpec.cube, ..#CUBE, "SCO KPI reads the SupplierDeliveries cube")
	// GetKpiValue backs GET /api/SC/scbi/v1/kpi/values/{name} and reads its filters from %request.
	new %request
	set %request = ##class(%CSP.Request).%New()
	set value = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue("OnTimeDelivery")
	do $$$AssertTrue($isobject(value), "SCO returns a KPI value: "_$select($isobject(value):value.%ToJSON(), 1:value))
	do ..ReferenceBySupplier(..#CONTEST, .ref)
	set (total, ontime) = 0, s = ""
	for { set s = $order(ref(s)) quit:s=""  set total = total + $list(ref(s), 1), ontime = ontime + $list(ref(s), 2) }
	// SCO rounds "value" to a whole percent; its details carry the exact counts.
	set details = value.values.%Get(0).details
	do $$$AssertEquals(details.rawValue, ontime, "SCO KPI numerator = on-time deliveries")
	do $$$AssertEquals(details.baseValue, total, "SCO KPI base = counted deliveries")
	do $$$AssertEquals(value.values.%Get(0).value, $fnumber(100 * ontime / total, "", 0), "SCO KPI value is the rounded on-time rate")
}

// ---------- F1.4 worst five ----------

Method TestWorstFiveOrderOwnDataset()
{
	set worst = ##class(CrunchCo.Supplier.Metrics).WorstSuppliers(5, ..#OWN)
	do $$$AssertEquals(..Ids(worst), "SUP-T001,SUP-T003,SUP-T005,SUP-T002", "Order: rate ascending, then average delay descending; no-data supplier left out")
}

Method TestWorstFiveOrderContest()
{
	do ..ReferenceBySupplier(..#CONTEST, .ref)
	// Expected order from the reference values: rate asc, avg delay desc, id asc.
	set s = ""
	for { set s = $order(ref(s)) quit:s=""
		set rate = $list(ref(s), 2) / $list(ref(s), 1)
		set sorted($justify($fnumber(rate, "", 6), 12), $justify($fnumber(1000 - $list(ref(s), 4), "", 6), 14), s) = ""
	}
	set expected = "", (a, b, c) = ""
	for { set a = $order(sorted(a)) quit:a=""  for { set b = $order(sorted(a, b)) quit:b=""  for { set c = $order(sorted(a, b, c)) quit:c=""  set expected = expected _ $listbuild(c) } } }
	set expected = $listtostring($list(expected, 1, 5), ",")
	set worst = ##class(CrunchCo.Supplier.Metrics).WorstSuppliers(5, ..#CONTEST)
	do $$$AssertEquals(worst.%Size(), 5, "Five suppliers returned")
	do $$$AssertEquals(..Ids(worst), expected, "Worst five contest suppliers in reference order")
	do $$$AssertEquals(worst.%Get(0).supplierId, "SUP-0005", "SUP-0005 is the worst contest supplier")
}

Method TestWorstSuppliersKPI()
{
	do $$$AssertStatusOK(##class(CrunchCo.Config).Set("WarehouseLocationId", ..#OWN))
	set sc = ..LoadKPI("WorstSuppliers", .values, $listbuild("SupplierId", "OnTimeRate", "AvgDelayDays", "Status"))
	do $$$AssertStatusOK(sc, "WorstSuppliers KPI loads")
	do $$$AssertEquals($listget($get(values(1)), 1), "SUP-T001", "First row is the worst supplier")
	do $$$AssertEquals($listget($get(values(1)), 4), "CRITICAL", "Status text is carried with the row")
	do $$$AssertEquals($listget($get(values(4)), 1), "SUP-T002", "Fourth row is the best one with data")
	do $$$AssertEquals($data(values(5)), 0, "No fifth row: the no-data supplier is left out")
}

// ---------- F1.5 no data ----------

Method TestSupplierWithoutDeliveriesIsNoData()
{
	set row = ..StatsFor("SUP-T004", ..#OWN)
	do $$$AssertTrue($isobject(row), "SUP-T004 is listed for its warehouse")
	quit:'$isobject(row)
	do $$$AssertEquals(row.hasData, 0, "SUP-T004 has no data")
	do $$$AssertEquals(row.onTimeRate, "", "On-time rate is empty, not 0")
	do $$$AssertEquals(row.status, "NO DATA", "Status reads NO DATA")
	do $$$AssertEquals(row.totalDeliveries, 0, "Zero deliveries")
}

// ---------- Edge cases (SDD section 6) ----------

Method TestEdgeCases()
{
	set t5 = ..StatsFor("SUP-T005", ..#OWN)
	do $$$AssertEquals(t5.totalDeliveries, 2, "Partial delivery counts; inconsistent and undelivered shipments do not")
	do $$$AssertEquals(t5.onTimeDeliveries, 1, "Partial delivery on the promised day is on time")
	do $$$AssertEquals(t5.atRisk, 2, "Shipped-not-arrived and open PO past their promised date are at risk; in-transit future one is not")
	do $$$AssertTrue(..Close(t5.avgDelayDays, 5), "Average delay counts only the late delivery")
	set t3 = ..StatsFor("SUP-T003", ..#OWN)
	do $$$AssertEquals(t3.totalDeliveries, 1, "Single-delivery supplier is counted")
	do $$$AssertTrue(..Close(t3.onTimeRate, 0), "Single late delivery gives 0%")
	set t2 = ..StatsFor("SUP-T002", ..#OWN)
	do $$$AssertTrue(..Close(t2.onTimeRate, 100), "Delivery on the promised day is on time")
	do $$$AssertEquals(+t2.avgDelayDays, 0, "No late delivery: average delay 0")
	set t1 = ..StatsFor("SUP-T001", ..#OWN)
	do $$$AssertTrue(..Close(t1.avgDelayDays, 4), "SUP-T001 average delay 4")
	do $$$AssertEquals(+t1.p90DelayDays, 10, "SUP-T001 P90 delay 10")
	do $$$AssertEquals(t1.totalDeliveries, 4, "Delivery on the reference date counts")
}

Method TestInconsistentDeliveryIsExcludedAndLogged()
{
	set excluded = ##class(CrunchCo.Supplier.Metrics).ExcludedDeliveries(..#OWN)
	set found = 0, iter = excluded.%GetIterator()
	while iter.%GetNext(, .row) { set:row.shipmentId="SS-T005-3" found = 1, reason = row.reason }
	do $$$AssertTrue(found, "SS-T005-3 (arrived before its PO was placed) is reported as excluded")
	do $$$AssertEquals($get(reason), "ARRIVAL_BEFORE_ORDER", "Exclusion reason")
	do $$$AssertTrue($data(^CrunchCo.Log("ExcludedDelivery", "SS-T005-3")), "Exclusion is logged")
	set rs = ..RunMDX("SELECT [Measures].[%COUNT] ON 0 FROM ["_..#CUBE_"] WHERE [DeliveryStatus].[H1].[Status].&[Excluded]", .sc)
	do $$$AssertStatusOK(sc, "Excluded member query runs")
	do $$$AssertTrue(rs.%GetOrdinalValue(1, 1) >= 1, "Cube marks the inconsistent shipment as Excluded")
}

// ---------- helpers ----------

/// Reference values per supplier for delivered, consistent shipments up to the reference date:
/// ref(id) = $lb(total, onTime, late, avgDelayOfLate, maxDelay, p90NearestRank)
Method ReferenceBySupplier(warehouse As %String, Output ref)
{
	kill ref
	set sql = "SELECT s.supplierId, DATEDIFF('dd', s.requestedTimeOfArrival, s.actualTimeOfArrival) AS d "_
		"FROM SC_Data.SupplyShipment s "_
		"WHERE s.destinationLocationId = ? AND s.actualTimeOfArrival IS NOT NULL "_
		"AND CAST(s.actualTimeOfArrival AS DATE) <= TO_DATE('2026-12-11','YYYY-MM-DD') "_
		"AND NOT EXISTS (SELECT 1 FROM SC_Data.SupplyShipmentLine l JOIN SC_Data.PurchaseOrder p ON p.uid = l.purchaseOrderId "_
		"WHERE l.supplyShipmentId = s.uid AND CAST(s.actualTimeOfArrival AS DATE) < CAST(p.orderPlacedDate AS DATE)) "_
		"ORDER BY s.supplierId, d"
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, warehouse)
	while rs.%Next() {
		set id = rs.%GetData(1), d = rs.%GetData(2)
		set n(id) = $get(n(id)) + 1
		if d > 0 { set late(id) = $get(late(id)) + 1, sum(id) = $get(sum(id)) + d, lates(id, late(id)) = d }
	}
	set id = ""
	for { set id = $order(n(id)) quit:id=""
		set lt = +$get(late(id))
		set avg = $select(lt:sum(id) / lt, 1:0)
		set max = $select(lt:lates(id, lt), 1:0)
		set rank = (0.9 * lt) \ 1 + ((0.9 * lt) # 1 > 0)  // nearest rank: ceiling(0.9 * n)
		set p90 = $select(lt:lates(id, rank), 1:0)
		set ref(id) = $listbuild(n(id), n(id) - lt, lt, avg, max, p90)
	}
}

Method StatsFor(supplierId As %String, warehouse As %String) As %DynamicObject
{
	set iter = ##class(CrunchCo.Supplier.Metrics).SupplierStats(warehouse).%GetIterator()
	while iter.%GetNext(, .row) { return:row.supplierId=supplierId row }
	quit ""
}

Method KPIValues(kpi As %String, Output v)
{
	kill v
	set props = $listbuild("OnTimeRate", "OnTimeDeliveries", "TotalDeliveries", "Target", "Status")
	set sc = ..LoadKPI(kpi, .values, props)
	do $$$AssertStatusOK(sc, kpi_" KPI loads")
	// values(series) = $lb(property values in props order)
	for i = 1:1:$listlength(props) { set v($list(props, i)) = $listget($get(values(1)), i) }
}

/// Load a KPI the way a dashboard does: through its class, found by KPI name.
Method LoadKPI(kpi As %String, Output values, props As %List) As %Status
{
	kill values
	set class = ##class(%DeepSee.Utils).%GetKPIClass(kpi, .sc)
	quit:$$$ISERR(sc) sc
	quit $classmethod(class, "%GetKPIValueArray", kpi, .values, props)
}

Method RunMDX(mdx As %String, Output sc As %Status) As %DeepSee.ResultSet
{
	set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect(mdx, , .sc)
	quit rs
}

Method SupplierIdByName(name As %String) As %String
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Supplier WHERE name = ?", name)
	quit $select(rs.%Next():rs.%GetData(1), 1:"")
}

Method Ids(arr As %DynamicArray) As %String
{
	set out = "", iter = arr.%GetIterator()
	while iter.%GetNext(, .row) { set out = out _ $select(out="":"", 1:",") _ row.supplierId }
	quit out
}

ClassMethod Close(a, b) As %Boolean
{
	quit:(a = "")||(b = "") (a = b)
	quit $zabs(a - b) < 0.0001
}

}
