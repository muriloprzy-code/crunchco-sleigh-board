/// One-shot, idempotent setup for Sleigh Board in the SC namespace.
/// Called by the IPM module on activation (module.xml) and therefore during the Docker build.
/// Running it again changes nothing: configuration values are kept and each dataset is loaded only once.
Class CrunchCo.Installer
{

/// SCO cubes that are rebuilt after data is loaded.
Parameter SCOCUBES = "SupplyShipmentCube,ProductInventoryCube,SalesOrderCube,SalesOrderLineCube,SalesShipmentCube";

/// Sleigh Board cubes, rebuilt on every run so they follow the current reference date.
Parameter APPCUBES = "SupplierDeliveries,SleighInventory,SleighSalesOrders,HumidityAlerts";

/// Web applications: path, dispatch class, description. Password and unauthenticated access are both
/// enabled so /docs opens in a browser; the API routes still demand an IRIS login (DocsBase.RequireLogin).
/// The application grants the namespace database role, so a user needs no extra roles.
/// An entry without a dispatch class is the application of the Sleigh Board page (F4): password login only, no
/// IRIS BI pages, and it also grants the role DASHBOARDROLE (use of IRIS BI and SELECT on SC_Data, nothing else)
/// so any SC user can open the page.
Parameter WEBAPPS = "/crunchco/api/v1|CrunchCo.Batch.API|Sleigh Board REST API (F2) with interactive docs at /docs,/crunchco/api/example|CrunchCo.REST.Example|Minimal example: /docs by inheriting CrunchCo.REST.DocsBase,/csp/sleighboard||Sleigh Board page (F4): the one screen for Sam";

/// Role created by the installer for the page web application: read only.
Parameter DASHBOARDROLE = "CrunchCo_Dashboard";

/// SCO per-file loaders for the own dataset, in dependency order.
Parameter OWNLOADERS = "LoadLocation,LoadSupplier,LoadProductInventory,LoadPurchaseOrder,LoadPurchaseOrderLine,LoadSupplyShipment,LoadSupplyShipmentLine";

/// Marker row of the own dataset.
Parameter OWNMARKER = "LOC-TEST-001";

/// Install entry point. dataDir is the folder holding the contest CSV files; ownDir the own dataset.
ClassMethod Run(dataDir As %String = {..DefaultDataDir()}, ownDir As %String = {..DefaultOwnDataDir()}) As %Status
{
	set sc = $$$OK
	// IPM activates the module inside a transaction. Inside a transaction a lock release waits for its end, so the
	// cube builds would keep their IRIS BI locks and SCO's own cube synchronization would wait on them for ever
	// (and our next build on SCO's). Commit first, install without a transaction, and give the level back at the end.
	set level = $tlevel
	while $tlevel { tcommit }
	try {
		do ##class(CrunchCo.Config).InitDefaults()
		write !, "[CrunchCo] Configuration ready (reference date ", ##class(CrunchCo.Config).Get("ReferenceDate"), ")"
		set loaded = 0
		if ..IsDatasetLoaded() {
			write !, "[CrunchCo] Contest dataset already loaded, skipping"
		} else {
			$$$ThrowOnError(..LoadDataset(dataDir))
			set loaded = 1
		}
		if ..IsOwnDatasetLoaded() {
			write !, "[CrunchCo] Own dataset already loaded, skipping"
		} else {
			$$$ThrowOnError(..LoadOwnDataset(ownDir))
			set loaded = 1
		}
		$$$ThrowOnError(..EnsureBOM(dataDir))
		if loaded { $$$ThrowOnError(..BuildCubes(..#SCOCUBES)) }
		$$$ThrowOnError(..BuildCubes(..#APPCUBES))
		write !, "[CrunchCo] Excluded deliveries logged: ", ##class(CrunchCo.Supplier.Metrics).LogExclusions()
		$$$ThrowOnError(##class(CrunchCo.Supplier.SCOKpi).Register())
		write !, "[CrunchCo] SCO Business KPI OnTimeDelivery registered"
		$$$ThrowOnError(##class(CrunchCo.Dashboard.SCOKpis).Register())
		write !, "[CrunchCo] SCO Business KPIs ", ##class(CrunchCo.Dashboard.SCOKpis).#NAMES, " registered"
		$$$ThrowOnError(##class(CrunchCo.REST.SwaggerUI).Load(..Root()_"web/swagger-ui/"))
		write !, "[CrunchCo] Swagger UI ", ##class(CrunchCo.REST.SwaggerUI).#VERSION, " stored"
		$$$ThrowOnError(..WebApps())
		$$$ThrowOnError(..RemoveOldDashboards())
		$$$ThrowOnError(##class(CrunchCo.Humidity.Monitor).LoadFixture(..Root()_"data/humidity_fixture.csv"))
		$$$ThrowOnError(##class(CrunchCo.Humidity.Production).Install())
		write !, "[CrunchCo] Humidity hosts added to ", ##class(CrunchCo.Humidity.Production).#PRODUCTION
		if ##class(CrunchCo.Config).Get("HumiditySourceMode") = "offline" {
			// First offline poll right away, so the demo alert is there as soon as the stack is up.
			set state = ##class(CrunchCo.Humidity.Monitor).Poll()
			write !, "[CrunchCo] Humidity ", state.location, ": ", state.current, "% (", state.status, "), poll ", state.lastAction
		}
		set ^CrunchCo.Install("lastRun") = $zdatetime($ztimestamp, 3)
		write !, "[CrunchCo] Installation complete", !
	} catch ex {
		set sc = ex.AsStatus()
		write !, "[CrunchCo] Installation failed: ", $system.Status.GetErrorText(sc), !
	}
	while $tlevel < level { tstart }
	quit sc
}

/// True when the SCO tables already hold the contest data. The check covers the parent tables that every
/// other table depends on, so a partly loaded namespace is not reloaded on top of itself.
ClassMethod IsDatasetLoaded() As %Boolean
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Location WHERE uid = ?", "LOC-WARE-001")
	quit:'rs.%Next() 0
	quit:rs.%GetData(1)>0 1
	// Any other data in the parent tables also means "do not load on top of it".
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT (SELECT COUNT(*) FROM SC_Data.Supplier WHERE uid NOT %STARTSWITH 'SUP-T') + (SELECT COUNT(*) FROM SC_Data.Product)")
	quit:'rs.%Next() 0
	quit rs.%GetData(1) > 0
}

ClassMethod IsOwnDatasetLoaded() As %Boolean
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.Location WHERE uid = ?", ..#OWNMARKER)
	quit:'rs.%Next() 0
	quit rs.%GetData(1) > 0
}

/// Load the contest dataset with SCO's own loader.
ClassMethod LoadDataset(dataDir As %String) As %Status
{
	set sc = ..CheckDir(dataDir, "suppliers.csv")
	quit:$$$ISERR(sc) sc
	set dataDir = ##class(%File).NormalizeDirectory(dataDir)
	write !, "[CrunchCo] Loading contest dataset from ", dataDir
	set sc = ##class(SC.Core.Util.DataLoader).LoadData(dataDir)
	quit:$$$ISERR(sc) sc
	set ^CrunchCo.Install("datasetLoaded") = $zdatetime($ztimestamp, 3)
	quit $$$OK
}

/// F5.1: load the basket recipes (BOM.csv), which SC.Core.Util.DataLoader.LoadData skips (BUG-3). Only when
/// SC_Data.BOM is empty, so running it again changes nothing.
ClassMethod EnsureBOM(dataDir As %String = {..DefaultDataDir()}) As %Status
{
	if ..IsBOMLoaded() {
		write !, "[CrunchCo] Basket recipes (BOM) already loaded, skipping"
		quit $$$OK
	}
	quit ..LoadBOM(dataDir)
}

ClassMethod IsBOMLoaded() As %Boolean
{
	&sql(SELECT COUNT(*) INTO :n FROM SC_Data.BOM)
	quit (SQLCODE = 0) && (n > 0)
}

/// Load BOM.csv with SCO's own SC.Core.Util.DataLoader.LoadBOM. That loader reads "bom.csv" in lower case, wants
/// header names without spaces and 0/1 in IsAlternate, while the contest file has "BOM.csv", "Parent Item Id" and
/// NO/YES; on a mismatch it loads nothing and still returns OK (BUG-3). So a copy with only those three things
/// normalized goes to a temporary folder, and the row count is checked afterwards.
ClassMethod LoadBOM(dataDir As %String) As %Status
{
	set sc = ..CheckDir(dataDir, "BOM.csv")
	quit:$$$ISERR(sc) sc
	set dataDir = ##class(%File).NormalizeDirectory(dataDir)
	set tmp = ##class(%File).NormalizeDirectory("crunchco-bom-"_$job, ##class(%File).GetDirectory(##class(%File).TempFilename("csv")))
	do ##class(%File).RemoveDirectoryTree(tmp)
	quit:'##class(%File).CreateDirectoryChain(tmp) $$$ERROR($$$GeneralError, "INSTALL_TEMP_DIR: cannot create "_tmp)
	try {
		set in = ##class(%Stream.FileCharacter).%New()
		$$$ThrowOnError(in.LinkToFile(dataDir_"BOM.csv"))
		set out = ##class(%Stream.FileCharacter).%New()
		$$$ThrowOnError(out.LinkToFile(tmp_"bom.csv"))
		set flagColumn = 0, rows = 0
		while 'in.AtEnd {
			set line = $zstrip(in.ReadLine(), ">", $char(13))
			continue:line=""
			if 'flagColumn {
				set line = $translate(line, " ")
				for i = 1:1:$length(line, ",") { set:$zconvert($piece(line, ",", i), "U")="ISALTERNATE" flagColumn = i }
				set:'flagColumn flagColumn = -1
			} elseif flagColumn > 0 {
				set flag = $zconvert($zstrip($piece(line, ",", flagColumn), "<>W"), "U")
				set:flag'="" $piece(line, ",", flagColumn) = $case(flag, "YES": 1, "Y": 1, "TRUE": 1, "1": 1, : 0)
				set rows = rows + 1
			}
			$$$ThrowOnError(out.WriteLine(line))
		}
		$$$ThrowOnError(out.%Save())
		kill in, out
		write !, "[CrunchCo] Loading basket recipes (BOM, ", rows, " rows) from ", dataDir
		$$$ThrowOnError(##class(SC.Core.Util.DataLoader).LoadBOM(tmp))
		if '..IsBOMLoaded() {
			$$$ThrowStatus($$$ERROR($$$GeneralError, "INSTALL_BOM_NOT_LOADED: SC.Core.Util.DataLoader.LoadBOM loaded no rows from "_dataDir_"BOM.csv"))
		}
		set ^CrunchCo.Install("bomLoaded") = $zdatetime($ztimestamp, 3)
	} catch ex {
		set sc = ex.AsStatus()
	}
	do ##class(%File).RemoveDirectoryTree(tmp)
	quit sc
}

/// Load the own dataset (data/own_dataset) with SCO's per-file loaders. Needs the contest products.
ClassMethod LoadOwnDataset(ownDir As %String) As %Status
{
	set sc = ..CheckDir(ownDir, "locations.csv")
	quit:$$$ISERR(sc) sc
	set ownDir = ##class(%File).NormalizeDirectory(ownDir)
	write !, "[CrunchCo] Loading own dataset from ", ownDir
	set loaders = $listfromstring(..#OWNLOADERS, ",")
	set ptr = 0
	while $listnext(loaders, ptr, loader) {
		set sc = $classmethod("SC.Core.Util.DataLoader", loader, ownDir)
		quit:$$$ISERR(sc)
	}
	quit:$$$ISERR(sc) sc
	set ^CrunchCo.Install("ownDatasetLoaded") = $zdatetime($ztimestamp, 3)
	quit $$$OK
}

ClassMethod BuildCubes(cubeList As %String) As %Status
{
	set sc = $$$OK
	set cubes = $listfromstring(cubeList, ",")
	set ptr = 0
	while $listnext(cubes, ptr, cube) {
		write !, "[CrunchCo] Building cube ", cube
		set sc = $system.Status.AppendStatus(sc, ..BuildCube(cube))
	}
	quit sc
}

/// Build one cube. SCO synchronizes its own cubes in the background after data changes (DSTIME=AUTO),
/// which can hold the cube lock for a while: wait and retry instead of failing the installation.
/// The lock error can come back as a status or, for a related cube, as an exception: both are retried.
/// The default waits up to 10 minutes: on a single-core host SCO's own build can hold the lock for several minutes.
ClassMethod BuildCube(cube As %String, attempts As %Integer = 120, waitSeconds As %Integer = 5) As %Status
{
	for try = 1:1:attempts {
		try {
			set sc = ##class(%DeepSee.Utils).%BuildCube(cube, 0, 0)
		} catch ex {
			set sc = ex.AsStatus()
		}
		quit:$$$ISOK(sc)
		quit:$system.Status.GetErrorCodes(sc)'[20005
		write !, "[CrunchCo] Cube ", cube, " is locked by another process, retrying in ", waitSeconds, "s (", try, "/", attempts, ")"
		do:(try = 1)||((try # 12) = 0) ..ShowBuildLocks()
		hang waitSeconds
	}
	quit sc
}

/// Diagnostics for a cube lock wait: who holds the IRIS BI build locks, and what that process is running.
ClassMethod ShowBuildLocks() [ Private ]
{
	try {
		new $namespace
		set $namespace = "%SYS"
		set rs = ##class(%ResultSet).%New("%SYS.LockQuery:List")
		do rs.Execute("")
		while rs.Next() {
			set name = rs.Get("LockString")
			continue:name'["DeepSee.Build"
			set owner = rs.Get("Owner")
			write !, "[CrunchCo]   lock ", name, " held by ", owner, " (", rs.Get("Mode"), ")"
			set job = ##class(%SYS.ProcessQuery).%OpenId(+owner)
			continue:'$isobject(job)
			write !, "[CrunchCo]     process ", +owner, ": ", job.CurrentLineAndRoutine, " state ", job.State, " namespace ", job.NameSpace, " user ", job.UserName, " type ", job.JobType
		}
	} catch ex {
		write !, "[CrunchCo]   lock diagnostics unavailable: ", ex.DisplayString()
	}
}

/// Create or update the web applications. Idempotent.
ClassMethod WebApps() As %Status
{
	set namespace = $namespace
	set role = ..DatabaseRole(namespace)
	set sc = ..DashboardRole()
	quit:$$$ISERR(sc) sc
	set sc = ..WriteHomePage()
	quit:$$$ISERR(sc) sc
	set homeDir = ##class(CrunchCo.Board.Home).HomeDir()
	new $namespace
	set $namespace = "%SYS"
	set sc = $$$OK
	set apps = $listfromstring(..#WEBAPPS, ",")
	set ptr = 0
	while $listnext(apps, ptr, app) {
		kill props
		set path = $piece(app, "|"), props("DispatchClass") = $piece(app, "|", 2), props("Description") = $piece(app, "|", 3)
		set props("NameSpace") = namespace
		set props("Enabled") = 1
		set page = (props("DispatchClass") = "")
		set props("AutheEnabled") = $select(page: 32, 1: 96)   // 32 password + 64 unauthenticated
		// The Sleigh Board is one web page (CrunchCo.Board.Home): no IRIS BI portal or dashboard is served.
		set props("DeepSeeEnabled") = 0
		set props("MatchRoles") = ":"_role_$select(page: ":"_..#DASHBOARDROLE, 1: "")
		set props("CookiePath") = path_"/"
		set props("IsNameSpaceDefault") = 0
		// The page application also serves index.html, the short link to the page.
		set:page props("Path") = homeDir, props("ServeFiles") = 1
		if ##class(Security.Applications).Exists(path) {
			set sc = ##class(Security.Applications).Modify(path, .props)
		} else {
			set sc = ##class(Security.Applications).Create(path, .props)
		}
		quit:$$$ISERR(sc)
		write !, "[CrunchCo] Web application ", path, " ready"
	}
	quit sc
}

/// The Sleigh Board used to be an IRIS BI dashboard (split in two for a while in version 1.1.0); since 2026-12-10 it
/// is one web page (SDD F4.8). Remove the old dashboards from an upgraded instance. Idempotent.
ClassMethod RemoveOldDashboards() As %Status
{
	set sc = $$$OK
	for name = "Sleigh Board/Sleigh Board Details.dashboard", "Sleigh Board/Sleigh Board.dashboard" {
		continue:'##class(%DeepSee.UserLibrary.Utils).%FolderItemExists(name)
		write !, "[CrunchCo] Removing the old dashboard ", name
		set sc = $system.Status.AppendStatus(sc, ##class(%DeepSee.UserLibrary.Utils).%DeleteFolderItem(name))
	}
	quit sc
}

/// Write index.html, the short link page, into the static folder of the page web application. Idempotent.
ClassMethod WriteHomePage() As %Status
{
	set dir = ##class(CrunchCo.Board.Home).HomeDir()
	quit:'##class(%File).CreateDirectoryChain(dir) $$$ERROR($$$GeneralError, "Cannot create "_dir)
	set file = ##class(%Stream.FileCharacter).%New()
	set sc = file.LinkToFile(dir_"index.html")
	quit:$$$ISERR(sc) sc
	set file.TranslateTable = "UTF8"
	do file.Clear()
	do file.Write(##class(CrunchCo.Board.Home).HomePage())
	quit file.%Save()
}

/// Create the role of the Sleigh Board page: use of IRIS BI (the page reads its KPIs and cubes as the logged-in
/// user) and SELECT on the SCO tables (schema SC_Data), which the F1 supplier metrics and the Pack first KPI read
/// with dynamic SQL. Read only: no other privilege. Idempotent.
ClassMethod DashboardRole() As %Status
{
	set sc = ..CreateDashboardRole()
	quit:$$$ISERR(sc) sc
	set rs = ##class(%SQL.Statement).%ExecDirect(, "GRANT SELECT ON SCHEMA SC_Data TO "_..#DASHBOARDROLE)
	quit:rs.%SQLCODE<0 $$$ERROR($$$SQLError, rs.%SQLCODE, rs.%Message)
	quit $$$OK
}

ClassMethod CreateDashboardRole() As %Status [ Private ]
{
	new $namespace
	set $namespace = "%SYS"
	quit:##class(Security.Roles).Exists(..#DASHBOARDROLE) $$$OK
	quit ##class(Security.Roles).Create(..#DASHBOARDROLE, "Sleigh Board: view the Sleigh Board page", "%DeepSee_Portal:U")
}

/// Role named after the resource of the namespace's default globals database (e.g. %DB_SC).
ClassMethod DatabaseRole(namespace As %String) As %String [ Private ]
{
	set dir = $piece(##class(%SYS.Namespace).GetGlobalDest(namespace), "^", *)
	new $namespace
	set $namespace = "%SYS"
	set db = ##class(SYS.Database).%OpenId(dir)
	quit $select($isobject(db): db.ResourceName, 1: "%DB_"_namespace)
}

ClassMethod CheckDir(dir As %String, marker As %String) As %Status [ Private ]
{
	set dir = ##class(%File).NormalizeDirectory(dir)
	quit:'##class(%File).DirectoryExists(dir) $$$ERROR($$$GeneralError, "INSTALL_DATA_DIR_NOT_FOUND: Dataset folder '"_dir_"' does not exist")
	quit:'##class(%File).Exists(dir_marker) $$$ERROR($$$GeneralError, "INSTALL_DATA_FILES_MISSING: '"_dir_"' does not contain "_marker)
	quit $$$OK
}

/// Folder of the bundled contest dataset, next to the installed module sources.
ClassMethod DefaultDataDir() As %String
{
	quit ..Root()_"data/contest/"
}

/// Folder of the own dataset.
ClassMethod DefaultOwnDataDir() As %String
{
	quit ..Root()_"data/own_dataset/"
}

ClassMethod Root() As %String [ Private ]
{
	set root = $get(^CrunchCo.Install("root"))
	quit:root'="" ##class(%File).NormalizeDirectory(root)
	quit "/home/irisowner/app/"
}

/// Called by IPM with the module root, so the default folders also work outside Docker.
/// Called by IPM on activation. root: folder with the installed data/ and web/ files (copied by the module's
/// FileCopy resources); source: the module source folder (for repository checks in the tests).
ClassMethod RunFromModule(root As %String, source As %String = "") As %Status
{
	set ^CrunchCo.Install("root") = ##class(%File).NormalizeDirectory(root)
	set:source'="" ^CrunchCo.Install("source") = ##class(%File).NormalizeDirectory(source)
	quit ..Run()
}

}
