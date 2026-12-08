/// F4.2: share of the warehouse stock that expires in fewer than ExpiryWindowDays (the lots F2 cannot ship).
/// Total includes expired stock (decision Q18); expired quantity is shown apart.
/// Status (lower is better): OK up to NearExpiryWarningPct, WARNING up to NearExpiryCriticalPct, else CRITICAL.
Class CrunchCo.Dashboard.NearExpiryKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="NearExpiryStockPct" displayName="Near-expiry stock"
  caption="Near-expiry stock" sourceType="manual">
  <property name="NearExpiryPct" displayName="Near-expiry stock (%)" format="#.0"/>
  <property name="NearExpiryQuantity" displayName="Near-expiry units"/>
  <property name="TotalQuantity" displayName="Units in stock"/>
  <property name="ExpiredQuantity" displayName="Expired units"/>
  <property name="Status" displayName="Status"/>
  <property name="Health" displayName="Health"/>
  <property name="WarningPct" displayName="Warning above (%)"/>
  <property name="CriticalPct" displayName="Critical above (%)"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set buckets = ##class(CrunchCo.Dashboard.Buckets).Quantities(, .sc)
	quit:$$$ISERR(sc) sc
	set total = $list(buckets, 1) + $list(buckets, 2) + $list(buckets, 3) + $list(buckets, 4)
	set near = $list(buckets, 2)
	set pct = $select(total: $fnumber(near / total * 100, "", 1), 1: "")
	set warning = ##class(CrunchCo.Config).Get("NearExpiryWarningPct")
	set critical = ##class(CrunchCo.Config).Get("NearExpiryCriticalPct")
	set status = ##class(CrunchCo.Dashboard.Status).Lower(pct, warning, critical)
	set ..%seriesCount = 1
	set ..%seriesNames(1) = ##class(CrunchCo.Config).Warehouse()
	set ..%data(1, "NearExpiryPct") = pct
	set ..%data(1, "NearExpiryQuantity") = near
	set ..%data(1, "TotalQuantity") = total
	set ..%data(1, "ExpiredQuantity") = $list(buckets, 1)
	set ..%data(1, "Status") = status
	set ..%data(1, "Health") = ##class(CrunchCo.Dashboard.Status).Health(status)
	set ..%data(1, "WarningPct") = warning
	set ..%data(1, "CriticalPct") = critical
	quit $$$OK
}

}
