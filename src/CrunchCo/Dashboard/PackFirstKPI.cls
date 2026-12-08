/// Pack first: for each product in the configured warehouse, the lot F2 (next-lot API) says to ship next;
/// the five with the earliest expiration date. Products with no eligible lot are left out.
Class CrunchCo.Dashboard.PackFirstKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

Parameter LIMIT = 5;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="PackFirst" displayName="Pack first"
  caption="Next lot to pack per product" sourceType="manual">
  <property name="ItemId" displayName="Product id"/>
  <property name="Lot" displayName="Lot"/>
  <property name="Expires" displayName="Expires"/>
  <property name="DaysLeft" displayName="Days left"/>
  <property name="Quantity" displayName="Units"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT DISTINCT %EXACT(productId) FROM SC_Data.ProductInventory WHERE %EXACT(siteLocationId) = ?", warehouse)
	quit:rs.%SQLCODE<0 $$$ERROR($$$SQLError, rs.%SQLCODE, rs.%Message)
	while rs.%Next() {
		set next = ##class(CrunchCo.Batch.Service).NextBatch(rs.%GetData(1), "", warehouse)
		continue:next.%IsDefined("error")
		set sorted(next.expirationDate, next.itemId) = next
	}
	set n = 0, day = ""
	for {
		set day = $order(sorted(day))
		quit:day=""
		set item = ""
		for {
			set item = $order(sorted(day, item), 1, next)
			quit:((item = "") || (n >= ..#LIMIT))
			set n = n + 1
			set ..%seriesNames(n) = ##class(CrunchCo.Dashboard.Inventory).ProductName(item)
			set ..%data(n, "ItemId") = item
			set ..%data(n, "Lot") = next.batchId
			set ..%data(n, "Expires") = next.expirationDate
			set ..%data(n, "DaysLeft") = next.daysToExpire
			set ..%data(n, "Quantity") = next.quantityOnHand
		}
		quit:n>=..#LIMIT
	}
	set ..%seriesCount = n
	quit $$$OK
}

}
