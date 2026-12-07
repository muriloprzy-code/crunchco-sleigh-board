/// One-shot, idempotent setup for Sleigh Board in the SC namespace.
/// Called by the IPM module on activation (module.xml) and therefore during the Docker build.
/// Running it again changes nothing: configuration values are kept and each dataset is loaded only once.
Class CrunchCo.Installer
{

/// SCO cubes that are rebuilt after data is loaded.
Parameter SCOCUBES = "SupplyShipmentCube,ProductInventoryCube,SalesOrderCube,SalesOrderLineCube,SalesShipmentCube";

/// Sleigh Board cubes, rebuilt on every run so they follow the current reference date.
Parameter APPCUBES = "SupplierDeliveries";

/// SCO per-file loaders for the own dataset, in dependency order.
Parameter OWNLOADERS = "LoadLocation,LoadSupplier,LoadProductInventory,LoadPurchaseOrder,LoadPurchaseOrderLine,LoadSupplyShipment,LoadSupplyShipmentLine";

/// Marker row of the own dataset.
Parameter OWNMARKER = "LOC-TEST-001";

/// Install entry point. dataDir is the folder holding the contest CSV files; ownDir the own dataset.
ClassMethod Run(dataDir As %String = {..DefaultDataDir()}, ownDir As %String = {..DefaultOwnDataDir()}) As %Status
{
	set sc = $$$OK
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
		if loaded { $$$ThrowOnError(..BuildCubes(..#SCOCUBES)) }
		$$$ThrowOnError(..BuildCubes(..#APPCUBES))
		write !, "[CrunchCo] Excluded deliveries logged: ", ##class(CrunchCo.Supplier.Metrics).LogExclusions()
		$$$ThrowOnError(##class(CrunchCo.Supplier.SCOKpi).Register())
		write !, "[CrunchCo] SCO Business KPI OnTimeDelivery registered"
		set ^CrunchCo.Install("lastRun") = $zdatetime($ztimestamp, 3)
		write !, "[CrunchCo] Installation complete", !
	} catch ex {
		set sc = ex.AsStatus()
		write !, "[CrunchCo] Installation failed: ", $system.Status.GetErrorText(sc), !
	}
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
ClassMethod BuildCube(cube As %String, attempts As %Integer = 24, waitSeconds As %Integer = 5) As %Status
{
	for try = 1:1:attempts {
		set sc = ##class(%DeepSee.Utils).%BuildCube(cube, 0, 0)
		quit:$$$ISOK(sc)
		quit:$system.Status.GetErrorCodes(sc)'[20005
		write !, "[CrunchCo] Cube ", cube, " is locked by another process, retrying in ", waitSeconds, "s (", try, "/", attempts, ")"
		hang waitSeconds
	}
	quit sc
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
ClassMethod RunFromModule(root As %String) As %Status
{
	set ^CrunchCo.Install("root") = ##class(%File).NormalizeDirectory(root)
	quit ..Run()
}

}
