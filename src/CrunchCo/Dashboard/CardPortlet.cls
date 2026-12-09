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
.sb-card{box-sizing:border-box;padding:8px 14px;font:14px/1.4 "Segoe UI",system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif;color:#1F2A24;background:#FFFFFF}
.sb-card *{box-sizing:border-box}
.sb-card .num,.sb-tile .value,.sb-list .n,.sb-list .d,.sb-bars .amount,.sb-stack .amount,.sb-stack .pct{font-family:ui-monospace,"Cascadia Mono","Segoe UI Mono",Consolas,monospace;font-variant-numeric:tabular-nums}
.sb-tile{height:100%;padding:clamp(2px,0.8vh,8px) 14px;border-left:4px solid #9AA3A0;display:flex;flex-direction:column;justify-content:center;gap:3px;overflow:hidden}
.sb-tile .row{display:flex;align-items:center;justify-content:space-between;gap:8px}
.sb-tile .value{margin:0;font-size:clamp(18px,3.4vh,28px);font-weight:600;line-height:1.05;color:#1F2A24}
.sb-tile .detail{margin:0;font-size:clamp(11px,1.6vh,12.5px);color:#66736C;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sb-card .badge,.sb-card .pill{display:inline-block;padding:1px 9px;border-radius:999px;border:1px solid #DDE1DF;font-size:10.5px;font-weight:600;letter-spacing:.6px;white-space:nowrap;background:#F3F5F4;color:#66736C}
.sb-tile.ok{border-left-color:#2E7D4F}.sb-tile.warn{border-left-color:#B7791F}.sb-tile.crit{border-left-color:#C0392B}
.sb-tile.ok .value{color:#1F6B42}.sb-tile.warn .value{color:#8A5A12}.sb-tile.crit .value{color:#A93226}
.sb-tile.none .value{color:#66736C}
.sb-card .ok .badge,.sb-card .pill.ok{background:#E8F4EC;border-color:#BFDDC9;color:#1F6B42}
.sb-card .warn .badge,.sb-card .pill.warn{background:#FFF6E0;border-color:#F0D59A;color:#8A5A12}
.sb-card .crit .badge,.sb-card .pill.crit{background:#FDECEA;border-color:#F2C1BB;color:#A93226}
.sb-tile .meter{position:relative;height:clamp(5px,0.9vh,8px);margin:2px 0;background:#EEF1EF;border-radius:999px}
.sb-tile .meter .fill{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:#9AA3A0}
.sb-tile .meter .mark{position:absolute;top:-3px;bottom:-3px;width:2px;margin-left:-1px;background:#1F2A24}
.sb-tile.ok .meter .fill{background:#2E7D4F}.sb-tile.warn .meter .fill{background:#D9A43B}.sb-tile.crit .meter .fill{background:#C0392B}
.sb-todo{padding-top:clamp(4px,1vh,10px)}
.sb-todo .brand{display:flex;align-items:baseline;justify-content:space-between;margin:0 0 clamp(4px,0.8vh,8px);font-size:12px;color:#66736C}
.sb-todo .brand b{font-size:clamp(13px,2vh,16px);color:#1F2A24;letter-spacing:.2px}
.sb-todo .lead{padding:clamp(6px,1.2vh,12px) 14px;margin-bottom:clamp(4px,1vh,10px);border:1px solid #CFE3D6;border-left:4px solid #2E7D4F;border-radius:10px;background:#F4FAF6}
.sb-todo .lead.humidity,.sb-todo .lead.shortage{border-color:#F2C1BB;border-left-color:#C0392B;background:#FEF6F5}
.sb-todo .lead.call{border-color:#F0D59A;border-left-color:#B7791F;background:#FFFAEE}
.sb-todo .kicker{display:flex;align-items:center;gap:8px;margin:0 0 2px;font-size:10.5px;font-weight:700;letter-spacing:.8px;text-transform:uppercase;color:#66736C}
.sb-todo .kicker .tag{margin-left:auto}
.sb-todo .lead strong{display:block;font-size:clamp(15px,2.4vh,19px);line-height:1.25;font-weight:650}
.sb-todo .lead .why{margin:2px 0 0;color:#4A5751;font-size:clamp(11.5px,1.7vh,13px)}
.sb-todo .actions{list-style:none;margin:0;padding:0;display:grid;gap:clamp(2px,0.6vh,6px)}
.sb-todo .action{display:grid;grid-template-columns:24px 1fr auto;gap:10px;align-items:center;padding:clamp(3px,0.7vh,7px) 10px;border:1px solid #ECEFED;border-left:4px solid #D9A43B;border-radius:8px;background:#FFFFFF}
.sb-todo .action.humidity,.sb-todo .action.shortage{border-left-color:#C0392B}
.sb-todo .action.call{border-left-color:#B7791F}
.sb-todo .action.use_or_lose,.sb-todo .action.reorder{border-left-color:#2E7D4F}
.sb-todo .action strong{font-size:clamp(12.5px,1.8vh,14px);font-weight:600}
.sb-todo .action p{margin:1px 0 0;color:#66736C;font-size:clamp(11px,1.6vh,12.5px);display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}
.sb-todo .rank{width:22px;height:22px;flex:none;border-radius:50%;display:flex;align-items:center;justify-content:center;background:#EEF1EF;color:#1F2A24;font-weight:700;font-size:12px;letter-spacing:0}
.sb-todo .lead .rank{background:#1F2A24;color:#FFFFFF}
.sb-todo .tag{font-size:10px;font-weight:600;text-transform:uppercase;letter-spacing:.6px;color:#66736C;white-space:nowrap;padding:1px 8px;border:1px solid #DDE1DF;border-radius:999px;background:#F7F8F7}
.sb-list table{width:100%;border-collapse:collapse;font-size:clamp(11.5px,1.7vh,13px)}
.sb-list th{white-space:nowrap;text-align:left;font-size:10px;text-transform:uppercase;letter-spacing:.7px;color:#66736C;font-weight:600;padding:2px 6px 5px;border-bottom:1px solid #E3E7E5;position:sticky;top:0;background:#FFFFFF}
.sb-list td{padding:clamp(1px,0.45vh,4px) 6px;border-bottom:1px solid #F0F2F1;white-space:nowrap}
.sb-list tr:last-child td{border-bottom:0}
.sb-list th+th,.sb-list td+td{padding-left:10px}
.sb-list td.name{width:100%;max-width:0;overflow:hidden;text-overflow:ellipsis}
.sb-list .n{text-align:right}
.sb-list .d{color:#4A5751}
.sb-bars ul{list-style:none;margin:0;padding:2px 0 0;display:grid;gap:clamp(1px,0.45vh,4px)}
.sb-bars li{display:grid;grid-template-columns:minmax(110px,50%) 1fr 64px;gap:8px;align-items:center;font-size:clamp(11px,1.7vh,12.5px)}
.sb-bars .label{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sb-bars .track{height:clamp(7px,1.2vh,10px);background:#EEF1EF;border-radius:999px;overflow:hidden}
.sb-bars .fill{display:block;height:100%;background:#2E7D4F;border-radius:999px}
.sb-bars .amount{text-align:right}
.sb-stack{padding-top:clamp(6px,1.4vh,14px)}
.sb-stack .stackbar{display:flex;height:clamp(10px,1.8vh,16px);border-radius:999px;overflow:hidden;background:#EEF1EF}
.sb-stack .seg{display:block;height:100%}
.sb-stack .b1{background:#C0392B}.sb-stack .b2{background:#E08A1E}.sb-stack .b3{background:#D9B23B}.sb-stack .b4{background:#2E7D4F}
.sb-stack .legend{list-style:none;margin:clamp(4px,1vh,10px) 0 0;padding:0;display:grid;gap:clamp(1px,0.4vh,4px)}
.sb-stack .legend li{display:grid;grid-template-columns:10px 1fr auto 52px;gap:8px;align-items:center;font-size:clamp(11px,1.7vh,12.5px)}
.sb-stack .dot{width:10px;height:10px;border-radius:3px}
.sb-stack .amount,.sb-stack .pct{text-align:right}
.sb-stack .pct{color:#66736C}
.sb-stack .total{margin:clamp(2px,0.8vh,8px) 0 0;font-size:11px;color:#66736C}
</style>
}

}
