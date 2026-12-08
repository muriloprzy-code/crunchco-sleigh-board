/// The Swagger UI files (swagger-ui-dist, Apache License 2.0, see THIRD_PARTY_LICENSES.md), kept in the
/// database so /docs works offline and does not depend on the module folder after installation.
/// The installer loads them from web/swagger-ui/ in the module; DocsBase serves them.
Class CrunchCo.REST.SwaggerUI
{

/// Pinned swagger-ui-dist release the files in web/swagger-ui/ come from.
Parameter VERSION = "5.36.0";

/// The only files served (anything else under /docs/ is a 404).
Parameter FILES = "swagger-ui.css,swagger-ui-bundle.js,favicon-32x32.png";

Parameter CHUNK = 32000;

ClassMethod IsLoaded() As %Boolean
{
	quit $get(^CrunchCo.SwaggerUI) = ..#VERSION
}

/// Load the files from a folder (normally <module>/web/swagger-ui/). Replaces what is stored.
ClassMethod Load(dir As %String) As %Status
{
	set dir = ##class(%File).NormalizeDirectory(dir)
	set files = $listfromstring(..#FILES, ",")
	set ptr = 0, sc = $$$OK
	while $listnext(files, ptr, name) {
		quit:'##class(%File).Exists(dir_name)
	}
	quit:'##class(%File).Exists(dir_name) $$$ERROR($$$GeneralError, "INSTALL_SWAGGER_UI_MISSING: '"_dir_name_"' not found")
	kill ^CrunchCo.SwaggerUI
	set ptr = 0
	while $listnext(files, ptr, name) {
		set file = ##class(%Stream.FileBinary).%New()
		set sc = file.LinkToFile(dir_name)
		quit:$$$ISERR(sc)
		set n = 0
		while 'file.AtEnd {
			set n = n + 1
			set ^CrunchCo.SwaggerUI(name, n) = file.Read(..#CHUNK)
		}
		set ^CrunchCo.SwaggerUI(name) = file.Size
	}
	quit:$$$ISERR(sc) sc
	set ^CrunchCo.SwaggerUI = ..#VERSION
	quit $$$OK
}

ClassMethod Exists(name As %String) As %Boolean
{
	quit:name="" 0
	quit $listfind($listfromstring(..#FILES, ","), name) && $data(^CrunchCo.SwaggerUI(name))
}

ClassMethod ContentType(name As %String) As %String
{
	set ext = $zconvert($piece(name, ".", *), "L")
	quit $case(ext, "css": "text/css", "js": "application/javascript", "png": "image/png", : "application/octet-stream")
}

/// Write a stored file to the current device.
ClassMethod Write(name As %String)
{
	set n = ""
	for {
		set n = $order(^CrunchCo.SwaggerUI(name, n), 1, chunk)
		quit:n=""
		write chunk
	}
}

}
