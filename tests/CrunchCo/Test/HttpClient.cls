/// Test helper (not a test case): calls the app's web applications over HTTP inside the container.
/// A throwaway user with a random password is created for the run and deleted afterwards, so no
/// credential is ever stored in the repository. The user has no roles of its own: the web
/// applications grant what the API needs.
Class CrunchCo.Test.HttpClient Extends %RegisteredObject
{

Property Username As %String;

Property Password As %String;

Property Port As %Integer [ InitialExpression = 52773 ];

/// Create the throwaway user. Call Close() when done.
ClassMethod Open(Output client As CrunchCo.Test.HttpClient) As %Status
{
	set client = ..%New()
	set client.Username = "crunchco_test_"_$job
	set client.Password = "T1"_$translate($system.Encryption.Base64Encode($system.Encryption.GenCryptRand(18)), "+/=", "xyz")
	new $namespace
	set $namespace = "%SYS"
	if ##class(Security.Users).Exists(client.Username) { do ##class(Security.Users).Delete(client.Username) }
	quit ##class(Security.Users).Create(client.Username, "", client.Password, "Sleigh Board test user", "SC", , , 0, 1, "Temporary user for CrunchCo tests")
}

Method Close() As %Status
{
	new $namespace
	set $namespace = "%SYS"
	quit:'##class(Security.Users).Exists(..Username) $$$OK
	quit ##class(Security.Users).Delete(..Username)
}

/// GET a path; returns the %Net.HttpResponse (or "" on a transport error, with sc set).
/// raw = 1 keeps the body as bytes (no charset translation).
Method Get(path As %String, authenticate As %Boolean = 1, Output sc As %Status, raw As %Boolean = 0) As %Net.HttpResponse
{
	set request = ##class(%Net.HttpRequest).%New()
	set request.Server = "localhost"
	set request.Port = ..Port
	set request.Timeout = 30
	set request.ReadRawMode = raw
	if authenticate {
		set request.Username = ..Username
		set request.Password = ..Password
	}
	set sc = request.Get(path)
	quit:$$$ISERR(sc) ""
	set response = request.HttpResponse
	// A logged-in CSP page request opens a session that holds one of the Community Edition's 8 connections for
	// 15 minutes. A second request with the same session cookie and IRISLogout=end closes it, so repeated test
	// runs do not use up the connections.
	if authenticate && ($extract(path, 1, 5) = "/csp/") {
		do request.Get($piece(path, "?")_"?IRISLogout=end")
	}
	quit response
}

/// GET a path and parse the body as JSON. Returns "" if the body is not JSON.
Method GetJSON(path As %String, Output status As %Integer, Output sc As %Status) As %DynamicAbstractObject
{
	set status = ""
	set response = ..Get(path, 1, .sc)
	quit:'$isobject(response) ""
	set status = response.StatusCode
	try {
		set json = ##class(%DynamicAbstractObject).%FromJSON(response.Data)
	} catch ex {
		set json = "", sc = ex.AsStatus()
	}
	quit json
}

}
