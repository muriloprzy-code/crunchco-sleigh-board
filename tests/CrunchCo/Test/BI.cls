/// Bonus "Business Intelligence visualization": the SQL views that Power BI (or any BI tool) reads over ODBC.
/// Each view gives readable columns over an IRIS BI cube, so a report shows the same numbers as the Sleigh Board
/// page and its KPIs. Read only.
Class CrunchCo.Test.BI Extends %UnitTest.TestCase
{

/// Views of the schema CrunchCo_BI.
Parameter VIEWS = "Stock,SalesOrders,SupplierDeliveries,Revenue";

/// First column of the first row of a query (a sum or a count).
Method Value(sql As %String, args...) As %String
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, sql, args...)
	do $$$AssertEquals(rs.%SQLCODE, 0, "Query runs: "_sql)
	quit $select(rs.%SQLCODE < 0: "", rs.%Next(): rs.%GetData(1), 1: "")
}

/// First row of a query in ODBC format (dates as YYYY-MM-DD), its columns joined by "|" ("" when there is no row).
Method Line(sql As %String, args...) As %String
{
	set statement = ##class(%SQL.Statement).%New(1)
	set sc = statement.%Prepare(sql)
	do $$$AssertStatusOK(sc, "Query compiles: "_sql)
	quit:$$$ISERR(sc) ""
	set rs = statement.%Execute(args...), line = ""
	if rs.%Next() {
		for i = 1:1:rs.%ResultColumnCount { set line = line _ $select(i > 1: "|", 1: "") _ rs.%GetData(i) }
	}
	quit line
}

/// Name of an SCO product.
Method Product(uid As %String) As %String
{
	quit ..Value("SELECT name FROM SC_Data.Product WHERE uid = ?", uid)
}

/// Every view exists, has rows and only readable column names (no hashed cube column such as Dx123 or Mx123).
Method TestViewsReadable()
{
	for i = 1:1:$length(..#VIEWS, ",") {
		set view = $piece(..#VIEWS, ",", i), columns = 0
		set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'CrunchCo_BI' AND TABLE_NAME = ?", view)
		while rs.%Next() {
			set columns = columns + 1, column = rs.%GetData(1)
			do $$$AssertNotTrue(column ? 1(1"Dx",1"Mx")1.N.E, view_"."_column_" is readable")
		}
		do $$$AssertTrue(columns >= 3, "View CrunchCo_BI."_view_" has its columns")
		do $$$AssertTrue(..Value("SELECT COUNT(*) FROM CrunchCo_BI."_view) > 0, "View CrunchCo_BI."_view_" has rows")
	}
}

/// Stock: the units of the warehouse and those expiring within 21 days are the KPI NearExpiryStockPct numbers.
Method TestStockMatchesNearExpiryKPI()
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set kpi = ##class(CrunchCo.Board.Service).KPI("NearExpiryStockPct").%Get(0)
	do $$$AssertEquals(..Value("SELECT SUM(Units) FROM CrunchCo_BI.Stock WHERE Location = ?", warehouse), kpi.TotalQuantity, "Units in stock")
	do $$$AssertEquals(..Value("SELECT SUM(Units) FROM CrunchCo_BI.Stock WHERE Location = ? AND ExpiryBucket = 'Under 21 days'", warehouse), kpi.NearExpiryQuantity, "Units expiring within 21 days")
	do $$$AssertEquals(..Value("SELECT COUNT(DISTINCT ExpiryBucket) FROM CrunchCo_BI.Stock"), ..Value("SELECT COUNT(DISTINCT BucketOrder) FROM CrunchCo_BI.Stock"), "One sort order per expiry bucket")
}

/// Sales orders: on-time and late orders are the KPI SalesOrdersOnTimePct numbers, and Result names them.
Method TestSalesOrdersMatchKPI()
{
	set kpi = ##class(CrunchCo.Board.Service).KPI("SalesOrdersOnTimePct").%Get(0)
	do $$$AssertEquals(..Value("SELECT SUM(OnTime) FROM CrunchCo_BI.SalesOrders"), kpi.OnTimeSalesOrders, "On-time orders")
	do $$$AssertEquals(..Value("SELECT SUM(Late) FROM CrunchCo_BI.SalesOrders"), kpi.LateSalesOrders, "Late orders")
	do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SalesOrders WHERE Result = 'On time'"), kpi.OnTimeSalesOrders, "Result On time")
	do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SalesOrders WHERE Result = 'Late'"), kpi.LateSalesOrders, "Result Late")
}

/// Supplier deliveries to the warehouse: on time, late and counted are the F1 KPI OnTimeDelivery numbers.
Method TestSupplierDeliveriesMatchF1()
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set kpi = ##class(CrunchCo.Board.Service).KPI("OnTimeDelivery").%Get(0)
	do $$$AssertEquals(..Value("SELECT SUM(OnTime) FROM CrunchCo_BI.SupplierDeliveries WHERE Location = ?", warehouse), kpi.OnTimeDeliveries, "On-time deliveries")
	do $$$AssertEquals(..Value("SELECT SUM(Late) FROM CrunchCo_BI.SupplierDeliveries WHERE Location = ?", warehouse), kpi.LateDeliveries, "Late deliveries")
	do $$$AssertEquals(..Value("SELECT SUM(Counted) FROM CrunchCo_BI.SupplierDeliveries WHERE Location = ?", warehouse), kpi.TotalDeliveries, "Deliveries counted")
	do $$$AssertEquals(..Value("SELECT SUM(AtRisk) FROM CrunchCo_BI.SupplierDeliveries WHERE Location = ?", warehouse), kpi.AtRiskDeliveries, "Deliveries at risk")
}

/// Supplier deliveries per supplier (Power BI page "Supplier follow-up"), in the contest warehouse and in the own
/// dataset's warehouse: on-time, late and at-risk rows and the average delay are the F1 numbers of
/// CrunchCo.Supplier.Metrics, open purchase orders past their promised date without a shipment included.
Method TestSupplierDeliveriesPerSupplierMatchF1()
{
	for warehouse = ##class(CrunchCo.Config).Warehouse(), "LOC-TEST-001" {
		set iter = ##class(CrunchCo.Supplier.Metrics).SupplierStats(warehouse).%GetIterator()
		while iter.%GetNext(, .stats) {
			set supplier = stats.supplierName, name = warehouse_", "_supplier
			set from = " FROM CrunchCo_BI.SupplierDeliveries WHERE Location = ? AND Supplier = ?"
			do $$$AssertEquals(+..Value("SELECT SUM(OnTime)"_from, warehouse, supplier), stats.onTimeDeliveries, name_": on time")
			do $$$AssertEquals(+..Value("SELECT SUM(Late)"_from, warehouse, supplier), stats.lateDeliveries, name_": late")
			do $$$AssertEquals(+..Value("SELECT SUM(AtRisk)"_from, warehouse, supplier), stats.atRisk, name_": at risk")
			do $$$AssertEquals(+..Value("SELECT COUNT(*)"_from_" AND Status = 'At risk'", warehouse, supplier), stats.atRisk, name_": rows at risk")
			do $$$AssertEquals($fnumber(..Value("SELECT AVG(LateDays)"_from, warehouse, supplier), "", 2), $fnumber(stats.avgDelayDays, "", 2), name_": average delay")
		}
	}
}

/// The details Sam needs to call a supplier, on the own dataset (data/own_dataset/README.md): a late delivery, a
/// shipment at risk and an open purchase order at risk with no shipment, the last two with their days past the
/// promised date at the reference date. One row per shipment, every row with its order, products, units and promise.
Method TestSupplierDeliveriesDetails()
{
	set sql = "SELECT Location, Supplier, Status, Shipment, PurchaseOrder, Products, Units, Promised, Arrived, Expected, LateDays, OverdueDays FROM CrunchCo_BI.SupplierDeliveries WHERE PurchaseOrder = ?"
	set expected("PO-T001-4") = "LOC-TEST-001|Test Always Late Treats|Late|SS-T001-4|PO-T001-4|"_..Product("PART004")_"|100|2026-12-01|2026-12-11|2026-12-10|10|"
	set expected("PO-T005-2") = "LOC-TEST-001|Test Edge Case Supply|At risk|SS-T005-2|PO-T005-2|"_..Product("PART005")_"|50|2026-12-08||2026-12-08||3"
	set expected("PO-T005-6") = "LOC-TEST-001|Test Edge Case Supply|At risk||PO-T005-6|"_..Product("PART006")_"|50|2026-12-07||||4"
	set order = ""
	for {
		set order = $order(expected(order))
		quit:order=""
		do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SupplierDeliveries WHERE PurchaseOrder = ?", order), 1, order_": one row")
		do $$$AssertEquals(..Line(sql, order), expected(order), order_": details")
	}
	do $$$AssertEquals(..Value("SELECT COUNT(Shipment) - COUNT(DISTINCT Shipment) FROM CrunchCo_BI.SupplierDeliveries"), 0, "One row per shipment")
	do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SupplierDeliveries d JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = d.Shipment WHERE %EXACT(d.PurchaseOrder) <> %EXACT(l.purchaseOrderId)"), 0, "Purchase orders exactly as in SCO (contest ids are lowercase)")
	do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SupplierDeliveries WHERE PurchaseOrder IS NULL OR Products IS NULL OR Units IS NULL OR Promised IS NULL"), 0, "Every row has its purchase order, products, units and promised date")
	do $$$AssertEquals(..Value("SELECT COUNT(*) FROM CrunchCo_BI.SupplierDeliveries WHERE (Status = 'At risk' AND (OverdueDays IS NULL OR OverdueDays <= 0)) OR (Status <> 'At risk' AND OverdueDays IS NOT NULL)"), 0, "Days past the promised date only on rows at risk, always positive")
}

/// Revenue: the total and the gift baskets are the KPI RevenueByProduct rows.
Method TestRevenueMatchesKPI()
{
	set rows = ##class(CrunchCo.Board.Service).KPI("RevenueByProduct"), total = 0
	for i = 0:1:rows.%Size() - 1 {
		set total = total + rows.%Get(i).Revenue
	}
	do $$$AssertTrue(rows.%Size() > 0, "KPI RevenueByProduct has rows")
	do $$$AssertEquals($fnumber(..Value("SELECT SUM(Revenue) FROM CrunchCo_BI.Revenue"), "", 2), $fnumber(total, "", 2), "Total revenue")
	do $$$AssertEquals(..Value("SELECT COUNT(DISTINCT GiftBasket) FROM CrunchCo_BI.Revenue"), rows.%Size(), "Gift baskets")
}

}
