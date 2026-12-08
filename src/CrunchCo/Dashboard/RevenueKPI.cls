/// F4.4: revenue by product (gift basket), from SCO's own SalesOrderLineCube, highest first.
Class CrunchCo.Dashboard.RevenueKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="RevenueByProduct" displayName="Revenue by product"
  caption="Revenue by product" sourceType="manual">
  <property name="Revenue" displayName="Revenue (USD)" format="#,#.##"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set mdx = "SELECT [Measures].[lineValue] ON 0, NON EMPTY ORDER([productFamily].[H1].[productName].Members, [Measures].[lineValue], BDESC) ON 1 FROM [SalesOrderLineCube]"
	set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect(mdx, , .sc)
	quit:$$$ISERR(sc) sc
	set ..%seriesCount = rs.%GetRowCount()
	for r = 1:1:rs.%GetRowCount() {
		kill label
		do rs.%GetOrdinalLabel(.label, 2, r)
		set ..%seriesNames(r) = $get(label(1))
		set ..%data(r, "Revenue") = rs.%GetOrdinalValue(1, r)
	}
	quit $$$OK
}

}
