/// Stock quantity per expiration bucket for the configured warehouse, from the SleighInventory cube.
Class CrunchCo.Dashboard.Buckets
{

/// $lb(expired, under window, window to 45 days, over 45 days) quantities.
ClassMethod Quantities(warehouse As %String = {##class(CrunchCo.Config).Warehouse()}, Output sc As %Status) As %List
{
	set names = ##class(CrunchCo.Dashboard.Inventory).BucketNames()
	set mdx = "SELECT [Measures].[Quantity] ON 0, [ExpiryBucket].[H1].[Bucket].Members ON 1 FROM [SleighInventory] %FILTER [Location].[H1].[Location].&["_warehouse_"]"
	set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect(mdx, , .sc)
	quit:$$$ISERR(sc) ""
	for r = 1:1:rs.%GetRowCount() {
		kill label
		do rs.%GetOrdinalLabel(.label, 2, r)
		set qty($get(label(1))) = +rs.%GetOrdinalValue(1, r)
	}
	set out = ""
	for b = 1:1:4 { set out = out_$lb(+$get(qty($list(names, b)))) }
	quit out
}

}
