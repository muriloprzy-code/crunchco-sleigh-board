/// Minimal example (web application /crunchco/api/example): any %CSP.REST dispatch class gets
/// /openapi.json and /docs just by extending CrunchCo.REST.DocsBase. No documentation code below.
Class CrunchCo.REST.Example Extends CrunchCo.REST.DocsBase
{

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
<Route Url="/hello/:name" Method="GET" Call="Hello"/>
</Routes>
}

/// Say hello
ClassMethod Hello(name As %String) As %Status
{
	write {"message": ("Hello, "_name_"!")}.%ToJSON()
	quit $$$OK
}

}
