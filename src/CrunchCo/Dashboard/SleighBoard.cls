/// F4.5 to F4.9 and F5.8: the Sleigh Board dashboard, kept in code. Compiling this class imports it into the IRIS BI
/// folder "Sleigh Board". One screen, twelve widgets, the most urgent first: Sam's Monday to-do on the left; the
/// status tiles (humidity, baskets of the week, stock near expiry, sales and suppliers on time) on the right; then the
/// call list, use it or lose it, the pack list, Naughty or Nice and two IRIS BI charts. The to-do, the tiles and
/// the lists are IRIS BI portlets (CrunchCo.Dashboard.CardPortlet) that draw each KPI as a readable card with its
/// status written out; the charts are native IRIS BI charts. Palette: snow background, pine green title bars,
/// white cards; green OK, amber WARNING, red CRITICAL, always next to the status text.
Class CrunchCo.Dashboard.SleighBoard Extends %DeepSee.UserLibrary.Container [ DependsOn = (CrunchCo.Dashboard.CardPortlet, CrunchCo.Monday.ToDoKPI, CrunchCo.Monday.BasketsKPI, CrunchCo.Monday.CallListKPI, CrunchCo.Monday.UseOrLoseKPI, CrunchCo.Dashboard.NearExpiryKPI, CrunchCo.Dashboard.SalesOnTimeKPI, CrunchCo.Dashboard.PackFirstKPI, CrunchCo.Dashboard.FreshByChristmasKPI, CrunchCo.Dashboard.RevenueKPI) ]
{

/// Web application with IRIS BI enabled that serves the dashboard (created by CrunchCo.Installer).
Parameter WEBAPP = "/csp/sleighboard";

Parameter DASHBOARD = "Sleigh Board/Sleigh Board.dashboard";

/// Path of the dashboard viewer, e.g. for http://localhost:52773 + ViewerPath().
ClassMethod ViewerPath(dashboard As %String = {..#DASHBOARD}) As %String
{
	quit ..#WEBAPP_"/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD="_$zconvert(dashboard, "O", "URL")
}

/// Short link to the dashboard: a static page of the web application that forwards to the viewer.
/// IRIS serves no page at the bare application root, so the short link names index.html.
ClassMethod HomePath() As %String
{
	quit ..#WEBAPP_"/index.html"
}

/// Folder of the static files of the web application: the folder of the namespace's default web application,
/// where IRIS writes the browser files of the Sleigh Board card portlet when it compiles it (Zen generates
/// CrunchCo_Dashboard.js there). The installer writes index.html there too.
ClassMethod HomeDir() As %String
{
	set app = $system.CSP.GetDefaultApp($namespace), path = ""
	if app '= "" {
		new $namespace
		set $namespace = "%SYS"
		set:$$$ISOK(##class(Security.Applications).Get(app, .props)) path = $get(props("Path"))
	}
	set:path="" path = ##class(%File).SubDirectoryName($system.Util.InstallDirectory()_"csp", $zconvert($namespace, "L"))
	quit ##class(%File).NormalizeDirectory(path)
}

/// The short link page: plain HTML, forwards at once and also offers the link.
ClassMethod HomePage() As %String
{
	set viewer = ..ViewerPath()
	quit "<!DOCTYPE html>"_$char(10)_"<html lang=""en""><head><meta charset=""utf-8"">"
		_"<meta http-equiv=""refresh"" content=""0; url="_viewer_""">"
		_"<title>Sleigh Board</title></head>"_$char(10)
		_"<body style=""font-family: sans-serif; background: #F6F4EE; color: #14452F"">"
		_"<p>Opening the <a href="""_viewer_""">Sleigh Board dashboard</a>...</p></body></html>"_$char(10)
}

XData Contents [ XMLNamespace = "http://www.intersystems.com/deepsee/library" ]
{
<items>
<dashboard xmlns="http://www.intersystems.com/deepsee/library" name="Sleigh Board" folderName="Sleigh Board" title="Sleigh Board" description="Sam&apos;s Monday morning: what to do first, and the warehouse status at the reference date" keywords="CrunchCo" owner="" shared="true" public="true" locked="false" resource="" timeCreated="2026-12-11T00:00:00.000Z" createdBy="" category="" bookCover="" scheme="" worklistCount="0" snapTo="true" snapGrid="true" gridRows="12" gridCols="12" canResize="true" canModify="true" showTitleBar="true" titleBarOpacity="1" titleBarColor="#14452F" selectedTitleBarOpacity="1" selectedTitleBarColor="#14452F" titleBarTextColor="#FFFFFF" selectedTitleBarTextColor="#FFFFFF" titleBarFont="" companyName="Sleigh Board | Holiday supply chain command center" companyLogo="" companyStyle="" backgroundColor="#F6F4EE" backgroundImage="" backgroundRepeat="" backgroundSize="" backgroundOpacity="1" widgetBorders="1px solid #E4E0D5" widgetBordersSwitch="edit" widgetBordersColor="#E4E0D5" widgetBordersStyle="solid" widgetBordersWidth="1" widgetBordersToggle="true">
<widget name="MondayToDo" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Sam's Monday to-do: what to do first today, and why" dataSource="MondayToDo.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="0" colSpanL="6" rowSpanL="6" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">MondayToDo</property>
</widget>
<widget name="FrostWatch" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Frost Watch: humidity now and 48 h peak" dataSource="WarehouseHumidity.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="6" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">WarehouseHumidity</property>
</widget>
<widget name="BasketsShip" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Will the baskets ship?: orders due this week" dataSource="BasketsShip.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="9" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">BasketsShip</property>
</widget>
<widget name="NearExpiry" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Near-expiry stock: units expiring in 21 days" dataSource="NearExpiryStockPct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="2" homeColL="6" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">NearExpiryStockPct</property>
</widget>
<widget name="SalesOnTime" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Sales orders on time: shipped as promised" dataSource="SalesOrdersOnTimePct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="2" homeColL="9" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">SalesOrdersOnTimePct</property>
</widget>
<widget name="SupplierOnTime" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Supplier on-time rate: deliveries by the promised date" dataSource="OnTimeDelivery.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="4" homeColL="6" colSpanL="6" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">OnTimeDelivery</property>
</widget>
<widget name="CallList" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Call list: suppliers with late trucks, most urgent first" dataSource="CallList.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="0" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">CallList</property>
</widget>
<widget name="UseOrLose" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Use it or lose it: stock the forecast will not use in time" dataSource="UseOrLose.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="4" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">UseOrLose</property>
</widget>
<widget name="PackFirst" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Pack first: next lot of the products closest to expiry" dataSource="PackFirst.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="8" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">PackFirst</property>
</widget>
<widget name="NaughtyOrNice" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Naughty or Nice: the five least punctual suppliers" dataSource="WorstSuppliers.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="0" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">WorstSuppliers</property>
</widget>
<widget name="FreshByChristmas" type="pivot" subtype="barChart" subtypeClass="" title="Fresh by Christmas: units by days left before expiry" dataSource="FreshByChristmas.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="4" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="#C9A227">
<property name="legendPos">none</property>
<property name="valueLabels">1</property>
</widget>
<widget name="Revenue" type="pivot" subtype="barChart" subtypeClass="" title="Revenue by product: sales order value per basket (USD)" dataSource="RevenueByProduct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="8" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#14452F" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="#14452F">
<property name="legendPos">none</property>
<property name="valueLabels">1</property>
</widget>
</dashboard>
</items>
}

}
