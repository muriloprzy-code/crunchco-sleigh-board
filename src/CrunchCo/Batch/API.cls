/// Sleigh Board REST API (web application /crunchco/api/v1). F2: which lot of an item to pack next,
/// by the FEFO rule (first expired, first out), skipping expired lots and lots too close to expiry
/// to reach a store. F5: Sam's Monday to-do and the reasons behind it. Interactive documentation at
/// /crunchco/api/v1/docs.
Class CrunchCo.Batch.API Extends CrunchCo.REST.DocsBase
{

Parameter DOCSTITLE = "Sleigh Board API";

Parameter DOCSVERSION = "1.1.0";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
<Route Url="/items/:itemId/next-batch" Method="GET" Call="NextBatch"/>
<Route Url="/monday" Method="GET" Call="Monday"/>
</Routes>
}

/// Get the next lot to pack for an item (FEFO)
/// Returns the in-stock lot of the item in the configured warehouse that expires first, among the lots
/// that are not expired and have at least ExpiryWindowDays (default 21) days left on the reference date.
/// Ties on expiration day go to the smaller quantity, then to the lowest lot id. Dates are compared by day.
/// @tag Batches
/// @param itemId Product id in SCO, for example PART003
/// @query asOf date Reference date (YYYY-MM-DD). Defaults to the configured reference date (2026-12-11).
/// @response 200 {NextBatch} The next lot to pack
/// @response 400 {Error} INVALID_AS_OF: asOf is not a valid YYYY-MM-DD date
/// @response 404 {Error} ITEM_NOT_FOUND: no such item; NO_ELIGIBLE_BATCH: the item exists but no lot qualifies (details count the lots left out)
ClassMethod NextBatch(itemId As %String) As %Status
{
	set result = ##class(CrunchCo.Batch.Service).NextBatch(itemId, $get(%request.Data("asOf", 1)))
	if result.%IsDefined("error") {
		set %response.Status = $case(result.error.code, "INVALID_AS_OF": ..#HTTP400BADREQUEST, "INTERNAL_ERROR": ..#HTTP500INTERNALSERVERERROR, : ..#HTTP404NOTFOUND)
	}
	write result.%ToJSON()
	quit $$$OK
}

/// Get Sam's Monday to-do
/// The actions for the day (humidity, parts that block baskets, suppliers to call, lots to use before they are
/// lost, parts to reorder), each with the numbers behind it, plus the detail: will the baskets due in the next
/// ShortageHorizonDays (default 7) ship, the call list, use it or lose it and reorder. Read only.
/// @tag Monday
/// @query asOf date Reference date (YYYY-MM-DD). Defaults to the configured reference date (2026-12-11).
/// @response 200 {Monday} The Monday view
/// @response 400 {Error} INVALID_AS_OF: asOf is not a valid YYYY-MM-DD date
ClassMethod Monday() As %Status
{
	set result = ##class(CrunchCo.Monday.Service).Monday($get(%request.Data("asOf", 1)))
	if result.%IsDefined("error") {
		set %response.Status = $case(result.error.code, "INVALID_AS_OF": ..#HTTP400BADREQUEST, : ..#HTTP500INTERNALSERVERERROR)
	}
	write result.%ToJSON()
	quit $$$OK
}

/// Errors raised by %CSP.REST itself (unknown route, wrong verb, unexpected failure) use the same
/// { "error": { "code", "message" } } format as the API.
ClassMethod ReportHttpStatusCode(pHttpStatus, pSC As %Status = {$$$OK}) As %Status
{
	set %response.Status = pHttpStatus
	set %response.ContentType = "application/json"
	set code = +pHttpStatus
	set error = $case(code,
		401: $lb("UNAUTHORIZED", "Log in with an IRIS user name and password (HTTP Basic)"),
		404: $lb("ROUTE_NOT_FOUND", "No such route: "_%request.Method_" "_$get(%request.CgiEnvs("REQUEST_URI"))),
		405: $lb("METHOD_NOT_ALLOWED", "Method "_%request.Method_" is not allowed on this route"),
		: $lb($select(code >= 500: "INTERNAL_ERROR", 1: "HTTP_"_code), $select($$$ISERR(pSC): $system.Status.GetErrorText(pSC), 1: pHttpStatus)))
	write {"error": {"code": ($list(error, 1)), "message": ($list(error, 2))}}.%ToJSON()
	quit $$$OK
}

XData OpenAPIComponents [ MimeType = application/json ]
{
{
  "schemas": {
    "NextBatch": {
      "type": "object",
      "properties": {
        "itemId": { "type": "string", "example": "PART003" },
        "batchId": { "type": "string", "description": "Lot id: the SCO ProductInventory uid", "example": "TEST-LOT-003-D" },
        "lotNumber": { "type": "string", "nullable": true, "description": "SCO lotNumber, when SCO has one" },
        "expirationDate": { "type": "string", "format": "date", "example": "2027-01-01" },
        "daysToExpire": { "type": "integer", "example": 21 },
        "quantityOnHand": { "type": "number", "example": 60 },
        "quantityUom": { "type": "string", "example": "Each" },
        "location": { "type": "string", "description": "Warehouse location id", "example": "LOC-TEST-001" },
        "asOf": { "type": "string", "format": "date", "example": "2026-12-11" }
      }
    },
    "Monday": {
      "type": "object",
      "properties": {
        "asOf": { "type": "string", "format": "date", "example": "2026-12-11" },
        "horizonEnd": { "type": "string", "format": "date", "description": "Last committed ship day counted", "example": "2026-12-18" },
        "horizonDays": { "type": "integer", "example": 7 },
        "warehouse": { "type": "string", "example": "LOC-WARE-001" },
        "actions": { "type": "array", "description": "Sam's Monday to-do, most urgent first", "items": { "$ref": "#/components/schemas/Action" } },
        "baskets": { "$ref": "#/components/schemas/Baskets" },
        "parts": { "type": "array", "items": { "$ref": "#/components/schemas/PartNeed" } },
        "calls": { "type": "array", "items": { "$ref": "#/components/schemas/Call" } },
        "useOrLose": { "type": "array", "items": { "$ref": "#/components/schemas/UseOrLose" } },
        "reorder": { "type": "array", "items": { "$ref": "#/components/schemas/Reorder" } }
      }
    },
    "Action": {
      "type": "object",
      "properties": {
        "rank": { "type": "integer", "example": 1 },
        "type": { "type": "string", "enum": ["HUMIDITY", "SHORTAGE", "CALL", "USE_OR_LOSE", "REORDER", "ALL_CLEAR"] },
        "title": { "type": "string", "example": "Call Golden Oven Bakery" },
        "detail": { "type": "string", "description": "Why, with the numbers", "example": "9 shipments past ETA (2210 units), up to 7 days late; 12 baskets wait on it" },
        "itemId": { "type": "string" },
        "supplierId": { "type": "string" },
        "lotId": { "type": "string" },
        "issueId": { "type": "string" }
      }
    },
    "Baskets": {
      "type": "object",
      "description": "Open sales orders committed up to horizonEnd (overdue ones included) and their baskets",
      "properties": {
        "status": { "type": "string", "enum": ["OK", "WARNING", "CRITICAL"] },
        "health": { "type": "number" },
        "orders": { "type": "integer" },
        "ordersReady": { "type": "integer", "description": "Every basket built from stock on hand" },
        "ordersWaiting": { "type": "integer", "description": "Needs stock in transit that arrives in time" },
        "ordersAtRisk": { "type": "integer", "description": "Some basket cannot be built in time" },
        "baskets": { "type": "integer" },
        "basketsReady": { "type": "integer" },
        "basketsWaiting": { "type": "integer" },
        "basketsAtRisk": { "type": "integer" }
      }
    },
    "PartNeed": {
      "type": "object",
      "properties": {
        "itemId": { "type": "string", "example": "PART001" },
        "name": { "type": "string" },
        "need": { "type": "number", "description": "Units the baskets in the horizon need (BOM)" },
        "onHand": { "type": "number", "description": "Eligible stock on hand (F2 rule)" },
        "incoming": { "type": "number", "description": "Units in transit with ETA up to horizonEnd" },
        "shortage": { "type": "number", "description": "max(0, need - onHand - incoming)" },
        "basketsBlocked": { "type": "integer" },
        "ordersBlocked": { "type": "integer" },
        "unitsShort": { "type": "number", "description": "Extra units needed to build the blocked baskets" }
      }
    },
    "Call": {
      "type": "object",
      "properties": {
        "supplierId": { "type": "string" },
        "name": { "type": "string" },
        "parts": { "type": "string", "description": "Comma-separated item ids" },
        "lateShipments": { "type": "integer", "description": "Shipments still on the road after their ETA" },
        "lateShipmentUnits": { "type": "number" },
        "overdueLines": { "type": "integer", "description": "Open purchase order lines past the requested delivery date" },
        "overdueLineUnits": { "type": "number" },
        "daysLate": { "type": "integer" },
        "basketsWaiting": { "type": "integer", "description": "Baskets that need these late shipments" },
        "ordersWaiting": { "type": "integer" },
        "waitingFor": { "type": "string", "description": "Names of the late parts those baskets need" }
      }
    },
    "UseOrLose": {
      "type": "object",
      "properties": {
        "itemId": { "type": "string" },
        "name": { "type": "string" },
        "lotId": { "type": "string" },
        "units": { "type": "number", "description": "Units the demand plan will not use in time" },
        "useBy": { "type": "string", "format": "date", "description": "Last shipping day of the lot (expiry - ExpiryWindowDays)" }
      }
    },
    "Reorder": {
      "type": "object",
      "properties": {
        "itemId": { "type": "string" },
        "name": { "type": "string" },
        "status": { "type": "string", "enum": ["REORDER", "COVERED"] },
        "onHand": { "type": "number" },
        "inTransit": { "type": "number" },
        "onOrder": { "type": "number", "description": "Open purchase order units not shipped yet" },
        "position": { "type": "number" },
        "min": { "type": "number" },
        "max": { "type": "number" },
        "suggested": { "type": "number", "description": "max - position when REORDER" }
      }
    },
    "Error": {
      "type": "object",
      "properties": {
        "error": {
          "type": "object",
          "properties": {
            "code": { "type": "string", "enum": ["UNAUTHORIZED", "ITEM_NOT_FOUND", "NO_ELIGIBLE_BATCH", "INVALID_AS_OF", "ROUTE_NOT_FOUND", "METHOD_NOT_ALLOWED", "INTERNAL_ERROR"] },
            "message": { "type": "string" },
            "details": {
              "type": "object",
              "description": "NO_ELIGIBLE_BATCH only: how many lots were checked and why each was left out",
              "properties": {
                "itemId": { "type": "string" },
                "location": { "type": "string" },
                "asOf": { "type": "string", "format": "date" },
                "windowDays": { "type": "integer" },
                "lotsChecked": { "type": "integer" },
                "expired": { "type": "integer" },
                "expiringSoon": { "type": "integer" },
                "outOfStock": { "type": "integer" }
              }
            }
          }
        }
      }
    }
  }
}
}

}
