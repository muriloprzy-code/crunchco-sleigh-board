/// F5.8 "Sam's Monday to-do": the actions of the day (F5.6), most urgent first, each with its reason.
Class CrunchCo.Monday.ToDoKPI Extends %DeepSee.KPI
{

Parameter FORCECOMPUTE = 1;

XData KPI [ XMLNamespace = "http://www.intersystems.com/deepsee/kpi" ]
{
<kpi xmlns="http://www.intersystems.com/deepsee/kpi" name="MondayToDo" displayName="Sam's Monday to-do"
  caption="What to do first today, and why" sourceType="manual">
  <property name="Action" displayName="Action"/>
  <property name="Why" displayName="Why"/>
  <property name="Type" displayName="Type"/>
</kpi>
}

Method %OnLoadKPI() As %Status
{
	set view = ##class(CrunchCo.Monday.Service).Monday()
	quit:view.%IsDefined("error") $$$ERROR($$$GeneralError, view.error.code_": "_view.error.message)
	set iter = view.actions.%GetIterator(), n = 0
	while iter.%GetNext(, .action) {
		set n = n + 1
		set ..%seriesNames(n) = action.rank
		set ..%data(n, "Action") = action.title
		set ..%data(n, "Why") = action.detail
		set ..%data(n, "Type") = action.type
	}
	set ..%seriesCount = n
	quit $$$OK
}

}
