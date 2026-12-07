/// Registers OnTimeDelivery as an SCO Business KPI (SC.Core.Analytics.KPI.KpiDefinition) over the
/// SupplierDeliveries cube, so it shows in SCO's KPI API (/api/SC/scbi/v1/kpi/...). Decision Q5.
/// SCO conditions accept one member each (AND-combined), so the cube has a Counted dimension for the base.
Class CrunchCo.Supplier.SCOKpi
{

Parameter NAME = "OnTimeDelivery";

/// Create or update the definition for the configured warehouse. Idempotent.
ClassMethod Register() As %Status
{
	set sc = $$$OK
	try {
		set body = ..Definition(##class(CrunchCo.Config).Warehouse())
		set existing = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(..#NAME)
		if $isobject(existing) {
			set result = ##class(SC.Core.API.KPI.KpiApiImpl).UpdateKpiDefinition(..#NAME, body)
		} else {
			set result = ##class(SC.Core.API.KPI.KpiApiImpl).CreateKpiDefinition(body)
		}
		set def = ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(..#NAME)
		if '$isobject(def) {
			set sc = $$$ERROR($$$GeneralError, "SCO_KPI_NOT_REGISTERED: SCO did not store "_..#NAME_": "_$select($isobject($get(result)):result.%ToJSON(), 1:$get(result)))
		}
	} catch ex {
		set sc = ex.AsStatus()
	}
	quit sc
}

ClassMethod Definition(warehouse As %String) As %DynamicObject
{
	set inWarehouse = "[Warehouse].[H1].[Warehouse].&["_warehouse_"]"
	quit {
		"name": (..#NAME),
		"label": "Supplier On-Time Delivery",
		"description": "Share of supply deliveries that arrived on or before the requested date (by day)",
		"type": "DeepSee",
		"baseObject": "SupplyShipment",
		"status": "Active",
		"issueKpi": false,
		"deepseeKpiSpec": {
			"namespace": ($namespace),
			"cube": "SupplierDeliveries",
			"kpiMeasure": "%COUNT",
			"valueType": "percentage",
			"kpiConditions": ["[DeliveryStatus].[H1].[Status].&[OnTime]", (inWarehouse)],
			"baseConditions": ["[Counted].[H1].[Counted].&[Delivered]", (inWarehouse)],
			"kpiDimensions": [ {"name": "supplier", "label": "Supplier", "cubeDimension": "[Supplier].[H1].[Supplier]"} ]
		}
	}
}

}
