/// One-shot, idempotent setup for Sleigh Board in the SC namespace.
/// Called by the IPM module on activation (module.xml) and therefore during the Docker build.
/// Running it again changes nothing: configuration values are kept and the dataset is loaded only once.
Class CrunchCo.Installer
{

/// SCO cubes that are rebuilt after the contest dataset is loaded.
Parameter SCOCUBES = "SupplyShipmentCube,ProductInventoryCube,SalesOrderCube,SalesOrderLineCube,SalesShipmentCube";

/// Install entry point. dataDir is the folder holding the contest CSV files.
ClassMethod Run(dataDir As %String = {..DefaultDataDir()}) As %Status
{
	set sc = $$$OK
	try {
		do ##class(CrunchCo.Config).InitDefaults()
		write !, "[CrunchCo] Configuration ready (reference date ", ##class(CrunchCo.Config).Get("ReferenceDate"), ")"
		if ..IsDatasetLoaded() {
			write !, "[CrunchCo] Contest dataset already loaded, skipping"
		} else {
			$$$ThrowOnError(..LoadDataset(dataDir))
		}
		set ^CrunchCo.Install("lastRun") = $zdatetime($ztimestamp, 3)
		write !, "[CrunchCo] Installation complete", !
	} catch ex {
		set sc = ex.AsStatus()
		write !, "[CrunchCo] Installation failed: ", $system.Status.GetErrorText(sc), !
	}
	quit sc
}

/// True when the SCO tables already hold data. The check covers the parent tables that every
/// other table depends on, so a partly loaded namespace is not reloaded on top of itself.
ClassMethod IsDatasetLoaded() As %Boolean
{
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT (SELECT COUNT(*) FROM SC_Data.Location) + (SELECT COUNT(*) FROM SC_Data.Supplier) + (SELECT COUNT(*) FROM SC_Data.Product)")
	quit:'rs.%Next() 0
	quit rs.%GetData(1) > 0
}

/// Load the contest dataset with SCO's own loader, then rebuild the SCO cubes so they reflect the data.
ClassMethod LoadDataset(dataDir As %String) As %Status
{
	set dataDir = ##class(%File).NormalizeDirectory(dataDir)
	quit:'##class(%File).DirectoryExists(dataDir) $$$ERROR($$$GeneralError, "INSTALL_DATA_DIR_NOT_FOUND: Dataset folder '"_dataDir_"' does not exist")
	quit:'##class(%File).Exists(dataDir_"suppliers.csv") $$$ERROR($$$GeneralError, "INSTALL_DATA_FILES_MISSING: '"_dataDir_"' does not contain the contest CSV files")
	write !, "[CrunchCo] Loading contest dataset from ", dataDir
	set sc = ##class(SC.Core.Util.DataLoader).LoadData(dataDir)
	quit:$$$ISERR(sc) sc
	set ^CrunchCo.Install("datasetLoaded") = $zdatetime($ztimestamp, 3)
	quit ..BuildSCOCubes()
}

ClassMethod BuildSCOCubes() As %Status
{
	set sc = $$$OK
	set cubes = $listfromstring(..#SCOCUBES, ",")
	set ptr = 0
	while $listnext(cubes, ptr, cube) {
		write !, "[CrunchCo] Building cube ", cube
		set sc = $system.Status.AppendStatus(sc, ##class(%DeepSee.Utils).%BuildCube(cube, 0, 0))
	}
	quit sc
}

/// Folder of the bundled contest dataset, next to the installed module sources.
ClassMethod DefaultDataDir() As %String
{
	set root = $get(^CrunchCo.Install("root"))
	quit:root'="" ##class(%File).NormalizeDirectory(root_"data/contest/")
	quit "/home/irisowner/app/data/contest/"
}

/// Called by IPM with the module root, so DefaultDataDir() also works outside Docker.
ClassMethod RunFromModule(root As %String) As %Status
{
	set ^CrunchCo.Install("root") = ##class(%File).NormalizeDirectory(root)
	quit ..Run(..DefaultDataDir())
}

}
