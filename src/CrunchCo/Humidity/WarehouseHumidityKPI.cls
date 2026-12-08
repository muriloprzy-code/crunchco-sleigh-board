/// KPI WarehouseHumidity (F3 and the Frost Watch widget of the dashboard): current and forecast humidity of the
/// configured warehouse, the threshold, the status as text and whether the data is fresh or stale.
Class CrunchCo.Humidity.WarehouseHumidityKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi name="WarehouseHumidity" displayName="Warehouse humidity" sourceType="manual" caption="Frost Watch">
<property name="CurrentHumidity" displayName="Current humidity (%)" columnNo="1"/>
<property name="ForecastMax" displayName="Forecast peak, next 48 h (%)" columnNo="2"/>
<property name="Threshold" displayName="Threshold (%)" columnNo="3"/>
<property name="Status" displayName="Status" columnNo="4"/>
<property name="Health" displayName="Health" columnNo="9"/>
<property name="AlertOpen" displayName="Alert open" columnNo="5"/>
<property name="ReadingTime" displayName="Reading time" columnNo="6"/>
<property name="DataStatus" displayName="Data" columnNo="7"/>
<property name="IssueId" displayName="SCO issue" columnNo="8"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set state = ##class(CrunchCo.Humidity.Monitor).State()
	set ..%seriesCount = 1
	set ..%seriesNames(1) = state.location
	set ..%data(1, "CurrentHumidity") = state.current
	set ..%data(1, "ForecastMax") = state.forecastMax
	set ..%data(1, "Threshold") = state.threshold
	set ..%data(1, "Status") = state.status
	set ..%data(1, "Health") = ##class(CrunchCo.Dashboard.Status).Health(state.status)
	set ..%data(1, "AlertOpen") = state.alertOpen
	set ..%data(1, "ReadingTime") = state.currentTime
	set ..%data(1, "DataStatus") = $select(state.stale: "STALE", 1: "FRESH")
	set ..%data(1, "IssueId") = state.issueId
	quit $$$OK
}

}
