/// Base class for %CSP.REST dispatch classes that adds interactive API documentation by inheritance only
/// (Community Idea DPI-I-767, "Automatically Expose Interactive API Documentation"):
///   GET <app>/openapi.json  OpenAPI 3.0 document generated from the UrlMap and the handler methods
///                           (see CrunchCo.REST.OpenAPI); regenerated when the class is recompiled
///   GET <app>/docs          Swagger UI, served from the database: no CDN, works offline
/// Usage: extend this class instead of %CSP.REST and keep your UrlMap as it is. Optional: parameters
/// DOCSTITLE and DOCSVERSION, /// comments with @query / @response tags on handlers, and an
/// XData OpenAPIComponents block with JSON schemas.
/// Web application: allow both "Unauthenticated" and "Password" so the docs open in a browser; with
/// DOCSREQUIRELOGIN = 1 (default) the API routes still demand an IRIS login (401 + Basic challenge).
/// A subclass that overrides OnPreDispatch must call ##super() to keep the documentation routes.
Class CrunchCo.REST.DocsBase Extends %CSP.REST
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "application/json";

/// Title shown in the documentation (defaults to the class name).
Parameter DOCSTITLE;

/// API version shown in the documentation.
Parameter DOCSVERSION = "1.0.0";

/// 1 = the API routes need an IRIS login even when the web application allows unauthenticated access
/// (which only the documentation routes then use). Also declares HTTP Basic auth in the OpenAPI document.
Parameter DOCSREQUIRELOGIN As BOOLEAN = 1;

/// Serve /openapi.json, /docs and /docs/<file> before the normal UrlMap dispatch.
ClassMethod OnPreDispatch(pUrl As %String, pMethod As %String, ByRef pContinue As %Boolean) As %Status
{
	quit:pMethod'="GET" $$$OK
	if pUrl = "/openapi.json" {
		set pContinue = 0
		quit ..ServeOpenAPI()
	}
	if (pUrl = "/docs") || (pUrl = "/docs/") {
		set pContinue = 0
		quit ..ServeDocsPage()
	}
	if $extract(pUrl, 1, 6) = "/docs/" {
		set pContinue = 0
		quit ..ServeDocsFile($extract(pUrl, 7, *))
	}
	quit ..RequireLogin(.pContinue)
}

/// When the web application also allows unauthenticated access (so the docs open in a browser), every
/// other route still needs an IRIS login: answer 401 with a Basic challenge, which makes the browser (and
/// Swagger UI's Try it out) ask for credentials.
ClassMethod RequireLogin(ByRef pContinue As %Boolean) As %Status
{
	quit:'..#DOCSREQUIRELOGIN $$$OK
	quit:$username'="UnknownUser" $$$OK
	set pContinue = 0
	do %response.SetHeader("WWW-Authenticate", "Basic realm=""IRIS""")
	quit ..ReportHttpStatusCode(..#HTTP401UNAUTHORIZED)
}

/// Web application path without the trailing slash, e.g. /crunchco/api/v1.
ClassMethod AppPath() As %String
{
	set app = $select($isobject($get(%request)): %request.Application, 1: "/")
	quit $select($extract(app, *) = "/": $extract(app, 1, *-1), 1: app)
}

ClassMethod ServeOpenAPI() As %Status
{
	set %response.ContentType = "application/json"
	set spec = ##class(CrunchCo.REST.OpenAPI).Spec($classname(), ..AppPath())
	write spec.%ToJSON()
	quit $$$OK
}

ClassMethod ServeDocsPage() As %Status
{
	set %response.ContentType = "text/html"
	set app = ..AppPath()
	set title = $parameter($classname(), "DOCSTITLE")
	set:title="" title = $classname()
	set base = $zconvert(app, "O", "HTML")
	write "<!DOCTYPE html>", !
	write "<html lang=""en""><head><meta charset=""utf-8"">", !
	write "<meta name=""viewport"" content=""width=device-width, initial-scale=1"">", !
	write "<title>", $zconvert(title, "O", "HTML"), " - interactive docs</title>", !
	write "<link rel=""icon"" type=""image/png"" href=""", base, "/docs/favicon-32x32.png"">", !
	write "<link rel=""stylesheet"" href=""", base, "/docs/swagger-ui.css"">", !
	write "</head><body>", !
	write "<div id=""swagger-ui""></div>", !
	write "<script src=""", base, "/docs/swagger-ui-bundle.js""></script>", !
	write "<script>", !
	write "window.ui = SwaggerUIBundle({ url: """, $replace($zconvert(app_"/openapi.json", "O", "JS"), "\/", "/"), """, dom_id: ""#swagger-ui"", deepLinking: true, tryItOutEnabled: true });", !
	write "</script>", !
	write "</body></html>", !
	quit $$$OK
}

ClassMethod ServeDocsFile(name As %String) As %Status
{
	if '##class(CrunchCo.REST.SwaggerUI).Exists(name) {
		quit ..ReportHttpStatusCode(..#HTTP404NOTFOUND)
	}
	set %response.ContentType = ##class(CrunchCo.REST.SwaggerUI).ContentType(name)
	// The stored files are raw bytes (UTF-8 text or PNG): send them as they are.
	set %response.NoCharSetConvert = 1
	set %response.CharSet = $select(%response.ContentType["image": "", 1: "utf-8")
	do %response.SetHeader("Cache-Control", "max-age=86400")
	do ##class(CrunchCo.REST.SwaggerUI).Write(name)
	quit $$$OK
}

}
