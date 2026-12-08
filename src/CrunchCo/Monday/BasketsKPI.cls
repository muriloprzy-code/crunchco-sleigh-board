/// F5.8 "Will the baskets ship?": open orders committed in the next ShortageHorizonDays (overdue included) and
/// whether their baskets can be built from stock on hand (Ready), need stock in transit (Waiting) or not in time
/// (At risk). Status OK when all are ready, WARNING when some wait on trucks, CRITICAL when some are at risk.
Class CrunchCo.Monday.BasketsKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="BasketsShip" displayName="Will the baskets ship?"
  caption="Orders due this week: ready, waiting on trucks, at risk" sourceType="manual">
  <property name="Status" displayName="Status"/>
  <property name="Health" displayName="Health"/>
  <property name="Orders" displayName="Orders"/>
  <property name="Ready" displayName="Ready"/>
  <property name="Waiting" displayName="Waiting on trucks"/>
  <property name="AtRisk" displayName="At risk"/>
  <property name="Baskets" displayName="Baskets"/>
  <property name="DueBy" displayName="Due by"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	quit:view.%IsDefined("error") $$$ERROR($$$GeneralError, view.error.code_": "_view.error.message)
	set b = view.baskets
	set ..%seriesCount = 1
	set ..%seriesNames(1) = "Orders due by "_view.horizonEnd
	set ..%data(1, "Status") = b.status
	set ..%data(1, "Health") = b.health
	set ..%data(1, "Orders") = b.orders
	set ..%data(1, "Ready") = b.ordersReady
	set ..%data(1, "Waiting") = b.ordersWaiting
	set ..%data(1, "AtRisk") = b.ordersAtRisk
	set ..%data(1, "Baskets") = b.baskets
	set ..%data(1, "DueBy") = view.horizonEnd
	quit $$$OK
}

}
