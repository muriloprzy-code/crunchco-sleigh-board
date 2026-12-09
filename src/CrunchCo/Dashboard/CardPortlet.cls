/// IRIS BI portlet that draws a Sleigh Board card (CrunchCo.Dashboard.Card) inside a dashboard widget.
/// The widget names the KPI in its KPI setting; the card is drawn on the server when the dashboard opens, with
/// the same numbers as the KPI. The style below is the Sleigh Board palette (SDD section 9, visual identity).
Class CrunchCo.Dashboard.CardPortlet Extends %DeepSee.Component.Portlet.abstractPortlet [ DependsOn = CrunchCo.Dashboard.Card ]
{

ClassMethod %OnGetPortletName() As %String
{
	quit "Sleigh Board card"
}

ClassMethod %OnGetPortletSettings(Output pInfo As %List, ByRef pSettings) As %Status
{
	kill pInfo
	set pInfo($increment(pInfo)) = $lb("KPI", "", "%String", "KPI", "Name of the KPI the card draws")
	quit $$$OK
}

Method %DrawHTML()
{
	write ##class(CrunchCo.Dashboard.Card).Html($get(..settings("KPI")))
}

/// The widget tells the portlet its size: the card fills it and scrolls when a list is longer.
ClientMethod adjustContentSize(load, width, height) [ Language = javascript ]
{
	var div = this.getEnclosingDiv();
	if (div) { div.style.width = width + 'px'; div.style.height = height + 'px'; div.style.overflow = 'auto'; }
}

/// The card style sheet (for the tests: no external resource).
ClassMethod Style() As %String
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId($classname()_"||Style")
	quit:'$isobject(xdata) ""
	set css = ""
	while 'xdata.Data.AtEnd { set css = css_xdata.Data.ReadLine()_$char(10) }
	quit css
}

XData Style
{
<style type="text/css">
.sb-card{box-sizing:border-box;padding:8px 12px;font:14px/1.35 system-ui,-apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:#1D2B24;background:#FFFFFF}
.sb-card *{box-sizing:border-box}
.sb-tile{height:100%;padding:clamp(2px,0.8vh,8px) 12px;border-left:6px solid #6B7280;display:flex;flex-direction:column;justify-content:center;gap:2px;overflow:hidden}
.sb-tile .row{display:flex;align-items:center;justify-content:space-between;gap:8px}
.sb-tile .value{margin:0;font-size:clamp(18px,3.4vh,28px);font-weight:700;line-height:1.05;font-variant-numeric:tabular-nums}
.sb-tile .detail{margin:0;font-size:clamp(11px,1.6vh,12.5px);color:#5D6B63;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sb-card .badge,.sb-card .pill{display:inline-block;padding:1px 9px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:.5px;white-space:nowrap;background:#EEF0F2;color:#6B7280}
.sb-tile.ok{border-left-color:#2E7D4F}.sb-tile.ok .value{color:#2E7D4F}
.sb-tile.warn{border-left-color:#9A6700}.sb-tile.warn .value{color:#9A6700}
.sb-tile.crit{border-left-color:#B3261E}.sb-tile.crit .value{color:#B3261E}
.sb-tile.none .value{color:#6B7280}
.sb-card .ok .badge,.sb-card .pill.ok{background:#E3F1E8;color:#2E7D4F}
.sb-card .warn .badge,.sb-card .pill.warn{background:#FFF4D6;color:#9A6700}
.sb-card .crit .badge,.sb-card .pill.crit{background:#FCE4E2;color:#B3261E}
.sb-todo .actions{list-style:none;margin:0;padding:0;display:grid;gap:clamp(3px,0.7vh,6px)}
.sb-todo .action{display:grid;grid-template-columns:28px 1fr auto;gap:10px;align-items:center;padding:clamp(3px,0.7vh,6px) 10px;border-radius:10px;background:#F6F4EE;border-left:5px solid #C9A227}
.sb-todo .action.humidity,.sb-todo .action.shortage{border-left-color:#B3261E}
.sb-todo .action.call{border-left-color:#9A6700}
.sb-todo .action.use_or_lose,.sb-todo .action.reorder{border-left-color:#14452F}
.sb-todo strong{font-size:clamp(12.5px,1.8vh,14px)}
.sb-todo .action p{margin:1px 0 0;color:#5D6B63;font-size:clamp(11px,1.6vh,12.5px)}
.sb-todo .rank{width:26px;height:26px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:#14452F;color:#FFFFFF;font-weight:700;font-size:13px}
.sb-todo .tag{font-size:10.5px;text-transform:uppercase;letter-spacing:.6px;color:#5D6B63;white-space:nowrap}
.sb-list table{width:100%;border-collapse:collapse;font-size:clamp(11.5px,1.7vh,13px)}
.sb-list th{white-space:nowrap;text-align:left;font-size:10.5px;text-transform:uppercase;letter-spacing:.5px;color:#5D6B63;font-weight:600;padding:2px 6px 4px;border-bottom:1px solid #E4E0D5;position:sticky;top:0;background:#FFFFFF}
.sb-list td{padding:clamp(1px,0.4vh,3px) 6px;border-bottom:1px solid #E4E0D5;white-space:nowrap}
.sb-list tr:last-child td{border-bottom:0}
.sb-list th+th,.sb-list td+td{padding-left:10px}
.sb-list td.name{width:100%;max-width:0;overflow:hidden;text-overflow:ellipsis}
.sb-list td.lot{color:#5D6B63;font-family:ui-monospace,Consolas,monospace;font-size:12px}
.sb-list .n{text-align:right;font-variant-numeric:tabular-nums}
.sb-bars ul{list-style:none;margin:0;padding:2px 0 0;display:grid;gap:clamp(2px,0.6vh,5px)}
.sb-bars li{display:grid;grid-template-columns:minmax(90px,38%) 1fr 72px;gap:8px;align-items:center;font-size:clamp(11px,1.7vh,12.5px)}
.sb-bars .label{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sb-bars .track{height:clamp(8px,1.4vh,12px);background:#F6F4EE;border-radius:999px;overflow:hidden}
.sb-bars .fill{display:block;height:100%;background:#14452F;border-radius:999px}
.sb-bars .fill.b1{background:#B3261E}.sb-bars .fill.b2{background:#9A6700}.sb-bars .fill.b3{background:#C9A227}.sb-bars .fill.b4{background:#2E7D4F}
.sb-bars .amount{text-align:right;font-variant-numeric:tabular-nums}
</style>
}

}
