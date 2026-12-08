/// F5.8 "Call list": the five suppliers to call first (F5.3): shipments past their ETA, purchase order lines past
/// the requested date, and how many baskets wait on their late parts.
Class CrunchCo.Monday.CallListKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

Parameter LIMIT = 5;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="CallList" displayName="Call list"
  caption="Suppliers with late deliveries, most urgent first" sourceType="manual">
  <property name="LateShipments" displayName="Late trucks"/>
  <property name="LateUnits" displayName="Late units"/>
  <property name="DaysLate" displayName="Days late"/>
  <property name="BasketsWaiting" displayName="Baskets waiting"/>
  <property name="WaitingFor" displayName="Waiting for"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	quit:view.%IsDefined("error") $$$ERROR($$$GeneralError, view.error.code_": "_view.error.message)
	set iter = view.calls.%GetIterator(), n = 0
	while iter.%GetNext(, .call) {
		quit:n>=..#LIMIT
		set n = n + 1
		set ..%seriesNames(n) = call.name
		set ..%data(n, "LateShipments") = call.lateShipments
		set ..%data(n, "LateUnits") = call.lateShipmentUnits + call.overdueLineUnits
		set ..%data(n, "DaysLate") = call.daysLate
		set ..%data(n, "BasketsWaiting") = call.basketsWaiting
		set ..%data(n, "WaitingFor") = $select(call.waitingFor = "": "-", 1: call.waitingFor)
	}
	set ..%seriesCount = n
	quit $$$OK
}

}
