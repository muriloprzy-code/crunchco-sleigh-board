/// Installation test: the app is installed, the contest dataset is loaded once,
/// and running the installer again changes nothing.
Class CrunchCo.Test.Install Extends %UnitTest.TestCase
{

/// Row counts after installation: contest dataset (docs/DATA_DISCOVERY.md, section 2)
/// plus the own dataset (data/own_dataset: 7 locations, 5 suppliers, 10 lots, 15 POs, 16 PO lines, 13 shipments, 13 shipment lines).
Parameter EXPECTEDROWS = "Location:24,Product:24,Supplier:11,Customer:10,Carrier:3,ProductInventory:130,PurchaseOrder:1525,PurchaseOrderLine:2990,SupplyShipment:1790,SupplyShipmentLine:2799,SalesOrder:3620,SalesOrderLine:7161,SalesShipment:4204,SalesShipmentLine:6625,InventoryThreshold:24,DemandPlan:38";

Method TestClassesInstalled()
{
	for cls = "CrunchCo.Config", "CrunchCo.Installer" {
		do $$$AssertTrue(##class(%Dictionary.CompiledClass).%ExistsId(cls), cls_" is compiled")
	}
}

Method TestDatasetLoaded()
{
	do ..AssertExpectedRows("after installation")
	do $$$AssertTrue(##class(CrunchCo.Installer).IsDatasetLoaded(), "IsDatasetLoaded() reports the dataset")
}

Method TestOwnDatasetLoaded()
{
	do $$$AssertTrue(##class(CrunchCo.Installer).IsOwnDatasetLoaded(), "IsOwnDatasetLoaded() reports the own dataset")
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE destinationLocationId = ?", "LOC-TEST-001")
	do rs.%Next()
	do $$$AssertEquals(rs.%GetData(1), 13, "13 own shipments go to the test warehouse")
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE destinationLocationId = ?", "LOC-WARE-001")
	do rs.%Next()
	do $$$AssertEquals(rs.%GetData(1), 1777, "Contest warehouse still has exactly the 1,777 contest shipments")
}

Method TestF1ArtifactsInstalled()
{
	do $$$AssertTrue(##class(%DeepSee.Utils).%CubeExists("SupplierDeliveries"), "SupplierDeliveries cube exists")
	do $$$AssertEquals(##class(%DeepSee.Utils).%GetCubeFactCount("SupplierDeliveries"), 1790, "Cube is built with every supply shipment")
	do $$$AssertTrue(##class(%DeepSee.Utils).%KPIExists("OnTimeDelivery"), "OnTimeDelivery KPI exists")
	do $$$AssertTrue(##class(%DeepSee.Utils).%KPIExists("WorstSuppliers"), "WorstSuppliers KPI exists")
}

Method TestF2ArtifactsInstalled()
{
	do $$$AssertTrue(##class(CrunchCo.REST.SwaggerUI).IsLoaded(), "Swagger UI files stored in the database")
	new $namespace
	set $namespace = "%SYS"
	for app = $lb("/crunchco/api/v1", "CrunchCo.Batch.API"), $lb("/crunchco/api/example", "CrunchCo.REST.Example") {
		set path = $list(app, 1)
		do $$$AssertTrue(##class(Security.Applications).Exists(path), path_" web application exists")
		do ##class(Security.Applications).Get(path, .props)
		do $$$AssertEquals($get(props("DispatchClass")), $list(app, 2), path_" dispatch class")
		do $$$AssertEquals($get(props("NameSpace")), "SC", path_" namespace")
		do $$$AssertEquals($get(props("AutheEnabled")), 96, path_" allows password and unauthenticated (docs only) access")
		kill props
	}
}

Method TestConfigInitialized()
{
	do $$$AssertTrue($data(^CrunchCo.Config("ReferenceDate")), "Installer stored the reference date")
}

Method TestInstallerIsIdempotent()
{
	merge saved = ^CrunchCo.Config
	do $$$AssertStatusOK(##class(CrunchCo.Installer).Run(##class(CrunchCo.Installer).DefaultDataDir()), "Second run succeeds")
	do ..AssertExpectedRows("after a second installer run")
	set same = 1, key = ""
	for {
		set key = $order(saved(key), 1, value)
		quit:key=""
		if $get(^CrunchCo.Config(key)) '= value set same = 0
	}
	do $$$AssertTrue(same, "Second run keeps the stored configuration")
}

/// IPM activates the module inside a transaction. Lock releases inside a transaction wait for its end, so the
/// installer must not build cubes inside it: SCO's cube synchronization would wait on the build locks for ever.
Method TestRunInsideTransactionReleasesBuildLocks()
{
	tstart
	set sc = ##class(CrunchCo.Installer).Run(##class(CrunchCo.Installer).DefaultDataDir())
	set level = $tlevel, held = ..HeldBuildLocks()
	while $tlevel { tcommit }
	do $$$AssertStatusOK(sc, "Installer runs inside a transaction")
	do $$$AssertEquals(level, 1, "Installer gives the caller its transaction level back")
	do $$$AssertEquals(held, "", "No IRIS BI build lock is still held after the installer")
}

/// IRIS BI build locks (^DeepSee.Build) held by this process, comma separated.
ClassMethod HeldBuildLocks() As %String
{
	set job = $job, held = ""
	new $namespace
	set $namespace = "%SYS"
	set rs = ##class(%ResultSet).%New("%SYS.LockQuery:List")
	do rs.Execute("")
	while rs.Next() {
		continue:(+rs.Get("Owner") '= job)||(rs.Get("LockString") '[ "DeepSee.Build")
		set held = held_$select(held = "": "", 1: ",")_rs.Get("LockString")
	}
	quit held
}

Method TestLoadedDatasetIsNotReloaded()
{
	// The dataset is already loaded, so the installer must not even look at the data directory.
	set sc = ##class(CrunchCo.Installer).Run("/no/such/dir/")
	do $$$AssertStatusOK(sc, "An already loaded dataset is skipped, whatever the data directory")
	do ..AssertExpectedRows("after a run with a missing data directory")
}

/// The contest files are the official ones: each matches its SHA-256 from the pinned setup commit.
Method TestContestFilesMatchOfficialHashes()
{
	set dir = ##class(CrunchCo.Installer).DefaultDataDir(), files = ##class(CrunchCo.Installer).#DATASETFILES
	do $$$AssertEquals($length(files, ","), 17, "17 contest files are listed")
	for i = 1:1:$length(files, ",") {
		set name = $piece($piece(files, ",", i), ":"), sha = $piece($piece(files, ",", i), ":", 2)
		do $$$AssertStatusOK(##class(CrunchCo.Installer).VerifyFile(dir_name, sha), name_" matches its official hash")
	}
	do $$$AssertTrue(##class(CrunchCo.Installer).#DATASETURL [ "/90f15b90705043aab2cd79092db925acc3604a62/", "Download pinned to one commit")
}

Method TestHashMismatchIsReported()
{
	set file = ##class(%File).TempFilename("csv")
	set stream = ##class(%Stream.FileBinary).%New()
	do stream.LinkToFile(file), stream.Write("not the contest data"), stream.%Save()
	set sc = ##class(CrunchCo.Installer).VerifyFile(file, $translate($justify("", 64), " ", "0"))
	do $$$AssertTrue($system.Status.GetErrorText(sc) [ "INSTALL_DATA_HASH_MISMATCH", "A changed file is reported")
	do ##class(%File).Delete(file)
	set sc = ##class(CrunchCo.Installer).VerifyFile(file, $translate($justify("", 64), " ", "0"))
	do $$$AssertTrue($system.Status.GetErrorText(sc) [ "INSTALL_DATA_FILES_MISSING", "A missing file is reported")
}

/// Files that are already there and correct are not downloaded again (the URL below cannot answer).
Method TestValidFilesAreNotDownloadedAgain()
{
	set sc = ##class(CrunchCo.Installer).DownloadDataset(##class(CrunchCo.Installer).DefaultDataDir(), "http://127.0.0.1:9/")
	do $$$AssertStatusOK(sc, "Nothing to download")
}

Method TestDownloadFailureIsReported()
{
	set dir = ##class(%File).NormalizeDirectory(##class(%File).TempFilename("dir"))
	set sc = ##class(CrunchCo.Installer).DownloadDataset(dir, "http://127.0.0.1:9/")
	do $$$AssertTrue($system.Status.GetErrorText(sc) [ "INSTALL_DATA_DOWNLOAD_FAILED", "A download that fails is reported")
	set first = $piece($piece(##class(CrunchCo.Installer).#DATASETFILES, ","), ":")
	do $$$AssertNotTrue(##class(%File).Exists(dir_first), "No partial file is left")
	do ##class(%File).RemoveDirectoryTree(dir)
}

Method TestMissingDataDirIsReported()
{
	set sc = ##class(CrunchCo.Installer).LoadDataset("/no/such/dir/")
	do $$$AssertStatusNotOK(sc, "LoadDataset fails on a missing directory")
	do $$$AssertTrue($system.Status.GetErrorText(sc) [ "INSTALL_DATA_DIR_NOT_FOUND", "Error carries INSTALL_DATA_DIR_NOT_FOUND")
}

/// A slow (single-core) host must not abort the install while SCO holds a cube lock: wait at least 10 minutes.
Method TestCubeLockWaitIsLongEnough()
{
	set m = ##class(%Dictionary.CompiledMethod).%OpenId("CrunchCo.Installer||BuildCube")
	do $$$AssertTrue($isobject(m), "BuildCube exists")
	quit:'$isobject(m)
	set spec = m.FormalSpec, attempts = 0, wait = 0
	for i = 1:1:$length(spec, ",") {
		set arg = $piece(spec, ",", i), name = $piece($piece(arg, ":"), "="), default = $piece(arg, "=", 2)
		set:name="attempts" attempts = default
		set:name="waitSeconds" wait = default
	}
	do $$$AssertTrue(attempts * wait >= 600, "Default lock wait is "_(attempts * wait)_" s")
}

Method AssertExpectedRows(when As %String)
{
	set pairs = $listfromstring(..#EXPECTEDROWS, ",")
	set ptr = 0
	while $listnext(pairs, ptr, pair) {
		set table = $piece(pair, ":", 1), expected = $piece(pair, ":", 2)
		set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data."_table)
		do rs.%Next()
		do $$$AssertEquals(rs.%GetData(1), expected, "SC_Data."_table_" has "_expected_" rows "_when)
	}
}

}
