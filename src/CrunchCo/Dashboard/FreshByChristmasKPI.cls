/// Fresh by Christmas: warehouse stock per expiration bucket at the reference date, in bucket order.
Class CrunchCo.Dashboard.FreshByChristmasKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="FreshByChristmas" displayName="Fresh by Christmas"
  caption="Stock by expiry bucket" sourceType="manual">
  <property name="Quantity" displayName="Units"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set buckets = ##class(CrunchCo.Dashboard.Buckets).Quantities(, .sc)
	quit:$$$ISERR(sc) sc
	set names = ##class(CrunchCo.Dashboard.Inventory).BucketNames()
	set ..%seriesCount = 4
	for b = 1:1:4 {
		set ..%seriesNames(b) = $list(names, b)
		set ..%data(b, "Quantity") = $list(buckets, b)
	}
	quit $$$OK
}

}
