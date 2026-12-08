/// F4.3: share of the sales orders due by the reference date that shipped complete by the committed ship day.
/// Pending orders (incomplete, due today or later) are shown apart and are not in the total.
/// Status (higher is better): OK at or above SalesOnTimeTarget, WARNING at or above SalesOnTimeWarningFloor.
Class CrunchCo.Dashboard.SalesOnTimeKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="SalesOrdersOnTimePct" displayName="Sales orders on time"
  caption="Sales orders on time" sourceType="manual">
  <property name="OnTimePct" displayName="On time (%)" format="#.0"/>
  <property name="OnTimeSalesOrders" displayName="On-time orders"/>
  <property name="LateSalesOrders" displayName="Late orders"/>
  <property name="TotalDue" displayName="Orders due"/>
  <property name="PendingSalesOrders" displayName="Pending orders"/>
  <property name="Status" displayName="Status"/>
  <property name="Target" displayName="Target (%)"/>
  <property name="WarningFloor" displayName="Warning floor (%)"/>
  <property name="Health" displayName="Health"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set mdx = "SELECT {[Measures].[OnTimeSalesOrders],[Measures].[LateSalesOrders],[Measures].[PendingSalesOrders]} ON 0 FROM [SleighSalesOrders]"
	set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect(mdx, , .sc)
	quit:$$$ISERR(sc) sc
	set ontime = +rs.%GetOrdinalValue(1, 1), late = +rs.%GetOrdinalValue(2, 1), pending = +rs.%GetOrdinalValue(3, 1)
	set total = ontime + late
	set pct = $select(total: $fnumber(ontime / total * 100, "", 1), 1: "")
	set target = ##class(CrunchCo.Config).Get("SalesOnTimeTarget")
	set floor = ##class(CrunchCo.Config).Get("SalesOnTimeWarningFloor")
	set status = ##class(CrunchCo.Dashboard.Status).Higher(pct, target, floor)
	set ..%seriesCount = 1
	set ..%seriesNames(1) = "All sales orders"
	set ..%data(1, "OnTimePct") = pct
	set ..%data(1, "OnTimeSalesOrders") = ontime
	set ..%data(1, "LateSalesOrders") = late
	set ..%data(1, "TotalDue") = total
	set ..%data(1, "PendingSalesOrders") = pending
	set ..%data(1, "Status") = status
	set ..%data(1, "Target") = target
	set ..%data(1, "WarningFloor") = floor
	set ..%data(1, "Health") = ##class(CrunchCo.Dashboard.Status).Health(status)
	quit $$$OK
}

}
