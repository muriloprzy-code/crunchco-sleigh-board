/// Interactive API documentation, the Community Idea DPI-I-767 (SDD section 13, I1 to I5).
Class CrunchCo.Test.Docs Extends %UnitTest.TestCase
{

Parameter API = "/crunchco/api/v1";

Parameter EXAMPLE = "/crunchco/api/example";

Property Http As CrunchCo.Test.HttpClient;

Method OnBeforeAllTests() As %Status
{
	set sc = ##class(CrunchCo.Test.HttpClient).Open(.client)
	set ..Http = client
	quit sc
}

Method OnAfterAllTests() As %Status
{
	quit:'$isobject(..Http) $$$OK
	quit ..Http.Close()
}

// ---------- I1 OpenAPI from the UrlMap ----------

Method TestOpenAPIServedAndValid()
{
	set spec = ..Http.GetJSON(..#API_"/openapi.json", .status, .sc)
	do $$$AssertStatusOK(sc, "openapi.json is JSON")
	do $$$AssertEquals(status, 200)
	quit:'$isobject(spec)
	do $$$AssertEquals(spec.openapi, "3.0.3")
	do $$$AssertEquals(spec.info.title, "Sleigh Board API")
	do $$$AssertTrue(spec.info.version '= "", "Has a version")
	do $$$AssertEquals(spec.servers.%Get(0).url, ..#API, "Server URL is the web application path")
	do ..CheckSpecShape(spec)
}

Method TestSpecListsEveryF2Route()
{
	set spec = ##class(CrunchCo.REST.OpenAPI).Build("CrunchCo.Batch.API", ..#API)
	// Every Route in the UrlMap is a path + verb in the spec, and nothing else.
	set routes = ..Routes("CrunchCo.Batch.API")
	do $$$AssertEquals($listlength(routes), 2, "The API has two routes: F2 next-batch and F5 monday")
	set count = 0, iter = spec.paths.%GetIterator()
	while iter.%GetNext(.path, .item) {
		set verbs = item.%GetIterator()
		while verbs.%GetNext(.verb) { set count = count + 1 }
	}
	do $$$AssertEquals(count, $listlength(routes), "Spec has exactly the UrlMap operations")
	set op = spec.paths.%Get("/items/{itemId}/next-batch").get
	do $$$AssertTrue($isobject(op), "GET /items/{itemId}/next-batch is documented")
	quit:'$isobject(op)
	do $$$AssertEquals(op.operationId, "NextBatch")
	do $$$AssertTrue(op.summary [ "next lot", "Summary from the method's description")
	do ..ParamsByName(op, .params)
	do $$$AssertEquals($listget($get(params("itemId"))), "path", "itemId is a path parameter")
	do $$$AssertEquals($listget($get(params("itemId")), 2), 1, "Path parameters are required")
	do $$$AssertEquals($listget($get(params("asOf"))), "query", "asOf is a query parameter")
	do $$$AssertEquals($listget($get(params("asOf")), 3), "date", "asOf has format date")
	for code = "200", "400", "404" {
		do $$$AssertTrue($isobject(op.responses.%Get(code)), "Response "_code_" documented")
	}
	do $$$AssertEquals(op.responses.%Get("200").content.%Get("application/json").schema.%Get("$ref"), "#/components/schemas/NextBatch")
	do $$$AssertTrue($isobject(spec.components.schemas.NextBatch), "NextBatch schema present")
	do $$$AssertTrue($isobject(spec.components.schemas.Error), "Error schema present")
}

Method TestSpecFollowsRecompile()
{
	set first = ##class(CrunchCo.REST.OpenAPI).Spec("CrunchCo.Batch.API", ..#API).%ToJSON()
	set key = ##class(CrunchCo.REST.OpenAPI).CacheKey("CrunchCo.Batch.API")
	do $$$AssertTrue(key '= "", "Cache key is the class compile time")
	do $$$AssertStatusOK($system.OBJ.Compile("CrunchCo.Batch.API", "-d"), "Recompile")
	do $$$AssertNotEquals(##class(CrunchCo.REST.OpenAPI).CacheKey("CrunchCo.Batch.API"), key, "Recompiling changes the cache key")
	do $$$AssertEquals(##class(CrunchCo.REST.OpenAPI).Spec("CrunchCo.Batch.API", ..#API).%ToJSON(), first, "Same source, same spec")
}

// ---------- I2 Swagger UI with local files ----------

Method TestDocsPageIsLocal()
{
	set response = ..Http.Get(..#API_"/docs")
	do $$$AssertEquals($select($isobject(response):response.StatusCode, 1:""), 200, "/docs opens")
	quit:'$isobject(response)
	do $$$AssertTrue(response.ContentType [ "text/html", "/docs is HTML")
	set html = response.Data.Read(100000)
	do $$$AssertTrue(html [ "swagger-ui-bundle.js", "Loads the Swagger UI bundle")
	do $$$AssertTrue(html [ (..#API_"/openapi.json"), "Points Swagger UI at this API's spec")
	do $$$AssertNotTrue((html [ "http://") || (html [ "https://"), "No external (CDN) URL in the page")
	for asset = "swagger-ui-bundle.js", "swagger-ui.css", "favicon-32x32.png" {
		set file = ..Http.Get(..#API_"/docs/"_asset, 1, , 1)
		do $$$AssertEquals($select($isobject(file):file.StatusCode, 1:""), 200, asset_" is served by IRIS")
		continue:'$isobject(file)
		do $$$AssertEquals(file.Data.Size, ##class(%File).GetFileSize(..SwaggerDir()_asset), asset_" is served whole")
	}
	set file = ..Http.Get(..#API_"/docs/../../../etc/passwd")
	do $$$AssertNotEquals($select($isobject(file):file.StatusCode, 1:""), 200, "Only the bundled files are served")
}

Method TestDocsOpenWithoutLogin()
{
	// The docs hold no data, so a browser opens them without a login; Try it out then asks for one.
	for path = "/docs", "/openapi.json", "/docs/swagger-ui.css" {
		set response = ..Http.Get(..#API_path, 0)
		do $$$AssertEquals($select($isobject(response):response.StatusCode, 1:""), 200, path_" opens without a login")
	}
	set spec = ##class(CrunchCo.REST.OpenAPI).Build("CrunchCo.Batch.API", ..#API)
	do $$$AssertEquals(spec.components.securitySchemes.basicAuth.scheme, "basic", "Spec declares HTTP Basic auth")
	do $$$AssertEquals(spec.security.%Get(0).%IsDefined("basicAuth"), 1, "Operations require it")
}

// ---------- I3 F2 inherits the docs ----------

Method TestF2InheritsDocs()
{
	do $$$AssertTrue($classmethod("CrunchCo.Batch.API", "%Extends", "CrunchCo.REST.DocsBase"), "F2 dispatch class extends DocsBase")
	// No documentation routes in the F2 UrlMap: they come from the base class.
	set routes = ..Routes("CrunchCo.Batch.API")
	do $$$AssertNotTrue($listfind(routes, "/docs") || $listfind(routes, "/openapi.json"), "F2 UrlMap has no doc routes")
}

// ---------- I4 any dispatch class gets /docs by inheritance ----------

Method TestExampleGetsDocsByInheritanceOnly()
{
	set spec = ..Http.GetJSON(..#EXAMPLE_"/openapi.json", .status, .sc)
	do $$$AssertEquals(status, 200, "Example openapi.json served")
	quit:'$isobject(spec)
	do $$$AssertTrue($isobject(spec.paths.%Get("/hello/{name}")), "Example route documented")
	do ..CheckSpecShape(spec)
	set response = ..Http.Get(..#EXAMPLE_"/docs")
	do $$$AssertEquals($select($isobject(response):response.StatusCode, 1:""), 200, "Example /docs opens")
	set json = ..Http.GetJSON(..#EXAMPLE_"/hello/Sam", .status)
	do $$$AssertEquals($select($isobject(json):json.message, 1:""), "Hello, Sam!", "Example route still works")
	// The example class has no code about documentation: only the UrlMap and its handler.
	set cls = ##class(%Dictionary.ClassDefinition).%OpenId("CrunchCo.REST.Example")
	do $$$AssertEquals(cls.Methods.Count(), 1, "Example defines one method (its handler)")
}

// ---------- I5 license ----------

Method TestThirdPartyLicensesShipped()
{
	set root = ##class(%File).NormalizeDirectory($get(^CrunchCo.Install("root"), "/home/irisowner/app/"))
	do $$$AssertTrue(##class(%File).Exists(root_"THIRD_PARTY_LICENSES.md"), "THIRD_PARTY_LICENSES.md present")
	for file = "LICENSE", "NOTICE" {
		do $$$AssertTrue(##class(%File).Exists(..SwaggerDir()_file), "Swagger UI "_file_" shipped with the files")
	}
	set stream = ##class(%Stream.FileCharacter).%New()
	do stream.LinkToFile(root_"THIRD_PARTY_LICENSES.md")
	set text = stream.Read(100000)
	do $$$AssertTrue(text [ "swagger-ui-dist", "Names the package")
	do $$$AssertTrue(text [ ##class(CrunchCo.REST.SwaggerUI).#VERSION, "Names the pinned version")
	do $$$AssertTrue(text [ "Apache License 2.0", "Names the license")
}

// ---------- docs/openapi.yaml ----------

Method TestOpenAPIYamlIsCurrent()
{
	set root = ##class(%File).NormalizeDirectory($get(^CrunchCo.Install("source"), "/home/irisowner/app/"))
	// A repository check: an IPM package carries no docs/ folder, so there is nothing to compare
	if '##class(%File).Exists(root_"docs/openapi.yaml") {
		do $$$LogMessage("Skipped: no docs/openapi.yaml in "_root_" (installed from a package, not a repository)")
		quit
	}
	set stream = ##class(%Stream.FileCharacter).%New()
	set stream.TranslateTable = "UTF8"
	do stream.LinkToFile(root_"docs/openapi.yaml")
	set onDisk = stream.Read(1000000)
	set generated = ##class(CrunchCo.REST.OpenAPI).ToYAML(##class(CrunchCo.REST.OpenAPI).Build("CrunchCo.Batch.API", ..#API))
	do $$$AssertEquals(onDisk, generated, "docs/openapi.yaml matches the spec the base class generates (regenerate with scripts/export-openapi.sh)")
}

// ---------- helpers ----------

/// Structural checks of an OpenAPI 3 document: every operation has responses, every {param} in a path
/// is declared as a required path parameter.
Method CheckSpecShape(spec As %DynamicObject)
{
	do $$$AssertTrue($isobject(spec.paths) && $isobject(spec.info), "Has info and paths")
	quit:'$isobject(spec.paths)
	set iter = spec.paths.%GetIterator()
	while iter.%GetNext(.path, .item) {
		set verbs = item.%GetIterator()
		while verbs.%GetNext(.verb, .op) {
			do $$$AssertTrue($isobject(op.responses) && (op.responses.%Size() > 0), verb_" "_path_" has responses")
			kill params
			do ..ParamsByName(op, .params)
			set rest = path
			while rest [ "{" {
				set name = $piece($piece(rest, "{", 2), "}")
				set rest = $piece(rest, "}", 2, *)
				do $$$AssertEquals($listget($get(params(name))), "path", verb_" "_path_" declares path parameter "_name)
			}
		}
	}
}

/// params(name) = $lb(in, required, format)
ClassMethod ParamsByName(op As %DynamicObject, Output params) As %String
{
	kill params
	quit:'$isobject(op.parameters) ""
	set iter = op.parameters.%GetIterator()
	while iter.%GetNext(, .p) {
		set params(p.name) = $lb(p.in, +p.required, $select($isobject(p.schema):p.schema.format, 1:""))
	}
	quit ""
}

/// Url attributes of the Route elements of a class's UrlMap.
ClassMethod Routes(class As %String) As %List
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId(class_"||UrlMap")
	quit:'$isobject(xdata) ""
	set text = xdata.Data.Read(1000000), routes = ""
	for i = 2:1:$length(text, "<Route ") {
		set routes = routes_$lb($piece($piece($piece(text, "<Route ", i), "Url=""", 2), """"))
	}
	quit routes
}

ClassMethod SwaggerDir() As %String
{
	set root = ##class(%File).NormalizeDirectory($get(^CrunchCo.Install("root"), "/home/irisowner/app/"))
	quit root_"web/swagger-ui/"
}

}
