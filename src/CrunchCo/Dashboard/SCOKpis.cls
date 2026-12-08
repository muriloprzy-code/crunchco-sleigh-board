/// Registers Sleigh Board measures as SCO Business KPIs (SC.Core.Analytics.KPI.KpiDefinition), next to
/// OnTimeDelivery (CrunchCo.Supplier.SCOKpi), so they show in SCO's KPI API (/api/SC/scbi/v1/kpi/...):
/// <ul><li>NearExpiryStock: % of the warehouse units in the "Under 21 days" bucket (F4.2), cube SleighInventory;</li>
/// <li>LateSalesOrders: number of late sales orders at the reference date (F4.3), cube SleighSalesOrders;</li>
/// <li>HumidityAlertsOpen: open humidity alerts of the warehouse (F3), cube HumidityAlerts.</li></ul>
/// The definitions use the configured warehouse and expiry window: the installer registers them again on every run.
Class CrunchCo.Dashboard.SCOKpis
{

Parameter NAMES = "NearExpiryStock,LateSalesOrders,HumidityAlertsOpen";

/// Create or update every definition. Idempotent.
ClassMethod Register() As %Status
{
	set sc = $$$OK
	try {
		set warehouse = ##class(CrunchCo.Config).Warehouse()
		set names = $listfromstring(..#NAMES, ","), ptr = 0
		while $listnext(names, ptr, name) {
			set body = $classmethod($classname(), name, warehouse)
			if $isobject(##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(name)) {
				set result = ##class(SC.Core.API.KPI.KpiApiImpl).UpdateKpiDefinition(name, body)
			} else {
				set result = ##class(SC.Core.API.KPI.KpiApiImpl).CreateKpiDefinition(body)
			}
			if '$isobject(##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(name)) {
				$$$ThrowStatus($$$ERROR($$$GeneralError, "SCO_KPI_NOT_REGISTERED: SCO did not store "_name_": "_$select($isobject($get(result)): result.%ToJSON(), 1: $get(result))))
			}
		}
	} catch ex {
		set sc = ex.AsStatus()
	}
	quit sc
}

ClassMethod NearExpiryStock(warehouse As %String) As %DynamicObject
{
	set inWarehouse = "[Location].[H1].[Location].&["_warehouse_"]"
	set soon = $list(##class(CrunchCo.Dashboard.Inventory).BucketNames(), 2)
	quit {
		"name": "NearExpiryStock",
		"label": "Near-expiry stock",
		"description": ("Share of the warehouse units that expire within "_##class(CrunchCo.Config).Get("ExpiryWindowDays")_" days of the reference date (too soon to ship)"),
		"type": "DeepSee",
		"baseObject": "ProductInventory",
		"status": "Active",
		"issueKpi": false,
		"deepseeKpiSpec": {
			"namespace": ($namespace),
			"cube": "SleighInventory",
			"kpiMeasure": "Quantity",
			"valueType": "percentage",
			"kpiConditions": [ ("[ExpiryBucket].[H1].[Bucket].&["_soon_"]"), (inWarehouse) ],
			"baseConditions": [ (inWarehouse) ],
			"kpiDimensions": [ {"name": "product", "label": "Product", "cubeDimension": "[Product].[H1].[Product]"} ]
		}
	}
}

ClassMethod LateSalesOrders(warehouse As %String) As %DynamicObject
{
	quit {
		"name": "LateSalesOrders",
		"label": "Late sales orders",
		"description": "Sales orders not shipped complete by the committed ship day, at the reference date",
		"type": "DeepSee",
		"baseObject": "SalesOrder",
		"status": "Active",
		"issueKpi": false,
		"deepseeKpiSpec": {
			"namespace": ($namespace),
			"cube": "SleighSalesOrders",
			"kpiMeasure": "%COUNT",
			"valueType": "raw",
			"kpiConditions": [ "[Timeliness].[H1].[Timeliness].&[Late]" ],
			"baseConditions": [ "[Timeliness].[H1].[Timeliness].&[Late]" ],
			"kpiDimensions": [ {"name": "status", "label": "Order status", "cubeDimension": "[OrderStatus].[H1].[OrderStatus]"} ]
		}
	}
}

ClassMethod HumidityAlertsOpen(warehouse As %String) As %DynamicObject
{
	set inWarehouse = "[Location].[H1].[Location].&["_warehouse_"]"
	quit {
		"name": "HumidityAlertsOpen",
		"label": "Open humidity alerts",
		"description": "Humidity alerts open for the warehouse (current or 48-hour forecast humidity at or above the threshold)",
		"type": "DeepSee",
		"baseObject": "Location",
		"status": "Active",
		"issueKpi": false,
		"deepseeKpiSpec": {
			"namespace": ($namespace),
			"cube": "HumidityAlerts",
			"kpiMeasure": "%COUNT",
			"valueType": "raw",
			"kpiConditions": [ "[AlertState].[H1].[State].&[Open]", (inWarehouse) ],
			"baseConditions": [ (inWarehouse) ],
			"kpiDimensions": [ {"name": "location", "label": "Location", "cubeDimension": "[Location].[H1].[Location]"} ]
		}
	}
}

}
