/// F4.5 to F4.9 and F5.8: the Sleigh Board dashboard, kept in code. Compiling this class imports it into the IRIS BI
/// folder "Sleigh Board". One screen, twelve widgets, the most urgent first: Sam's Monday to-do on the left; the
/// status tiles (humidity, baskets of the week, stock near expiry, sales and suppliers on time) on the right; then the
/// call list, use it or lose it, the pack list, Naughty or Nice and two bar charts. Every widget is an IRIS BI
/// portlet (CrunchCo.Dashboard.CardPortlet) that draws its widget's
/// KPI as a readable card, with the status written out. Palette: light gray background, white title bars and
/// white cards; green OK, amber WARNING, red CRITICAL, always next to the status text.
Class CrunchCo.Dashboard.SleighBoard Extends %DeepSee.UserLibrary.Container [ DependsOn = (CrunchCo.Dashboard.CardPortlet, CrunchCo.Monday.ToDoKPI, CrunchCo.Monday.BasketsKPI, CrunchCo.Monday.CallListKPI, CrunchCo.Monday.UseOrLoseKPI, CrunchCo.Dashboard.NearExpiryKPI, CrunchCo.Dashboard.SalesOnTimeKPI, CrunchCo.Dashboard.PackFirstKPI, CrunchCo.Dashboard.FreshByChristmasKPI, CrunchCo.Dashboard.RevenueKPI) ]
{

/// Web application with IRIS BI enabled that serves the dashboard (created by CrunchCo.Installer).
Parameter WEBAPP = "/csp/sleighboard";

Parameter DASHBOARD = "Sleigh Board/Sleigh Board.dashboard";

/// Viewer options: EMBED=1 shows the dashboard without the portal header, NOMODIFY=1 and RESIZE=0 keep it read
/// only and fixed, WORKLISTS=0 hides the side panels.
Parameter VIEWEROPTIONS = "&EMBED=1&NOMODIFY=1&RESIZE=0&WORKLISTS=0";

/// Path of the dashboard viewer, e.g. for http://localhost:52773 + ViewerPath().
ClassMethod ViewerPath(dashboard As %String = {..#DASHBOARD}) As %String
{
	quit ..#WEBAPP_"/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD="_$zconvert(dashboard, "O", "URL")_..#VIEWEROPTIONS
}

/// Short link to the Sleigh Board: a static page of the web application that forwards to the web page
/// (CrunchCo.Board.Home), which links to this dashboard. IRIS serves no page at the bare application root, so the
/// short link names index.html.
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

/// The short link page: plain HTML, forwards at once to the Sleigh Board page and also offers the link.
ClassMethod HomePage() As %String
{
	set viewer = $zconvert(##class(CrunchCo.Board.Home).Path(), "O", "HTML")
	quit "<!DOCTYPE html>"_$char(10)_"<html lang=""en""><head><meta charset=""utf-8"">"
		_"<meta http-equiv=""refresh"" content=""0; url="_viewer_""">"
		_"<title>Sleigh Board</title></head>"_$char(10)
		_"<body style=""font-family: sans-serif; background: #F3F5F4; color: #1F2A24"">"
		_"<p>Opening the <a href="""_viewer_""">Sleigh Board</a>...</p></body></html>"_$char(10)
}

XData Contents [ XMLNamespace = "http://www.intersystems.com/deepsee/library" ]
{
<items>
<dashboard xmlns="http://www.intersystems.com/deepsee/library" name="Sleigh Board" folderName="Sleigh Board" title="Sleigh Board" description="Sam&apos;s Monday morning: what to do first, and the warehouse status at the reference date" keywords="CrunchCo" owner="" shared="true" public="true" locked="false" resource="" timeCreated="2026-12-11T00:00:00.000Z" createdBy="" category="" bookCover="" scheme="" worklistCount="0" snapTo="true" snapGrid="true" gridRows="12" gridCols="12" canResize="true" canModify="true" showTitleBar="true" titleBarOpacity="1" titleBarColor="#FFFFFF" selectedTitleBarOpacity="1" selectedTitleBarColor="#FFFFFF" titleBarTextColor="#1F2A24" selectedTitleBarTextColor="#1F2A24" titleBarFont="" companyName="Sleigh Board | Holiday supply chain command center" companyLogo="" companyStyle="" backgroundColor="#F3F5F4" backgroundImage="" backgroundRepeat="" backgroundSize="" backgroundOpacity="1" widgetBorders="1px solid #E3E7E5" widgetBordersSwitch="edit" widgetBordersColor="#E3E7E5" widgetBordersStyle="solid" widgetBordersWidth="1" widgetBordersToggle="true">
<widget name="MondayToDo" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Sam's Monday to-do: what to do first today, and why" dataSource="MondayToDo.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="0" colSpanL="6" rowSpanL="6" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">MondayToDo</property>
</widget>
<widget name="FrostWatch" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Frost Watch: humidity now and 48 h peak" dataSource="WarehouseHumidity.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="6" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">WarehouseHumidity</property>
</widget>
<widget name="BasketsShip" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Will the baskets ship?: orders due this week" dataSource="BasketsShip.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="0" homeColL="9" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">BasketsShip</property>
</widget>
<widget name="NearExpiry" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Near-expiry stock: units expiring in 21 days" dataSource="NearExpiryStockPct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="2" homeColL="6" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">NearExpiryStockPct</property>
</widget>
<widget name="SalesOnTime" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Sales orders on time: shipped as promised" dataSource="SalesOrdersOnTimePct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="2" homeColL="9" colSpanL="3" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">SalesOrdersOnTimePct</property>
</widget>
<widget name="SupplierOnTime" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Supplier on-time rate: deliveries by the promised date" dataSource="OnTimeDelivery.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="4" homeColL="6" colSpanL="6" rowSpanL="2" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">OnTimeDelivery</property>
</widget>
<widget name="CallList" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Call list: suppliers with late trucks, most urgent first" dataSource="CallList.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="0" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">CallList</property>
</widget>
<widget name="UseOrLose" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Use it or lose it: stock the forecast will not use in time" dataSource="UseOrLose.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="4" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">UseOrLose</property>
</widget>
<widget name="PackFirst" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Pack first: next lot of the products closest to expiry" dataSource="PackFirst.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="6" homeColL="8" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">PackFirst</property>
</widget>
<widget name="NaughtyOrNice" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Naughty or Nice: the five least punctual suppliers" dataSource="WorstSuppliers.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="0" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="">
<property name="KPI">WorstSuppliers</property>
</widget>
<widget name="FreshByChristmas" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Fresh by Christmas: units by days left before expiry" dataSource="FreshByChristmas.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="4" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="#C9A227">
<property name="KPI">FreshByChristmas</property>
</widget>
<widget name="Revenue" type="portlet" subtype="CrunchCo.Dashboard.CardPortlet" subtypeClass="" title="Revenue by product: sales order value per basket (USD)" dataSource="RevenueByProduct.kpi" dataLink="" drillDownDataSource="" width="200" height="200" sidebarContent="" showSidebar="false" sidebarWidth="" maximized="false" homeRowL="9" homeColL="8" colSpanL="4" rowSpanL="3" showToolbar="true" showToolbarBottomBorder="false" showToolbarOnlyWhenMaximized="false" colorToolbar="#FFFFFF" opacityToolbar="1" backgroundColor="#FFFFFF" opacity="1" theme="" dataColorList="#14452F">
<property name="KPI">RevenueByProduct</property>
</widget>
</dashboard>
</items>
}

}
