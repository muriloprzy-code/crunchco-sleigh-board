/// Runs every %UnitTest class under tests/ and ends the process with exit code 0 (all passed) or 1.
/// Used by scripts/test.sh: <example>do ##class(CrunchCo.TestRunner).RunAndExit("/home/irisowner/app/tests/")</example>
Class CrunchCo.TestRunner
{

ClassMethod RunAndExit(testsRoot As %String = "/home/irisowner/app/tests/")
{
	set failed = ..Run(testsRoot)
	do $system.Process.Terminate(, $select(failed:1, 1:0))
}

/// Returns 1 when any test failed or no test ran.
ClassMethod Run(testsRoot As %String) As %Boolean
{
	set ^UnitTestRoot = ##class(%File).NormalizeDirectory(testsRoot)
	// /nodelete keeps the test classes compiled; /recursive picks up every sub-folder.
	set sc = ##class(%UnitTest.Manager).RunTest("CrunchCo/Test", "/nodelete/recursive")
	if $$$ISERR(sc) {
		write !, "Test run error: ", $system.Status.GetErrorText(sc), !
		quit 1
	}
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 ID FROM %UnitTest_Result.TestInstance ORDER BY ID DESC")
	quit:'rs.%Next() 1
	set instance = rs.%GetData(1)
	set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*), SUM(CASE WHEN Status = 0 THEN 1 ELSE 0 END) FROM %UnitTest_Result.TestMethod WHERE TestCase->TestSuite->TestInstance = ?", instance)
	do rs.%Next()
	set total = rs.%GetData(1), failures = +rs.%GetData(2)
	write !, "==== Sleigh Board tests: ", total, " test methods, ", failures, " failed ====", !
	quit (total = 0) || (failures > 0)
}

}
