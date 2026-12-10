/// JSON for the Sleigh Board web page, in the same web application as the page (/csp/sleighboard), so the page
/// and its data share the login. view=board (default): the whole page (CrunchCo.Board.Service). view=next&item=
/// PART003: the next lot to pack (F2, the same answer as GET /crunchco/api/v1/items/PART003/next-batch).
Class CrunchCo.Board.Data Extends %CSP.Page
{

Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "UTF-8";

ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	do %response.SetHeader("Cache-Control", "no-store")
	quit 1
}

ClassMethod OnPage() As %Status [ ServerOnly = 1 ]
{
	try {
		set view = $get(%request.Data("view", 1), "board")
		if view = "board" {
			set result = ##class(CrunchCo.Board.Service).Board()
		} elseif view = "next" {
			set result = ##class(CrunchCo.Batch.Service).NextBatch($get(%request.Data("item", 1)))
		} else {
			set result = {"error": {"code": "UNKNOWN_VIEW", "message": "view must be board or next"}}
		}
	} catch ex {
		set result = {"error": {"code": "INTERNAL_ERROR", "message": (ex.DisplayString())}}
	}
	write result.%ToJSON()
	quit $$$OK
}

}
