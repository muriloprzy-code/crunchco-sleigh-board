/// F1.4: the five worst suppliers of the configured warehouse ("Naughty or Nice" on the dashboard).
/// One series per supplier, worst first. Suppliers without deliveries ("no data") are left out.
Class CrunchCo.Supplier.WorstSuppliersKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

/// How many suppliers to list.
Parameter LIMIT = 5;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="WorstSuppliers" displayName="Worst suppliers"
  caption="Worst suppliers by on-time rate" sourceType="manual">
  <property name="SupplierId" displayName="Supplier id"/>
  <property name="OnTimeRate" displayName="On-time rate (%)" format="#.0"/>
  <property name="AvgDelayDays" displayName="Average delay (days)" format="#.0"/>
  <property name="P90DelayDays" displayName="P90 delay (days)"/>
  <property name="Status" displayName="Status"/>
  <property name="Health" displayName="Health"/>
  <property name="Deliveries" displayName="Deliveries"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set worst = ##class(CrunchCo.Supplier.Metrics).WorstSuppliers(..#LIMIT)
	set ..%seriesCount = worst.%Size()
	for i = 1:1:worst.%Size() {
		set row = worst.%Get(i - 1)
		set ..%seriesNames(i) = row.supplierName
		set ..%data(i, "SupplierId") = row.supplierId
		set ..%data(i, "OnTimeRate") = row.onTimeRate
		set ..%data(i, "AvgDelayDays") = row.avgDelayDays
		set ..%data(i, "P90DelayDays") = row.p90DelayDays
		set ..%data(i, "Status") = row.status
		set ..%data(i, "Health") = ##class(CrunchCo.Dashboard.Status).Health(row.status)
		set ..%data(i, "Deliveries") = row.totalDeliveries
	}
	quit $$$OK
}

}
