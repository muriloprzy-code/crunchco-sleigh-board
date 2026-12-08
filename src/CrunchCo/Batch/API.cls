/// Sleigh Board REST API (web application /crunchco/api/v1). F2: which lot of an item to pack next,
/// by the FEFO rule (first expired, first out), skipping expired lots and lots too close to expiry
/// to reach a store. Interactive documentation at /crunchco/api/v1/docs.
Class CrunchCo.Batch.API Extends CrunchCo.REST.DocsBase
{

Parameter DOCSTITLE = "Sleigh Board API";

Parameter DOCSVERSION = "1.0.0";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
<Route Url="/items/:itemId/next-batch" Method="GET" Call="NextBatch"/>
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
