/// F5.8 "Use it or lose it": the five lots the demand plan will not use before their last shipping day (F5.5),
/// earliest first: ship them, bundle them or promote them before they are lost.
Class CrunchCo.Monday.UseOrLoseKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

Parameter LIMIT = 5;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="UseOrLose" displayName="Use it or lose it"
  caption="Stock the forecast will not use in time" sourceType="manual">
  <property name="Units" displayName="Units at risk"/>
  <property name="UseBy" displayName="Use by"/>
  <property name="ItemId" displayName="Product id"/>
  <property name="Lot" displayName="Lot"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	quit:view.%IsDefined("error") $$$ERROR($$$GeneralError, view.error.code_": "_view.error.message)
	set iter = view.useOrLose.%GetIterator(), n = 0
	while iter.%GetNext(, .row) {
		quit:n>=..#LIMIT
		set n = n + 1
		set ..%seriesNames(n) = row.name
		set ..%data(n, "Units") = row.units
		set ..%data(n, "UseBy") = row.useBy
		set ..%data(n, "ItemId") = row.itemId
		set ..%data(n, "Lot") = row.lotId
	}
	set ..%seriesCount = n
	quit $$$OK
}

}
