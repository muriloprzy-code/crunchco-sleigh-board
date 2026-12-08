/// F1.3: overall supplier on-time delivery for the configured warehouse, with target and status bands.
/// Rate and counts come from the SupplierDeliveries cube; at-risk count from CrunchCo.Supplier.Metrics.
/// Status: OK (rate &gt;= OnTimeTarget), WARNING (&gt;= OnTimeWarningFloor), CRITICAL, or NO DATA.
Class CrunchCo.Supplier.OnTimeDeliveryKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="OnTimeDelivery" displayName="Supplier on-time rate"
  caption="Supplier on-time rate" sourceType="manual">
  <property name="OnTimeRate" displayName="On-time rate (%)" format="#.0"/>
  <property name="OnTimeDeliveries" displayName="On-time deliveries"/>
  <property name="TotalDeliveries" displayName="Deliveries"/>
  <property name="LateDeliveries" displayName="Late deliveries"/>
  <property name="AtRiskDeliveries" displayName="At risk"/>
  <property name="Target" displayName="Target (%)"/>
  <property name="WarningFloor" displayName="Warning floor (%)"/>
  <property name="Status" displayName="Status"/>
  <property name="Health" displayName="Health"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set warehouse = ##class(CrunchCo.Config).Warehouse()
	set mdx = "SELECT {[Measures].[OnTimeDeliveries],[Measures].[TotalDeliveries],[Measures].[LateDeliveries]} ON 0 FROM [SupplierDeliveries] %FILTER [Warehouse].[H1].[Warehouse].&["_warehouse_"]"
	set rs = ##class(%DeepSee.ResultSet).%ExecuteDirect(mdx, , .sc)
	quit:$$$ISERR(sc) sc
	set ontime = +rs.%GetOrdinalValue(1, 1), total = +rs.%GetOrdinalValue(2, 1), late = +rs.%GetOrdinalValue(3, 1)
	set rate = $select(total:100 * ontime / total, 1:"")
	set ..%seriesCount = 1
	set ..%seriesNames(1) = "All suppliers"
	set ..%data(1, "OnTimeRate") = rate
	set ..%data(1, "OnTimeDeliveries") = ontime
	set ..%data(1, "TotalDeliveries") = total
	set ..%data(1, "LateDeliveries") = late
	set ..%data(1, "AtRiskDeliveries") = ##class(CrunchCo.Supplier.Metrics).Overall(warehouse).atRisk
	set ..%data(1, "Target") = ##class(CrunchCo.Config).Get("OnTimeTarget")
	set ..%data(1, "WarningFloor") = ##class(CrunchCo.Config).Get("OnTimeWarningFloor")
	set ..%data(1, "Status") = ##class(CrunchCo.Supplier.Metrics).StatusFor(rate)
	set ..%data(1, "Health") = ##class(CrunchCo.Dashboard.Status).Health(..%data(1, "Status"))
	quit $$$OK
}

}
