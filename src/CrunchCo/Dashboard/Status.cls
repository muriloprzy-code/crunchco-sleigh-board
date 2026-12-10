/// Status bands shared by the Sleigh Board KPIs (F4.7): the status is always a word (OK, WARNING, CRITICAL,
/// NO DATA), never only a color. Health is the same as a number for the scorecard lamp, which has two colors
/// (green for positive values, red for negative, strength = size of the value): OK 1, WARNING -0.5, CRITICAL -1.
Class CrunchCo.Dashboard.Status
{

/// Higher is better: OK at or above target, WARNING at or above floor, else CRITICAL.
ClassMethod Higher(value As %String, target As %Numeric, floor As %Numeric) As %String
{
	quit:value="" "NO DATA"
	quit $select(value >= target: "OK", value >= floor: "WARNING", 1: "CRITICAL")
}

/// Lower is better: OK up to okLimit, WARNING up to warningLimit, else CRITICAL.
ClassMethod Lower(value As %String, okLimit As %Numeric, warningLimit As %Numeric) As %String
{
	quit:value="" "NO DATA"
	quit $select(value <= okLimit: "OK", value <= warningLimit: "WARNING", 1: "CRITICAL")
}

ClassMethod Health(status As %String) As %String
{
	quit $case(status, "OK": 1, "WARNING": -0.5, "CRITICAL": -1, : "")
}

}
