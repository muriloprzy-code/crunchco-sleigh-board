/// F4: the Sleigh Board, the one screen Sam uses: the Monday brief, KPI tiles, ranked actions, suppliers, stock,
/// humidity and sales on tabs, in a light or dark theme. Plain HTML, CSS and JavaScript, with no build step and no
/// external request (decisions 2026-12-09 and 2026-12-10, SDD section 10); the data comes from CrunchCo.Board.Data
/// in the same web application, so the IRIS login protects both. Served at
/// /csp/sleighboard/CrunchCo.Board.Home.cls; /csp/sleighboard/index.html opens it.
Class CrunchCo.Board.Home Extends %CSP.Page
{

Parameter CHARSET = "UTF-8";

Parameter CONTENTTYPE = "text/html";

/// Web application of the page and its data (created by CrunchCo.Installer, password login).
Parameter WEBAPP = "/csp/sleighboard";

/// Path of the page, e.g. for http://localhost:52773 + Path().
ClassMethod Path() As %String
{
	quit ..#WEBAPP_"/CrunchCo.Board.Home.cls"
}

/// Short link to the Sleigh Board: a static page of the web application that forwards to this page. IRIS serves
/// no page at the bare application root, so the short link names index.html.
ClassMethod HomePath() As %String
{
	quit ..#WEBAPP_"/index.html"
}

/// Folder of the static files of the web application (only index.html), under the csp folder of the instance.
ClassMethod HomeDir() As %String
{
	quit ##class(%File).NormalizeDirectory(##class(%File).SubDirectoryName($system.Util.InstallDirectory()_"csp", "sleighboard"))
}

/// The short link page: plain HTML, forwards at once to the Sleigh Board page and also offers the link.
ClassMethod HomePage() As %String
{
	set page = $zconvert(..Path(), "O", "HTML")
	quit "<!DOCTYPE html>"_$char(10)_"<html lang=""en""><head><meta charset=""utf-8"">"
		_"<meta http-equiv=""refresh"" content=""0; url="_page_""">"
		_"<title>Sleigh Board</title></head>"_$char(10)
		_"<body style=""font-family: sans-serif; background: #F4F6F5; color: #1F2A24"">"
		_"<p>Opening the <a href="""_page_""">Sleigh Board</a>...</p></body></html>"_$char(10)
}

ClassMethod OnPreHTTP() As %Boolean [ ServerOnly = 1 ]
{
	do %response.SetHeader("Cache-Control", "no-cache")
	quit 1
}

ClassMethod OnPage() As %Status [ ServerOnly = 1 ]
{
	write ..Html()
	quit $$$OK
}

/// The page: XData Page with the style (XData Style), the script (XData Script) and the logo (XData Logo) put in place.
ClassMethod Html() As %String
{
	set page = $replace($replace(..XData("Page"), "@@CSS@@", ..XData("Style")), "@@JS@@", ..XData("Script"))
	quit $replace(page, "@@LOGO@@", $translate(..XData("Logo"), $char(10)))
}

/// One XData block as text. Every line is stored indented by one tab, so no line of the style or the script can
/// close the block; the tab is removed here.
ClassMethod XData(name As %String) As %String
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId(..%ClassName(1)_"||"_name)
	quit:'$isobject(xdata) ""
	set text = ""
	do xdata.Data.Rewind()
	while 'xdata.Data.AtEnd {
		set line = xdata.Data.ReadLine()
		set:$extract(line)=$char(9) line = $extract(line, 2, *)
		set text = text_$select(text = "": "", 1: $char(10))_line
	}
	quit text
}

/// The logo, 192 x 192 PNG with 256 colors in base64 (web/brand/sleigh-board-logo-192.png, made from
/// web/brand/sleigh-board-logo.jpeg), shown at 88 x 88 (56 on phones) and as the tab icon. Inside the page, so the page
/// still makes no request of its own for files.
XData Logo [ MimeType = text/plain ]
{
	iVBORw0KGgoAAAANSUhEUgAAAMAAAADACAMAAABlApw1AAADAFBMVEWbop5nmZbbnFxdYCjaZFumZVmeml7ZopWlZCcuX11YZWFiLyGj1a7aaiff0J4lXipf
	oVvh6uwtLyBc0GIjks7ilSTfJB1kq9wwnWYnnzVuz5OekTCl2dYjZJVupZKuIxYs1F5QdZ7W4eF1q92qyuTBvdNelzRLpHg5km3m6vFZoIUAbQDSzWh///+n
	rsx/f/9//3/r7PMzgrub0Wu31MkAXV0kOU2Uya4AAP+Or6dVqqp3x+E3cmOfyO2bMkqMt+AAf/+JuuRVVapzxJbXOkcA//+0d4mlxrxMYWRVVVUAVaoAqlW8
	YmOhwzhjfnp/AABVqlVhw4gA/wCtU1ihoaXIdpKZu7IrxD7/f39ZkX//AP9rO0THw7/0+PsAAAACSDADVjXR5/vNAQoCOSkGZ0WvAQeSAgYIdUu21/cEZTbw
	Ag0CJy/p6vEEW0HrhhJzAQMDhzT+/v4Lh0n9+9AEdzQPRm3N2u4CZqvleg74qCmny+/8tzOXxO/SaAwDJBzqiCb0lhkSV4oOlkiHuekJNlbvly1rqOT8x0kO
	pkn99rGGtqgJPGIElTMBGSzxNSvLyNnZdBBRAgIDGRfzKSWyRwbIWAcEK0f76I9xqN3qJxgVU3f91FTxGBYBCBGMKQMHdbn56az1RjL72Wvz183359WVNAUD
	Nhopt03943NupdW0uM8HpDfO1tZ5s+dBlnL0uE+pOgRnmsyRt9Wux8+3VQvQFRUAW6VWl879wzuQFw4nqEvrt63a8vu94fz02I3vpkmvFhTh3ecoZpNBinL0
	yG4JhcdvFwROGAQPtU0DSoqIqs7zWEpuppN2JgZdoeJ+uKbO5Nn+85exKSz4ZU8ERR3LNja108uNuKuQKClRhrJSisU1h2gvxVPuysd/f3/UuLDUlpDwxrXr
	lo8rhks2BALwt22Txq80FQdJh3G3NTUmdlXQJyn6dE1Nl3X2VTUrZi/2hnGRRQ8uWC8DfMHRlixOdJSsqHQNRlGTODIll1Nvd4zFSgbYJBrvpZYvda6URS08
	UiglAAABAHRSTlP+/v/////////4/v///////yr9/////vLp/////P9q////7qpe//+ctFiKAv8C+wICnv//NAL7TgFcA/+ymv9uAo4Da/8B/zSYAwMDcP9n
	AgOFAYeA/zz/An4B/0D/AP7+/v7+/v7+/v7///7+/v///wb+/////v////7//v/+/////v7+//7//v9Z///+/v7///7//////83////+////////////////
	/v7//v6q///+//7////9///+//7//////v+q///+//////////9a///////////////9//8C//////////////79////////////////////////////OHBZ
	JgAAOAtJREFUeNrVnQdcVFfa/6fC0IuCBUtMb2+ySXaT7e3dfXv793qZGWAGhhkGR9oMMIAKGUgQBimzCCJNBcQFKQJiAPOixrZrLzGuJWosscbsmhjN/3nO
	uffOnZk7gMl+9v38nxg6w+97nuec85x6JfH/n5tk+h+xWL7zb9976aW/sLCXvvf3f7BYvjWA5Q//9h9bwEDxzQEs33mJeuC7by168bnnnnv+t9/Y/n3G9vzz
	8P+///tzLy5657vUA9/7juUbAVj+Ed9EvfXc83NXrFixbApLfnxLmt6Sk5KDnn9xURSq/57lsQEsL6H6Rc+v8LBlj2PJ35TOTYlvnycML1keC4DI/2u3+tLS
	UgoggvEtCjktLc39kZdRL1B7/h2LXy+IAnwH5c8lqkvRQHKmwaCZytTw75tboqjBN9JYiLmLQP4fZghg4eSjfVC6InNq6VNAfUMqL4q0JB7BMhMAKP63qPwP
	UL3m29u3doeG+GHu02JO8AF4Kd7yIid/mUjZ0y8ZiP35QTjJ0SHUojk/YCwFvWiJ/940AOCjqLlU/gdL3aJ9LSmJfQf1789FwIqVq8JutrRUVFdXx8Y2Ni4O
	MXII4IQonzCSeOt/iy3+ZVOJ92pK6E+mfTsCVr3y0yM3WypQPmexJ9EPRhJIc9/xJvAAgAj7T0T+E6UGP/KTDGKtIYrnPZGW5t8pU8o3Rihlsk9vgvj6RlRe
	0YKGMIejjZwToC7/wR/AH+Itz9HiX+pd/EkGw9QNOtWdpiH/pogq/4VvjAiQjctutlQ3Nqay1ggM+/btw3g6aeScABXBIg5g4fRzxc/rT7pmmK5D4gwjib5L
	E+kq/Os3qgMuXZKFtVTU8/JZiIojnx7Z11JxnTrBh0Diq3+Ft3zDQSbJMDMAzZVrblfMKHq4mivD6IHiF4pPSEjAdxUKBSKEiBJIBPpJ8ylSe5O0zGmNZkb6
	gxit0BvT9mms/AgFyPcq/gTOwAv7bn/KEhgJgaAm8wD/GP/XVL/aR7+mnzl9oz95agIa+kndEo0fArXGf/F/GnbzZkt9Y6Nn6SfodDpKkFpx+/YRRcVJo5H6
	YJG7P5Dw/e9bovqTNPsZaSgTymQjgGZqF9CWVAxArQ5KEyUoKDBG97ageLHC1+n0LEKj4jaE0UmuMXoLEwYhwB9o/8XpF7T4mmvdDFg25pfJUvyCZqpKnJYm
	7oATTHeaj3pjQZBEEjwaCEG+z61aaDq9HhGQ6sjtIxhFRhJFc/nGVMKmz1CBIfNc4anfoDGA6Gv7tfDXTx9fhs7QJJ2Q+lZozTQA6jQogyve+oOCpQwxE/zf
	duaCQqGgMSMESE/nCWg9MGJrmvxbCztCkLAO+GvM+j3aHxR2+prmCmO6do3ZH7RdmmzYz9xIOsgwvjFkMEzjALXExwPGIMbX2hS6CR0xUgPA9OlVHME+cEF1
	NBJAEP2AdYGEDaBtmPpr1J6ZWjKIhWJnTjBapj8tySBlwBnaK14xhHkR6ej8ANDqG5TmVXslJkbMzrQBhNCAAHBIl7APMyQEgCA6HUUJCMCv459DB2QK9INa
	yf6k40yQRnP6OLzuwaBrhIU54dMlGG4E8RmGCIBo66k2SkTlU6hApeKwmyC9Kp11QSNJKwpIUwRt6a85gO/Ef5eMFNXuCErSnIYX2o9Bn5ykgVBN6u/WJPUz
	UP7XvKPnSn/oafgFg2+v4L8DM0Yy/sxkIhQKrL58EFGAVJLckQ4NqsF3iQsQ4D8TB6zQ8C0oEXJCC3KZy9joaI4zadru0xBH/fDF/Qah/NOaK8ePX7smPe32
	zPQ+SFR3M1MYYZAo7wMCYABAFeuC1EbM8jCpgLb0txbWA+gAGK1nuh1ApGmSr0CJM/1XYAxzgknC8NmvSQqS9p02CKLnROi1j49fTt6vlYh2DH4QEvuZqY26
	4X66Xk8JOBdggld9HfszzgWkDjy3bJmPA6C/26/V9kNJHdyfJGWuhDLaIA1gaTyqQPJl7cEbN25ImRP7DeJdg+84GRtQZlpDhDMS5QgFSE9wE8RiamoEFzxH
	PfCd+CiYdRA4gCvd48wCiA/yaujwfuiHNde8Eork/Tcunzh+UHplWeZMuzdgmtYBHAM0SrvSoSuoErgAfRBNXYANkQQGwYtA/zIfByRJpVhtu68kSbEZOo5d
	8AnmssETwbBs7g1t937JXKn4dJDPVA92e0Fsc2NiTL5NkJcX/iYkHQxd4M6wMYjQBYtAvASy0Oc9HMADGDTQa0kxjz9BXk6y3wSN6DVoWt2TTknSE6YTN/bf
	OKi9PNMpLahSV5gd2Tt2mEzZO7JN1Bjyz8S2QEICk+lsSLqgGlOCENIfQ0JhkUAVxvk1kvCiCf8WNKUHL18JPsiAI6TdpBOAurwgWTBpBtH/8YmDH5++LP3Y
	/8ScYKrwtFR6oq8PdGd7mMnDvJwgqaqqusjHEL6vPkZ6M6jG35GQCFqWrGYB0oQImuT9GD3Q+mi1atKNQcsq1UAUcTKX3dj/xReh/Tcy52ZON9N5+ob08nFt
	dkqf9POFQcFd3d2s2h3dLAT6xBcBfsBUqay6yMUQSU4bydhAA2n1SxISQcs0LAAMSa7wkapdANlnP7Y+mm7IKZK0UmTolpxOcssC3V+EHp875dT1srkondGi
	9qCs4uLid4vrit9888svgyX9/ZJKhMiuJBg7fP2A3zUxyosXdW6ABOoCTdLzFqjEFvwznAM0moOQPbAA0GtpSe1Ngmz4miYJkomDWnTJfgPvAZyDjpT66v6C
	fQfFDumfKbtL+n7Wu8UoPgvsXfiwbtWqOqiLq4xfShBiB+cHIQLBID74PxfZSpDgdoEa2yFJ/FvCCNJopCf4BkQTdBxbT6zV3czxaxBchlAmCLo3HoBV6564
	Bvviiy/o+8j5oai9ci9ohyKn2t8lBh8TmuK6OuMqtOAvJeCCSjTfCoF0T36ZLgAAF1zFdij5HQBYBIVocAMI6sCJ4+AB6KA0GlIToFWFfBTefuyhftky9/rB
	tm3b8N1cVnu/BEOmro5of9fbqH7wweq1YKuCJVD83SII6Ifs7q5gnQAgIbaCZNUvAsBvAUDDA6S5azAEfL8U04ekUOYyc6KfOZGcdFor9Sx99wICsW1zZ4WG
	PunWjkUtppxqx7I31hUHBX9+6tSHQx9u6eyDhlXUDabsyiWLhQCNFdGkEkA/MBfEkASFG89yAN0QPleg5zJcZqRBzAmoBzgWS/bRz85FfrBx1nzUnt0F2mm4
	v5vFCX632Ff6qjoYkkm6clNSUnJXdm7ZMjT04Ydb9nZRL1Rmmzxq9I5KyUkOgAx3aCWYayEASWIASaelmEiDBw6e0IRiVnfjtLv1cRd/6baNH3zwxPzQBdux
	qlLtoDUri492Vrig1ItRen+2dvv27VowIMjnED7c20Urw5NPengh+xUlC0AHbBQgyCKJgobOIApA5iBOk4+gDmi1zIlMX/2lpRs3fjR/QUruXumSNdjOsK2M
	d7ywlbXuzaDPpSf6tZx0zjwQtvSzCMJA2lG5ROcBcB9qMTRDkr8FORpxAHa8iMMB6IdPXz6RJBI+GzfOWtC3ZCGKzsryFO/RzkC8fCnpSvGR7kYgDACxZWjL
	3r2VbCDtgEjagWbKliwWAlRTgO9K3vEBSPNJX/ZLITU9LdJ2gv6P5mefWpPFmYh0d7ww4tLBaJcF3XTuyr0EAb3QTb2A+kkPsfenCW4AHQFIS36LAKh5AI0o
	ACR4/QzX/LA9FFf+87XvZy1fziO8KyYd1E0pnTOtGwHqQiXXIFGAyq5gIQCpA9ARiAH4EEAtkXafFuhfGsnMx9YH4kf7COSv4cQ/hnRf/ZwX+vZuYREqWQRi
	XV+KAPzeG4DMjYsQeLaeS6FDA4APNn60oDOLAIB2Kv3NIAj1bi1bolNoFtPPEGAWAWsz9QIFeEaKlYDVP4j9gCiAxnNg5pVS8uFfShzw0ayU90H/8ixMbIqD
	Ppd0ZZsYf9p9hHp+6cnQUOah4vbD0R1QoyGQsCYM7eXzCwT4qRsgNsw4FQAZ+xp85At731LigPl716B+o7F4SV+KlguDaeJEzAOhszbOm8V8imtK+26f2a7N
	ze3rJJW5C/U/gwSVkmA3QLWKTE2IA5AFmqCgoGvJhmn0PxG6ZA14oG5V0N6U7XQQK4z67X6kp2zWEgCB/I8+gvrEHGmhdpvWhU6Mo64nK7ueeQYxXlkSywNU
	hBT4A7h16+6tyNBAWOlsUUhuJCdfE5FP9H/w0UdPLHgfALKMxZ0pvJrt26ccqW+eM3vnZ595AsyaBfI3zpvP7KPrei2xN8EJgEDiSMo2R5VdXx6mAHpah71b
	ITWVL5eTWctRWCpMDWSO30j+eJmYfuKAJxYsXLNmefGq9/O1zMxMC+p3rpvDCACenDVrFujfuGk+A0uS1GIrzpBG9RVACHpTWvlMV1dXZZf0p40sQOwxutbh
	A3BLrgoIb6cTxUduVlTgDNnHhMAzfDB5AwfM6lsDVmw8lcLM1PI/++yzdSkCgCdp+QNAqIkHqKhvwTQaqnNfZ9DaaMmOLjRJcCwCwITd9asFogB35XE9rsKb
	sjYyO1lfUX2GYdoDgMDd+36xDQ3yN3TA/M4saELr6rbM1AFMyux1n60bYtwAvH4EqHBb/RHaImSnLIExw5fPVHZ1vSJZcr2RLHroqkMKBCGUxAPI4yYzbDdl
	spZ9UPQXoM6PwtTSPp6AyI+MjNy4DfUjwKks6MPqivtmCtCXs3Vodk6KAIDXX7optK2xnqqvhv/qR9nJImld3aq1wdldrwDAT1mAihChBwQAMUwGrHdCZVec
	H30IQyAESNgXuexjrvgjI//5n994A/7qE08gwBL0gDErf4b6h3Jy5jApQ4JWNPQJon/btk0b5283Bd5uqSfbDBBgH/tLn2Nysjb4mVckki+Dq1MpQDQL8HsP
	gLvySwT6YXWC/mulckSXAACBqam3I7/4mIT/tsi4l11lGRllro6XZz3xxBM/eh9TCGNQ7lSqO4fYGqKdnbMzV9ANkACi+ktLQ9lORFHP7ZGob2MBYFxUbFwb
	BCH0ZTDEEFSCwWNGoxsgiQe4JW9nV3pU6XqlckI/MtrOKFITqiV0oL5t27MvZzBMRllZ2aHJwjgAWA76oRGaqg7PycmZTT7IXbd1SMt4Asz/iBR/6bYF/Dcu
	1JOdHvUV9RfoF0ghFa9a+yZ44M2RagpQIAIAjRC77NB2TnFyd2JEiP7qaNuZCvDamVnbkKA0MpzJoHbIXmud9UQneW3jkimqgHbdunU56zpz50D4dNKvkHSD
	AGyn+reVLhD8xj4kqAcAhQfAqtWrwA+fVKQiwFU/ALju0zY6+lChxFUs9Qbl+fP7UitSq5nQSJxu2CYbb2UBxmrtYTHzpfjadUapf4DcdTk562bnbM0Bw5rS
	OXvnupw+DiD0A6IfegCBjdZ7tkMLoaFYU7zKSCYwVl9vBICEw6vJemuaN0D3eYXsCFSTwxEbyJ67xLPndKkVjQ8ZUyROmERae2sJQVnGmN1pLZp/qhgB6jr9
	AnRuzclPSWG0EEdENoM8boBZH5D4Lz3okVLDqnd9fX01W4u1y7NIXwNWZ1y9elcs1GLd1cQCMkHtBWAYTU39FAD0eiJfrd4QrICmaB/TZgoFP5c+ax+osbug
	BrgOjVnN5qLQRzDdAGXTZ/ITPrO3vs5Wj86cIT6gcvh+bGMpvuwmrwWzCxcCR8+faWunr5qNfeXyYpRfDABrK2J1+v8SFRVM15kIAJ8LGY6kVh9pSYV2is+N
	Fut0je1MW5uMADhra2vGD3V0tHZMmouKiiQL67I+lwQH53qHzbpcttHvdMPQfgxDKUfLAmzfSKZkyuf7jglgjJxP2buzWABjXZZx7dqgKMs//ROszHz3Xxb9
	GCaGvELoZmojpHCKqyOcfoM8Qf8QC2Uf9F6lG812e21MR4PD4ehxFhXZpO9K26FNcoV75m+zIUz6+mbPZqPGgw31r+O6gYObxABMj/CHtm7dc4p82g8jpuXL
	6yjA6ugfkOXt/4kLlJYgdZoXQFhq9aiJaX94Ts2tF98aVEDTarpeHTBvXukH9+xOp93hyMvLsznNRTFSyaGyDKbM1dAsFLASo2Q5aJidjUrzN8+Zk485dEpu
	CjgF7HUughZs2la6qbzUywG5pMbncO7r4gGMxYn/12L5V8u/ksX5v4+PWhSkWeQJoKrAzqPt4cO7am7DhPL8GRNzOyFBFhoaWf6s2Wm12/Kg8EugEgeEN7S6
	ypgMV6uj3V1+Q1vX7RxK6VuXs5XE0ZydOzH77ASorUNYqXO2nuIADpaWb5p7mQsvzk5xADQy9xIAIwF40XuP7nMCAIwY5XlUYhp9GKxG8ZmZmYbI86NMW0XC
	MfiGK+7Ze2ar05wH9ddZa49x5DkaOg5lMIdaHQ4+WVu39XWip+91Gj+zESAfwgr8MoeIW76F78e2RUIHkD97nbAj7GP15+TQz6VugKAo702XT//AA0B9pR3S
	T1Pg1atKDZEP9jF0C/taGscwf2iwxRRZ7c48gBiocQ7bbMOO1g7XuH3A7gznu91Oz4AA/Ts/S4HmEwAWMI8QoE+QTGvn7PxsXc4jr1pCHDDkBli4BjuB4iiv
	nbuWF6KiPD0Q1NbWdnsfNEMTBg4gM/SCrrFlkkRKg8NmttprS5y1zt4BW5HNljfc2ixb39u7vlZG1AzlrMv1HcB8tk6rJZpSmIVQN5b38wAgH7JrQHtd61P+
	W1m3nAKA9wnA3wn27Vpw31yU6cnXPAHU4Q9hMR8AFlP9S5cuzYw8pk8ozCuUTXZ0QO0FD/TanfbamiKIozxHa3hADZjdih5I+Szn9Wxe+o/mzJk9G74G+tYx
	2bT51GI0LM/mc9EUjC+s8+A4mHXU9r2+1dsBzOcIkLUKASyk7bF8nwSSxWKJgjlTTwBNwCBu1NHr7iPAUmIRg3pdobWmt1dlcwwjgGysw+Z0Wq1FeTaZsqa3
	prbWab5E40cQPik7Z8/eOZvJx9B5nbQsW3OYFNS/UOuekpgN7llHBdO2M4c3rRfAKuN/9TiZhG+eNO3wAogYJOl27F0DKX+Ywlq67KpeH1ZUOwAINU6bzWx2
	dThizHZrkRO+AvLtVrPtPPlrJuL07QsWLPjRAuZHCDAHoNZhNtqHofOI6duDABg7771HfiWfLX8f28p3IThtQAASX3jhtSgLxv1rlvjXXnvhhRcsT+7I9gIw
	3L0+OBh7+C7rgGW49qXSKUd7zBA2D3qbFtfYnWZrWG3vA+fA+ho7dAvOGGfAiQXHQfWCUJJTLpgNNofZvBPanznM0FYSDVuw6E8xWwBgzyNSBd7jOj1RgOVu
	X8LM2fL3IV9ZteppE/MCiXvmtRfIwtMLMAHvBQAml9+lNXjp0hUrysuXlkf8ShJ4VnavZBysR6aSsxbX0eHq6Oh4ed7S8vLyTfPm/Q+YXECCHyFAPm3/8xkM
	6q3QfIKKPVuYUwhwinqAy7ZF9Q+5W4HlHMCbr5lMr71g4Zb0yepsd7Z7ROax3ZIGUHnpLLQ3cAz5Bsmiy2LmbaJWHhGAA5uyjDcQAG3etlnzYXplDgIsgOgG
	AGg+sd1cAK0PKN/LPEIALFw2gjBXE4sfQV3K5gFWSVD0a2ThGHcp0FlHLwCh/qUrykNx+BUeCvpn4YtlMGNx8zaxestvuTpaW1sbZAZa2ZeWz5s3Nydfi/p3
	pjDYumDzSZsdfLunn3kfALL6PAAY7aOtXvJzhJtZutewAMZVwQwu2ezIpssF3XTe1z2t4qmfOiB01rNU8NJtZYcOHXKVySI4/UvLDTLM6hw8ABDMXZeixZ5r
	pzZ7HQEg5becNp97srXL9yzfk4Ub11LeE6QPnTluBGiHPOdoMJdb+D5Zjg3q3kEX9LO7u8nqB0x2PSkCkJnJOWDFG/M4udsw3jsOBXAAIDciwDE8nDfs4AGW
	ggeyScO/k0s7+0i7yeRi6CzXZu/huoGUFKFKbecjUI6W88h7cNRHAEgmsepLU6XQurqeqfwBD8BHEKsfZyHKZ/EA8zBcWjtYAFLehrjhPLRbmbwLVuRkrwTd
	62aTHnXr60wnbXb2vrt8z56FTB+uXe7RultRQbfR19nZ2ZfrO7Tb6waoC9qR/Qyd560kM3Vd2ZJ/8QFgi5+sAZR/tIkt7qXzWhvAEGBpOSs3kwDY8uQUAH8t
	+VG2ZOHChdBuSveQhP7Uu3v2wDsAWL5cyvQvOSWV0kzovZlOhZFUiOZyfzIGd7HKwV7BucY/LfIAcLc/y6ABLS8tnbeJDw8H6Hc0IABnmfI8G1ie3MACGOYF
	hJc1N7vGJBJmy/uPXl/Sx3RJ9/bBnhFTttZj1JmiTZkSQLC4QFIhAoDjGaPkGVY+6K8MKkhcxLdCbCuKDliGerZFQrLuBsh8GStsg4cH5HklSAAAmHer1QHN
	THv4JegsJlvHTCRV8DdWhjVVNhsVWUF7jzUBwBoWoKCgIKjySZyrfgb+Dy5IVHsC7L/8MTogc8X8yzhRFnp5Fie2PFNGAGTEA6SaGCLkeUUlJSU21Qa01QWy
	soxLNvhCSWFhSc+ltu3Yamu1ZNHD5L0kjPbee+TNe/ieCn7PF0a7hAcoBgCjcXUQbDOqlHwpiQZ/JKbxAxpMRW9Aq0sCiJvlMAVEsGINmgAEcPRsOHp0A7WC
	1dEwNANTFZDPZRntRD6H0O0u0RQxQxCumLWUIkVkYW0hl4wCQAHOpRSsBuEwPbG6APca8Cs0CAA7jA+iB+YyowoTU3msQqlPj+bkBuBIeNixoQAQiGmOboDM
	DpJq1Qb45aMBh9rHQfo4hzB+KWUam37RVZjLEQAjawX0I3ZWIpnf7iQ5fpoCVKReYJSwnKNP/4RdMjsahwB5wxHcOAdMQwDMqqMGzdG7jrJLoPsS0071w39n
	/YolX5lZI2QiuRwF+BMPwJpwWoXLhEgO11aRqjg4CMsDuvSQeWyNfZY0+sNyQznb5gDAPZBvtcbAL29QNbhQ93mGkRXSICqU8YK96/LM9XO5HGlF/QEkJ7lb
	UZqEyqpTU2PJkqbeDQAtfp7NIdfw+gHACum01bkBoule6yTqDgsMcELhtwNGYUkb2Q0q3grxAG1Hbnt/O3TW3I2zQj1yOZSb9acCemaIk2/kZuaSPLoxaHJk
	jdwWTf0uDiCCbfQ15TzA0TirHQ1rRdFkD5a82T6A8Q+rCtZCcIfJHdcm2ihpvT2wr75x1EP+wbk03d1ImpLjawQAPiem05Le8fEAJkEK/jSRPp0DuGUjAHEA
	wNWBo6owmKmrqY0+uiHa3IMAsnDajp47qzIXFgZq6R4Bth7kEkthuwFWbmCjeymG6i+F6TqcsSsv5eflSC4nCsAvMQkdsHSFigfQpc8rp5mCIQb0l9jiNLx+
	w1HVZHPzZIkdWqpo+zgAFF5iZGYEsN+xQyUIhLm4XG9jAbgAqqivj40VuGA7iKfjjU1k0r1vJgDJngDlm8KoeLLz/RYAELn3oNcqssWpOQCDJm4sI/xSz2SP
	qmD1BnsJeiDG1A41wFw4jpW4MDw7Jbu73aTl9hezNdokADhSrzi/T+iC+eWoH4Z4oaGbSrXsvBzJ5erW+A2hZM8IKi+Xw679dLJpvKoqopzVG0d6rXscgEEt
	d2SMQ6AUloxfCi644+yBjwpheujS+KV2BvWXdG83uVwZsKZDNiGgdvYfAJD9oExgPaxFXqiv512gLUXxQBDKHCzH8ZQ7l/MPAHvKvABK5fQAGp7iimYFa+KK
	sNEv0bD6Dep7Y5NmLGkzzAnJVL1Y6iV2JWl1lBhB41oTzv1mlHW0m1zNY2XtXEKRTToGQNhREVt/Htaj2bUYbIDKIfzLcSio3bYJZ635eTlj8Rr1tAC0CkAM
	qVJxoy85hxaSyZ7KkiOAteQuUY+f28ZIoBQWtjOBMT3jPePYezlrlAHKrwfgq9azTM+9SxkZLpiOb3VYa8LKXN1QB2g/RsJpOyyl15/BNTF4y0UQaI9cCsrn
	AsZ8Oi83QwC+DgOBPJU7CJi+mzvUJ4eZaauzSG6gRGq5ebIEI6jQet5UA+U9TmCgAtfWWkk/lh2jT9fXTIL+vGF7bW/vZMdkfm5+Ng+wPbCerKVW1FfwLpBC
	8DPbIXQicRwCE9dLSCYxLYDGE2CpAKCKphIGzV0z9FpOs1zDAkTYx8ehsTfLMIJYXxAE0g1DDQgn519GehqgA6wNk9XYGiahEUIP5OYSD1TAOlj9DhO0Q7wL
	5pdvWoHtv5RMdcBuz4U+AOoZAbBHSfH4ylF2vuioE+ax7ByARr2hxj5ZaC20Qn8baC/0tvHw987SAzwjOGqrVVTW2PJ6tNr2jIyD+fnoh+2KRtBfHxgIDqhu
	PEK77NDyFUuh/Z9P9G/jUqE/sQDkAFdiRH+/2qsjcwPMm/fsvHnzEGBwYmJi8ciuXVUFkD8fPapWHyW9rhVSN+ISdUF0TdhkidV+nlENmHnhYWGk/GWBKdr3
	eukZqprhGJtddrbWVhR+cLKhLKMjND8fyv+Zr74C/fVwCprYGUKgxZHgNinKX7EUlz4W8h0xBYCFR1gLlhb4AZj37LNxcc9GBoSOhre3Q2FltDeHh0skkcF3
	IaMeqAWzqzbQE/fqDQUhvQM944GQ9/D6w47EptKPFsf+6r8pcJpVl54eA6sKgbKwopLJoqK8jgzXJHggJUUxCASDClgWJqZgSMMqhelAbAhB/1zPVOhPLEBi
	MGMK8uoHuEw04tk4mPDPEHTsGZyFSyJVtTCRXkuyf3K0DQia1gcyzFm7OYwNf9wSVgsuMJfIZDcb2f1h+hFbkVlmNxfZrDAj31FW1hCan/JeIOj/6qvBC0xb
	vdsF0LTOxckNIFg6l8y/Yyq0nKZCHEBiEFcN1BpPANDvyPDNHXmI5nBZWK2qgDuOB2Oy3U01stEwu9VqpQQ1ugT9AGmZYEjGBIa1NCZMDOrSa1ozmseLSqww
	j90aHhMWI1uZknsM9X9VX3F7H1nUrm4MJMNjOKNDauEyKen9IBVaw67wZaX5XL3iAQALkhHPvuwWjfOeZS4Xmf4UWPOl4MQNG8grHd2w+pMDB5p6x3sAwErC
	yLl+pMlJWeywZAB9w83B2AeLF8NaWoMtzGyb7E5Rwpy8tT8l93rCIFhjY0Ija2fZ8T2zYL5UellLU/E+WCT2AlB7APxeABAB07VkAhd0k3k4NDKd1YEg7mgK
	CNqADDDODDmwe3dTUwwhAC8AhZOQmM2F1kDmXG1hYc+nCYMPSsjIzSwLlASEPYCKdC8/N+WVvwkkdi7wHLGzXgNLknlAKgQApB9zA6hFPYBNYySnHGaAHD09
	MADrIVMR1FpdzW6GSDWO5AtC1u8GgppJK0sQBpUBARAmjAl0YqPUUh17qQMW1+ywFhJmD4MfK9m7EjqEFH7uZDsxr/ExyTsgk+AA6tak+dyB4wVwDWabUa/D
	xpaY2UzyN5j8yUMM+Nfh4hzRLrkLkzTR68EFA+OTdqIfLoZIrYXlD/LJOJzldGJlCNMnXMAtRq6Wwa96YX3EGbB5cz6bWkOX7E5TfUb4HEAWm8v5XOcgCCF0
	wBsdMFk7nAd1DQZasKRUUzMwUAvr2RTFZqO+6CjLYOu1JLhgNQDcMbsKsYdwWh9As7PYTJ0B3cPZr52FVnBCeroKA5CR3b6t2HcMjsz/VCnJzf/R5pVg+Wge
	wwX3hxhCSwQA6mkAPm6FeYfhPPjbvSM0mWZtpKmmlmCUgCcQwcUhhAYf2HXA6rhUS/o454A+QbeejSarDJrXMCcCVFXdcWA1mohtOXIh8OHtIxVwGFLxN5K9
	m99eKbR8oeXm5kPeByt8HEDxGt8bNTwBIhtw2sFqrdF7G6FYP2AnjkAG2GDAMoQrB0rG7NjBoa3f1TRgBdFO/KSNkeHOikIVAIzD/haZjr3r5SEw4E0YvxLI
	9nACaxhZcDJEFEAtUgfecMC0gznsAXeUXee+XkNHKUZqKAPGEvZ3dOvWWNhi2keDUQ67PazQGci0DeBHMbuqdt2xQQWK0/GHUffdboSjALF7UTinVqwiMGRH
	2PLiKQDcHsh8GacdrLV693UCCQn8AUyeoddO3eAAN7AI4SpcbQWCsFhOvyxM1mYKjJEVymTrq6oODEBr1qASHKdV4Cv/CkveXdgitbifnKtYIwag9gGIaAWA
	EnOs8EoH9/0yQoYBqA8ledhecQiBsNxdU1NRkRpLfSA7ULVLrryjAtsFo9IDTmyNm/jySK04hh/+9P3Pl5w6JYWjDrC2sXdvH7Wu/n42lLqkWTMDwHQaABzg
	gCLzYno+YpA7LORz0wkyrLfTSHIjyHp7m2AIt7iWBJOsilp61cWL8G4AaXv0fGGkVgziByF4jK+OnjkTtXenAlD7ALycFwMA1AOxRbHVgyIElAEQmthIGuYQ
	wuH4vk7fhPof2BVV6Wzdvwi2G+pWnuOejr/+JbWCvG40ymcPnk1pdcJk1MsD/IDGkBnggE7LbCeyH8TUDlbXixJwbmiqJQjDww1sdZatT2/CSIKtH6oqPa39
	OK1RpcJZ1WFVuo4cqEWA6+R1YcJ2JgRrsuj6UprwWgrWA4IRGTaj2O2aa+HFF8OcedVXFY3iBBzCiJ1FaG0mBM3KJkoQpsIT8BgmBIAspQ3fgYCiN9UkNOKO
	kgQ9jaBij/Oi5ACmmAMEqVCoSSMGkDnv5R6SOZjDrPC2pmpXS8WgHwKuQkMgFZWgulY2jlRNkGv2hqnwGggEIDXBBq1DXt4BPR2hIgTe2JH+CecBauQMF7Xi
	YqEDio3eAAf5EPLwQGZkq40mPzh/cmBXiLylOsEPgBvBibkSMIyR7bBlsvVNvevDvmYBdKj/ADbPeSXpCansNAG6JT0dj2wZ69wE8CGePZNIpMFB8FV3+a8y
	crmcRhhCHnWA7BnNBII8Ih4wanY13TKoaBAlJPi9fAmqaS/8NE779jSznUJT08D6dPpLBOAOLgXmxeg9b21KXwuLRKtYM67C89Dd/PApXBq0ipCR0690v98a
	rxtBfQGQ4OXWHjIJXTux/lam4dZNvy4YvcAj7BowoxdibJOsE5TKA+n0t/SkDttgUjVvgAdI/Qq/V4WnuCkC7MZdFdztNQSUwBc5PBpBXpe0+ADQ1ZnIAFlP
	ibm2Rk7mD5W4VVwM4DrTruMnXqAqYNINM780jpplu6r07M1AYDEYlLb1/KtAFYaPqX5CsHZtcJvHOJDkWc3BPAEwZK3xuWTGE0DtnheaFxERwS5hyG/WJ4gA
	KGIHmTadYp87jmrMRaT69JABXdkfd9GEigCQwUXJCP/b2Don6NayBKA/OpwVf8iFI8AGuhk1IyN4LRtjsEK8RuMfIIlbIzO498mxSzCZigoRgOtwzIJpD2Ta
	B7nZO4gjcAIgmEvGCEGzUk9aGqzDJZiJC6rAV/iK+rW8BZNhLGpvcPSQQSCm7DgpLCcEuLr3J40/gN9zAFwQuRHQlDfhxIdPANGDCee/Zj9l0wsnqf/m8WaC
	IMO7gRDgDk6pmlVuAGybaRUgJgH5sKETJlBttAUheVYDNMxlrXfV3ockpwPgt9qwFnmk2kP6YCwp9MV4tIZeYXdBwWd5A+w4dJKGsmyE9AIDThgVmO+46zCp
	HRdZ+dHhEO0wkAX1ZudAzfqm9b0DcDBhGAkyOgJ8jqhODSBC8GmFB8CZNuIBha6tTa8IJOEUqOPjqIl1Qkk4QRiTYyZXQwZrTTrek2Sui1aBtSHgrjHc8lJk
	rRlJZ9dUdtUgwbArw+WQq/1f9+kNoBZsF3IDKFrc6iEHPs8chg9gwqSt7RyRrmCUExdMCndlptbDxlHIxYs1ZKiT7u7TaS9Awx9+ZhLk28y98Mv86K9qvdU2
	POwAgDi1ZhoPvOMBoPEBCLiZ6o78M4rbzLHBwMGJc1gHZPrBtmMKJhBmp5U6jmDETpxgNVMnHAoIqcGxzkA6P8Qg3VgVFv/aAJiqwDTDRkaxOh4ACqII3OIq
	c9yb1gMCAFEXRB5p5AFg/3obo4hloLyV7YxSr1Mw16E+twfe1wl65vVO4gMr2x65ZAMwXLuTLrj4DgyrQLQEogyzDOeE+xuQKGE4jpghPWl15d3zFj8dgA+B
	ACBhQjmKdwm2jYLY0XYSP+CK9rMndZ7DHRpHMDPUnFHWXHZoTGZ/sCvdfWsc/hCGj6useRKL/4Eugf+GfmKwZTG+RwBHqy3GQ/8VSZCAYEqAZWIACYfPMuCF
	dqzIo+2LE/CY36hytN10wTvPrsUg4hBcZa6er9n71nTk8kd91drogEPwZdBfOMFfqgg2WN2S14TLOpCmw4ivxCnUDzdzaaf0gJvgOHOZBfj4UzcAdF3nTiqh
	1x8Ng491x84w7e2BIyPK0bM6DwKaZ9MJrvEx6NVch1yTyvV6dy2VBwDVpC0Glp5giOMOrYnq6zF5tfAztSSDtZlVwi4AL1xL8tMKJXoAwMYn5gtfAEXg13pF
	m2kUlgQenm8/h1cinmtvG4S/LDJsxtkL4gVbeBnLIFOpepua7qsCJmEHKiS+UPxfufWTQ7YV0XFwuKXGTjLKIrPVoxlVSw5KfULIB4DM0cGOBRpEmUIAvH1V
	MQpJwlUZHlQJPAkNx8n7OrGBAjLgyB8YYJ63Z4zkaLhztsN1CN+19hTF5JU8wBG+oHZPVHydGGfD6MGdbEVWq8qjG/Y3JoarnFgA3gWnpcsyaUIkBOAgdLrD
	bVAZZBi9CpzhEZu74AKJhlLh+KSruYxiwJEhG2SuNjtuSEoVzuLAXRGJdx1F7KAKNvLIEz1TCbVYOv0DApDotX2a29DhDaBgLhy7DstC59vOtjMXFHA+aEJ3
	TCE6aCbVucbJMcCazXgPGIRGUQzEyUSCl36IoKsgKqAB0tciEn+cfv58yRQe8ALIFANQBCoSDsOaHmxxOClj7t8/C3F0Tn8YDs0eTvCDgG6A8ylsu0reF+GS
	X80EnWdM0HlEkBx1BGBmBHYP9AsJ1P6mFgUAam8PGCIEALCRY1ShaGtvg2oQyFzV6WH6sD2wvf3cfZ2fESdl0I8sxnMeLAas2U/ouSvXPK52HWyJINLuwqgq
	IE6uTmT3G27we2G1jwd8CACgHusllXQYU4i2s+dHsEm9qoP+OHC0HXj8jJp1Oo857hFYeJ6gvQF3Z5+HfrisQzjtoz4aERwpCQ2VBAQLHeE9vU4BEj0A3Jvw
	Yb7uUzzEzio8Ftjedv5k4Cj0R7CpEYqsXTnSBkfn2hQJCTNioH0ZN8nrpV9XIec0EP0B/OnA5oC7iY8FILy0X0EAkGAQO962QB3EvU4BBQ9X+46e050ZVZ6F
	8aUfAPZKL+F8sft2bM+rgfU0gvgWMwCVj7WSZesMV+S0AGIuIEcpWziAXzHnlUqQDff5QjMER/4u6CZGdIFtI3rl1/4A+BsqBR+y5lX80AaFCdv8yEMuVyvd
	6YmzZmUBfgF+IAIguDk7+GYqN7WiOqlXQOasgyxUqYR/5w/rsGYrE3TT6vcx7/DBmxYE3a76mgv26ORxBlOXrgDvTsAbQJxAc+tIdQJ/kTWk1FB3Eybup8tg
	SJmOKcRh5UhCwp9BP1xUIHRAQANO9xXFmMm033Az42qVe6YRVLIIgFp4+ze8h4kJwZ87SXPfh+1t7aOHde4L6r+VfFLTq78W5j3sctGDB7V2mHwdHoaBf89d
	cYB3/ABo2Ke0yPc1ev/BY21wRn20DUaSCbrHL34f+TQRrYgQABgcMNMH82sh0fJaOL8M9YBpdqi4vljwkB0hgA8Ba/toDAnWzs5BBTBBhQ7U6aaYOxVXLyKf
	OOD6fY8rmjAjstrxDiG53QxjG0czjC/vigL8dx5AnEAtb2mk7Tn/Byfu65XtCv2I3mcxbWr9ouqp/oljnn9XBhPlZjt5fIsKRvgOBwyQbXKRzR5vSf4WLib2
	AlB7DkRVuE6gFxJgQ+R5w/s06hP8aCfzj+l4X1CEZ+b8LJwaN4fdIY+HMJPVOABQiQD8rSTKDZAoDhDRUsF1qW4nKE96C/HTFU9jZISmjw3xnoGLg4O/Viu6
	IJoAOFwcgOd+oSiJJSgtTe0J4D0VQFc6+FRA51UlfEUJM4gZ6T+ZKPzD5GM55Nxy8lgmMy5ywtZTCuCx7VIDt11afpyUJqwWIgCJHgTTaXIH9tSYnHyiXyRd
	45+vU4L6h2EQJw4Q/5wQIJHoj7h16xZ3ETX5pZCW6kHfvOwxzQeRytctDkkUAeCkGuV5MPMLE3V5ZlWi19ZXtebHeOeuBwC80lG5pLu9PfyPcn4YBH4Mq/jW
	BJ7+YbfCsPoTE/0+2eueA/f+5vXAHIXPzl3N/wKAd7wAEiNx4x8MwTsCNIKu437F9Qn9n8WEW3n0ul3GRFGARM4BsFUHAWCSQu679RhvPbZcg+voBRbgghUS
	V8MwrDTEqQVdR/T9YxyCUIGYrJka/Fa00ZgoRsDLkbW6UD82ShE+AEl477Tl+TShC+St0PE1OOjMktzjeU/RIYcXT+i+qVpv7WBNvXfgoW/GRB8EXo0xoIMs
	H+SVwNYj34cO/hhu/v6eVyWQkWVpOM3jLLIVyT3rk9H4ye6REQLgGRUj04UL+aERMqqkBuPkAWdJXutYj01uTPRnoL/MRS6jMeMkiw/AIniAAjw/IckdQxBy
	NsijwGEDcpgp9wHYoIKSGKiF1QjQM3EY7RhrV69eJW+uXj3M2eIRXLjvrWnCnz7JGz5rryDEjlPoeWUZrbZoPwTwhDIXqx8d4PNj6jS4qwQeYWH5cZqGrzNx
	w5BGORzmAXhElUruVaGMRlkDbAvMK6o98AnY7k8KeFvNmfvjAuNaFS58FdnX74afXl3gaXIrTp44MpodMeLyjcFjZRlUvw3WSO7g+UP8RXfI/RifPwD3lSwS
	AuABz9bWIjnfOAhec3VAB2kPBnC76G63/tWiVrBa3jBMll92XwSAAm+7gwR5k+ACp6/6gsTgl2GrYysdl+EmvHA8SI87ESIAg2pbRJ7BYcGbkvDBTsTi8iAN
	nHTZBkTcapQ30OKg+ncXTG2rCyZJW2BvAv2CH2aPcxYUDJiJDw45SlRGYcmDPjkcrYblPwcdUsJdQLWBgosOJEGJiJBGn8EB9iIARJCdFv3hmMfayhxFvlXL
	eBc3ZsJAqSYE5R+Idh9qFAcIaED9Tgyg3at9f8YYXYu7LIqguKx3+C+CkMg/juH+2nDchcjpl3luSO+WqgsS/459Dg08iSlI2s9uWW6HDgNcUNZqU0Uncsro
	u8SXcVeazVlz4CJuJftk9TQmb8B5UAygixc/cZc+Vx7wWUgtWd+HKleoCg4ODgj4Y0D4WDPZHNw8mRdDzw7aYFfngzCfx6NoJUH8c2gs8S+4j4b3kFW6S3B4
	alL2xwChyRw2EhEDA7ibLw6/9EcPk7BGd3XLSLzllcTcg+snZS+Hg42BhYc3w7F719jY5KWe8RJbD27PdjULd8g3j0322GKofNinA2uENWEm7jimYFPja+SW
	HgLwa8uTWm7nYzg9JFxyaazZa+c9LHjB5nB2ltx7W76vwfUAxOjPNnubCw2JxlrJ27HwyUlgIrPXOH9NrcQJ258fyEw+tyhna7Oj4v+KexoWuMB9drnHbKWT
	yeYSodlkcDcMvCS8KRG3QhEzP46xKwNF9O9h9XDWQp9TG+i9s52cL6UOYAEslp9wu67z+6HTMPOz+p4m+sXHsunEc4YrTHbYfv6gVlap9dwXS0/HLrD8+lX3
	E+H+Kv4FsoUZNzNv3nsPtq9yDOxeXOeUf501/BGn3cOczhnJ9wbA24xw++CDGqWE30oN5c4d7c3Nz3+aBBD/UMFX43+yEvbDb968+e3OoS0B8OsDA7gBv4ZU
	WFUNXu80QBVxJtSJm/XhqjBid76mdgc/aUJb31tTU1tr90YTNfgO+cNk+6NKSbZX53rdJgBhkv8Ty6v/Wwhg+b5lzua3N7/99tudcNPz7M+VNU271islZ7tN
	9G7QyrMSZciu9F1EDzWirekAnDSr2n0gRKkMgGuUKtsED8HBZ+RUng2UKJVKOKqCO/127TrQxNp6EYMv76IG37+jUko7N28m+9uFm9pRfX7+K/zDQbnnUr4a
	H/U2MQT48FHOEslZ79PwWrg7fHfVLjj303SAGNEO0uExMtNeToBZAOXYDa9wgMdg35OSOBDyNZYD/KDyy8+XzP5waKiz822vUxJsoL/ABpDgyaCvxj/9Nosw
	NLQ3xc+D5iolQeSpLGSfZDFcdN/NPI6ZKumuSrrZkt3rCv/q6t4Mlki6TZ534MODCDo7N3ufjcBAfzr+h74Pl/0lIYBasNLvnQnkD/QtwWuO9iw/1ZfNfCMz
	9e899T5cekMuG4Lbe8A+F7yW4DlG2uzclWwU8epXQqT/wvJzi8jTcX8e/ws4FJKfohV9qBZ7vwK+TdnyYWfuNE9z87xNxTfEsru2nHq0cOEj+P+U6K3V9BXw
	7u98AsCeU4FW5u2noMb6eT7xTzbnk1s42J7bV8m0j6EzPcbzHrLhcvihKe7c5l4LW03awqP83z3l5/nE5JG5P8EzFdrHeejEjJT7dYZJ6+/lyFv3XSZs9FD9
	r/p7RjfcYvg0Hmvxc7LLV4H2m5nJf2mLGvZf8IwX0N/prd/7KelIkJ/r71CO5983ab+FmWasnuYOEEUIMPQLL/0+z6n/fnzUAu5wUbbfY3aPETJTMZhm9DoC
	/Z1PT/OcerAfQlVmuz93EuL/wCDvZP76i2w29/L+/JtZNpv6rFwJ8f+bqPjve+n3BcAu7mnsDYQMgoQq21u5+/KUKWz6IuCRBZ/xmRupv50QPv/gI9cXAMdp
	Ub/APo3LQ0TUeP+RmZoXhuC5iH5+garH6H8qKp7PH6YGwE45/umntrzNQ+Tnex4S/IsYzXxI49kJ0fO0Jf7nlvgZApCK/vRTQ7+DZIpCCLpzX5TcmZo/nT6W
	7x6dYNM/hPLFit8vAPlpC3hhaM4QgSBZkvi5029tK8VtM0nu4f8tT6H8Vy3xjwUQb0EvRP3sN0NzfjdnCA8LciAeKDMy/z++eTPJDkQN/+Dvhoae+lkUBrXF
	n06/AICAPrNE/eypOUNI8Tve3v4zm+CVfyf4wtDQb0A9Kv+hxb/KKQCwLpBmyxL19M+eAvuNqM0hb8AEn3IfzvnNNzP8az97moiP/4e/skwlcWoAdMMP3Tcl
	/+WM/ZPf/+HU6mcAwEL88uffj//L2s9/+cNXLTP4OcnMX/I/wAMzAPh/fQl7LXll6IMAAAAASUVORK5CYII=
}

XData Page [ MimeType = text/html ]
{
	<!DOCTYPE html>
	<html lang="en">
	<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<title>Sleigh Board</title>
	<link rel="icon" type="image/png" href="data:image/png;base64,@@LOGO@@">
	<script>
	// The theme is set before the page is drawn: the saved choice, else the system setting.
	(function () {
	  var t = null;
	  try { t = localStorage.getItem("sleighboard.theme"); } catch (e) { t = null; }
	  if (t !== "dark" && t !== "light") t = window.matchMedia && matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
	  document.documentElement.setAttribute("data-theme", t);
	})();
	</script>
	<style>
	@@CSS@@
	</style>
	</head>
	<body>
	<header class="top"><div class="wrap">
	<div class="brand">
	<img class="logo" src="data:image/png;base64,@@LOGO@@" width="88" height="88" alt="">
	<div><h1>Sleigh Board</h1><p id="where">Sam's operations desk</p></div>
	</div>
	<div class="meta">
	<span class="chip">Reference date <b id="asof" class="mono">…</b> <span class="tag">Frozen snapshot</span></span>
	<span class="live" id="live"><i></i>Live SCO data</span>
	<a class="btn" href="/crunchco/api/v1/docs" target="_blank" rel="noopener">API docs</a>
	<button class="btn theme" id="theme" type="button" title="Switch to dark mode" aria-label="Switch to dark mode"><svg class="moon" viewBox="0 0 24 24" aria-hidden="true"><path d="M20.5 14.2A8.5 8.5 0 0 1 9.8 3.5a8.5 8.5 0 1 0 10.7 10.7z"/></svg><svg class="sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.2"/><path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.6 1.6M17.1 17.1l1.6 1.6M5.3 18.7l1.6-1.6M17.1 6.9l1.6-1.6"/></svg><span>Dark</span></button>
	<a class="signout" href="?IRISLogout=end">Sign out</a>
	</div>
	</div></header>
	<nav class="tabs" role="tablist"><div class="wrap"></div></nav>
	<main id="app"><div class="wrap loading">Reading the Monday brief from SCO…</div></main>
	<footer><div class="wrap"><span>Sleigh Board · CrunchCo Distribution · InterSystems Supply Chain Orchestrator</span><span>Read only. The numbers come from SCO data, its analytics cubes and the Sleigh Board KPIs.</span></div></footer>
	<div class="toast" id="toast" role="status"></div>
	<script>
	@@JS@@
	</script>
	</body>
	</html>
}

XData Style [ MimeType = text/css ]
{
	:root{color-scheme:light;--bg:#F4F6F5;--card:#FFFFFF;--line:#E3E7E5;--soft:#F0F3F1;--rowline:#EEF1EF;--hoverline:#C9D1CD;--hoverbg:#FAFBFA;--ink:#1F2A24;--muted:#66736C;--faint:#84918A;--pine2:#1F6B42;--tab:#14452F;--primary:#14452F;--primaryhover:#0F3A27;--primaryink:#FFFFFF;--series:#1F6B42;--seriesstrong:#14452F;--ok:#2E7D4F;--okbg:#E8F4EC;--okline:#BFDDC9;--warn:#B7791F;--warnink:#8A5A12;--warnbg:#FFF6E0;--warnline:#F0D59A;--crit:#C0392B;--critink:#A93226;--critbg:#FDECEA;--critline:#F2C1BB;--gold:#D9B23B;--c1:#BF3C2D;--c2:#E77707;--c3:#CDB71E;--c4:#2A7C4C;--brieftop:#F6FBF8;--briefline:#CFE3D6;--tipbg:#1F2A24;--tipink:#FFFFFF;--arrow:url("data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' width='10' height='6'%3E%3Cpath d='M0 0l5 6 5-6z' fill='%2366736C'/%3E%3C/svg%3E");--mono:ui-monospace,"Cascadia Mono","Segoe UI Mono",Consolas,monospace;--radius:14px;--shadow:0 1px 2px rgba(20,40,30,.04),0 4px 16px rgba(20,40,30,.05)}
	:root[data-theme=dark]{color-scheme:dark;--bg:#0F1F18;--card:#16291F;--line:#2A4636;--soft:#1D3427;--rowline:#223A2D;--hoverline:#3A5C48;--hoverbg:#1B3125;--ink:#F2EFE6;--muted:#A9B9AE;--faint:#7C9285;--pine2:#7FD8A6;--tab:#9BE3BC;--primary:#2E7D4F;--primaryhover:#276E46;--primaryink:#FFFFFF;--series:#5FC491;--seriesstrong:#9BE3BC;--ok:#3DB97A;--okbg:#173B2A;--okline:#2B6047;--warn:#D9A53A;--warnink:#F2C66D;--warnbg:#3A2F14;--warnline:#6B5522;--crit:#F06A60;--critink:#FF9C94;--critbg:#40201D;--critline:#7D3A33;--gold:#D9AE3A;--c1:#F46B63;--c2:#AC5F1D;--c3:#BA9A0D;--c4:#30A576;--brieftop:#1A3326;--briefline:#2E5240;--tipbg:#F2EFE6;--tipink:#0F1F18;--arrow:url("data:image/svg+xml,%3Csvg xmlns='http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg' width='10' height='6'%3E%3Cpath d='M0 0l5 6 5-6z' fill='%23A9B9AE'/%3E%3C/svg%3E");--shadow:0 1px 2px rgba(0,0,0,.28),0 6px 20px rgba(0,0,0,.22)}
	*{box-sizing:border-box}
	html,body{margin:0;background:var(--bg);color:var(--ink);font:14px/1.45 "Segoe UI",system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif;-webkit-font-smoothing:antialiased}
	body,.top,.tabs,.card,.action,.chip,.btn,.badge{transition:background-color .2s,border-color .2s,color .2s}
	a{color:var(--pine2)}
	:focus-visible{outline:2px solid var(--pine2);outline-offset:2px}
	.mono{font-family:var(--mono);font-variant-numeric:tabular-nums}
	.wrap{max-width:1360px;margin:0 auto;padding:0 20px}
	.top{background:var(--card);border-bottom:1px solid var(--line);position:relative;z-index:6}
	.top .wrap{display:flex;align-items:center;justify-content:space-between;gap:16px;padding-top:14px;padding-bottom:14px;flex-wrap:wrap}
	.top .wrap{position:relative;padding-left:122px}
	.brand{display:flex;align-items:center;gap:12px;min-height:48px}
	.brand .logo{display:block;position:absolute;left:20px;top:10px;width:88px;height:88px;border-radius:21%;box-shadow:0 0 0 3px var(--card)}
	.brand h1{margin:0;font-size:19px;line-height:1.1;letter-spacing:.1px}
	.brand p{margin:2px 0 0;color:var(--muted);font-size:12.5px}
	.meta{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
	.chip{display:inline-flex;align-items:center;gap:8px;padding:6px 12px;border:1px solid var(--line);border-radius:10px;background:var(--soft);font-size:12.5px;color:var(--muted);white-space:nowrap}
	.chip b{color:var(--ink);font-weight:600}
	.tag{display:inline-block;padding:1px 8px;border:1px solid var(--line);border-radius:999px;background:var(--card);font-size:10.5px;font-weight:600;letter-spacing:.5px;text-transform:uppercase;color:var(--muted);white-space:nowrap}
	.live{display:inline-flex;align-items:center;gap:7px;padding:5px 11px;border:1px solid var(--okline);border-radius:999px;background:var(--okbg);color:var(--pine2);font-size:12px;font-weight:600;white-space:nowrap}
	.live i{width:7px;height:7px;border-radius:50%;background:var(--ok);box-shadow:0 0 0 3px rgba(46,125,79,.18)}
	.live.off{border-color:var(--line);background:var(--soft);color:var(--muted)}.live.off i{background:var(--faint);box-shadow:none}
	.btn{display:inline-flex;align-items:center;gap:7px;padding:7px 13px;border:1px solid var(--line);border-radius:10px;background:var(--card);color:var(--ink);font:600 12.5px/1.2 inherit;text-decoration:none;cursor:pointer;white-space:nowrap}
	.btn:hover{border-color:var(--hoverline);background:var(--hoverbg)}
	.btn.primary{background:var(--primary);border-color:var(--primary);color:var(--primaryink)}
	.btn.primary:hover{background:var(--primaryhover);border-color:var(--primaryhover)}
	.btn svg{width:14px;height:14px}
	.theme svg{width:15px;height:15px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}
	.theme .sun{display:none}
	:root[data-theme=dark] .theme .sun{display:block}
	:root[data-theme=dark] .theme .moon{display:none}
	.signout{font-size:12.5px;color:var(--muted);text-decoration:none}
	.signout:hover{color:var(--ink)}
	.tabs{background:var(--card);border-bottom:1px solid var(--line);position:sticky;top:0;z-index:5}
	.tabs .wrap{display:flex;gap:4px;overflow-x:auto;scrollbar-width:none;padding-left:122px}
	.tabs button{appearance:none;border:0;background:none;padding:12px 14px 11px;font:600 13.5px/1 inherit;color:var(--muted);border-bottom:2px solid transparent;cursor:pointer;white-space:nowrap}
	.tabs button:hover{color:var(--ink)}
	.tabs button[aria-selected=true]{color:var(--tab);border-bottom-color:var(--tab)}
	.tabs .count{display:inline-block;min-width:18px;margin-left:6px;padding:1px 6px;border-radius:999px;background:var(--critbg);color:var(--critink);font-size:11px;text-align:center;cursor:pointer}
	.tabs .count:hover{box-shadow:0 0 0 2px var(--crit)}
	main{padding:20px 0 28px}
	.grid{display:grid;gap:16px}
	.g2{grid-template-columns:repeat(2,minmax(0,1fr))}
	.g3{grid-template-columns:repeat(3,minmax(0,1fr))}
	.g4{grid-template-columns:repeat(4,minmax(0,1fr))}
	.g5{grid-template-columns:repeat(5,minmax(0,1fr))}
	.span2{grid-column:span 2}
	.stack{display:grid;gap:16px}
	.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:16px 18px;min-width:0}
	.card h3{margin:0;font-size:14.5px;letter-spacing:.1px}
	.card .hint{margin:2px 0 0;color:var(--muted);font-size:12.5px}
	.card-head{display:flex;align-items:flex-start;justify-content:space-between;gap:12px;margin-bottom:12px}
	.kicker{margin:0 0 6px;font-size:11px;font-weight:700;letter-spacing:.9px;text-transform:uppercase;color:var(--pine2);display:flex;align-items:center;gap:8px;flex-wrap:wrap}
	.brief{padding:20px 22px;border-color:var(--briefline);background:linear-gradient(180deg,var(--brieftop) 0,var(--card) 70%)}
	.brief h2{margin:4px 0 8px;font-size:23px;line-height:1.3;letter-spacing:-.1px;font-weight:650;max-width:1100px}
	.brief p.sub{margin:0;color:var(--muted);max-width:980px}
	.brief .row{display:flex;align-items:center;gap:10px;margin-top:14px;flex-wrap:wrap}
	.brief .fine{color:var(--faint);font-size:12px}
	.badge{display:inline-flex;align-items:center;gap:5px;padding:2px 9px;border:1px solid var(--line);border-radius:999px;background:var(--soft);color:var(--muted);font-size:10.5px;font-weight:700;letter-spacing:.6px;white-space:nowrap;text-transform:uppercase}
	.ok .badge,.badge.ok{background:var(--okbg);border-color:var(--okline);color:var(--pine2)}
	.warn .badge,.badge.warn{background:var(--warnbg);border-color:var(--warnline);color:var(--warnink)}
	.crit .badge,.badge.crit{background:var(--critbg);border-color:var(--critline);color:var(--critink)}
	.tile{position:relative;padding:14px 16px 14px 18px;display:flex;flex-direction:column;gap:6px;overflow:hidden}
	.tile::before{content:"";position:absolute;left:0;top:0;bottom:0;width:4px;background:var(--faint)}
	.tile.info::before{background:var(--pine2)}.tile.info .value{color:var(--ink)}.tile.ok::before{background:var(--ok)}.tile.warn::before{background:var(--warn)}.tile.crit::before{background:var(--crit)}
	.tile .label{font-size:11px;font-weight:700;letter-spacing:.7px;text-transform:uppercase;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
	.tile .row{display:flex;align-items:center;justify-content:space-between;gap:8px;min-width:0}
	.tile .value{font-family:var(--mono);font-size:30px;font-weight:600;line-height:1.05;letter-spacing:-.5px}
	.tile.ok .value{color:var(--pine2)}.tile.warn .value{color:var(--warnink)}.tile.crit .value{color:var(--critink)}
	.tile .value small{font-size:15px;color:var(--muted);font-weight:500;margin-left:4px;letter-spacing:0}
	.tile .sub{font-size:12.5px;color:var(--muted)}
	.meter{position:relative;height:7px;border-radius:999px;background:var(--soft);margin:2px 0}
	.meter .fill{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:var(--faint)}
	.ok .meter .fill{background:var(--ok)}.warn .meter .fill{background:var(--gold)}.crit .meter .fill{background:var(--crit)}
	.meter .mark{position:absolute;top:-4px;bottom:-4px;width:2px;margin-left:-1px;background:var(--ink);border-radius:1px}
	.actions{list-style:none;margin:0;padding:0;display:grid;gap:10px}
	.action{display:grid;grid-template-columns:34px minmax(0,1fr) auto;gap:14px;align-items:start;padding:14px 16px;border:1px solid var(--line);border-left:4px solid var(--faint);border-radius:12px;background:var(--card)}
	.action.crit{border-left-color:var(--crit)}.action.warn{border-left-color:var(--warn)}.action.ok{border-left-color:var(--ok)}
	.action>div{min-width:0}
	.action{transition:box-shadow .3s}.action:focus{outline:none}.action.flash{box-shadow:0 0 0 3px var(--crit)}
	.action .rank{font-family:var(--mono);font-size:12px;color:var(--faint);padding-top:3px}
	.action .title{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin:0;font-size:15px;font-weight:650}
	.action p{margin:4px 0 0;color:var(--muted)}
	.prio{display:inline-block;padding:1px 9px;border-radius:999px;font-size:11px;font-weight:700;letter-spacing:.3px}
	.prio.crit{background:var(--critbg);color:var(--critink)}.prio.warn{background:var(--warnbg);color:var(--warnink)}.prio.ok{background:var(--okbg);color:var(--pine2)}.prio.none{background:var(--soft);color:var(--muted)}
	.refs{display:flex;gap:6px;flex-wrap:wrap;margin-top:9px}
	.ref{display:inline-flex;align-items:center;gap:6px;padding:3px 9px;border:1px solid var(--line);border-radius:8px;background:var(--soft);font-family:var(--mono);font-size:11.5px;color:var(--ink);max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
	.ref span{color:var(--faint)}
	.go{align-self:center}
	table{width:100%;border-collapse:collapse}
	th{text-align:left;font-size:10.5px;font-weight:700;letter-spacing:.7px;text-transform:uppercase;color:var(--muted);padding:0 10px 8px;border-bottom:1px solid var(--line);white-space:nowrap}
	td{padding:9px 10px;border-bottom:1px solid var(--rowline);vertical-align:middle}
	tr:last-child td{border-bottom:0}
	th:first-child,td:first-child{padding-left:0}th:last-child,td:last-child{padding-right:0}
	.n{text-align:right;font-family:var(--mono);font-variant-numeric:tabular-nums;white-space:nowrap}
	td.d{font-family:var(--mono);white-space:nowrap;color:var(--muted)}
	td.name{font-weight:600}
	.sub2{color:var(--muted);font-size:12.5px;font-weight:400}
	.scroll{overflow-x:auto}
	.bar{position:relative;height:8px;min-width:90px;border-radius:999px;background:var(--soft)}
	.bar i{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:var(--ok)}
	.bar.warn i{background:var(--gold)}.bar.crit i{background:var(--crit)}
	.bar b{position:absolute;top:-4px;bottom:-4px;width:2px;margin-left:-1px;background:var(--ink)}
	.shelf{display:flex;gap:2px;height:16px;border-radius:999px;overflow:hidden;margin:6px 0 14px}
	.shelf span{display:block;height:100%;min-width:3px}
	.c1{background:var(--c1)}.c2{background:var(--c2)}.c3{background:var(--c3)}.c4{background:var(--c4)}.c5{background:var(--faint)}
	.legend{list-style:none;margin:0;padding:0;display:grid;gap:8px}
	.legend li{display:grid;grid-template-columns:12px 1fr auto 64px;gap:10px;align-items:center}
	.legend .dot{width:12px;height:12px;border-radius:4px}
	.legend .pct{text-align:right;color:var(--muted);font-family:var(--mono)}
	.bars{list-style:none;margin:0;padding:0;display:grid;gap:10px}
	.bars li{display:grid;grid-template-columns:minmax(140px,40%) 1fr 92px;gap:12px;align-items:center}
	.bars .label{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
	.bars .track{height:10px;border-radius:999px;background:var(--soft);overflow:hidden}
	.bars .track i{display:block;height:100%;border-radius:999px;background:var(--series)}
	.picker{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
	select{appearance:none;padding:8px 34px 8px 12px;border:1px solid var(--line);border-radius:10px;background:var(--card) var(--arrow) no-repeat right 12px center;font:inherit;color:var(--ink);min-width:260px;max-width:100%}
	.result{margin-top:14px;padding:14px 16px;border:1px solid var(--line);border-radius:12px;background:var(--soft)}
	.result.ok{background:var(--okbg);border-color:var(--okline)}.result.crit{background:var(--critbg);border-color:var(--critline)}
	.kv{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:12px;margin-top:10px}
	.kv div{font-size:11px;font-weight:700;letter-spacing:.6px;text-transform:uppercase;color:var(--muted)}
	.kv b{display:block;margin-top:3px;font-family:var(--mono);font-size:15px;font-weight:600;color:var(--ink);letter-spacing:0;text-transform:none;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
	.hero{display:grid;grid-template-columns:auto 1fr;gap:22px;align-items:center}
	.hero .big{font-family:var(--mono);font-size:54px;font-weight:600;line-height:1;letter-spacing:-1.5px}
	.hero.crit .big{color:var(--critink)}.hero.warn .big{color:var(--warnink)}.hero.ok .big{color:var(--pine2)}
	.chartbox{position:relative}
	.chart{width:100%;height:auto;display:block;touch-action:pan-y}
	.chart text{font:11px "Segoe UI",system-ui,sans-serif;fill:var(--muted)}
	.chart .axis{stroke:var(--line)}
	.chart .band{fill:var(--critbg);opacity:.75}
	.chart .alert{stroke:var(--crit);stroke-width:1.5;stroke-dasharray:5 4}
	.chart text.alert-label{fill:var(--critink);font-weight:600}
	.chart .area{fill:var(--series);opacity:.1}
	.chart .seen{fill:none;stroke:var(--seriesstrong);stroke-width:2.5;stroke-linejoin:round}
	.chart .ahead{fill:none;stroke:var(--series);stroke-width:2;stroke-dasharray:6 4;stroke-linejoin:round}
	.chart .dot{fill:var(--seriesstrong);stroke:var(--card);stroke-width:2}
	.chart .peak{fill:var(--crit);stroke:var(--card);stroke-width:2}
	.chart text.peak-label{fill:var(--ink);font-weight:600}
	.chart .cross{stroke:var(--faint);stroke-width:1;stroke-dasharray:3 3}
	.chart .hdot{fill:var(--card);stroke:var(--seriesstrong);stroke-width:2.5}
	.tip{position:absolute;transform:translate(-50%,calc(-100% - 12px));padding:6px 10px;border-radius:8px;background:var(--tipbg);color:var(--tipink);font-size:12px;line-height:1.3;white-space:nowrap;pointer-events:none;box-shadow:var(--shadow)}
	.tip b{font-family:var(--mono);font-size:13px;margin-right:6px}
	.empty{padding:18px 0;color:var(--muted)}
	.loading,.failed{padding:60px 0;text-align:center;color:var(--muted)}
	.failed b{color:var(--critink)}
	footer{padding:0 0 28px;color:var(--faint);font-size:12px}
	footer .wrap{display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;border-top:1px solid var(--line);padding-top:14px}
	.toast{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);padding:9px 16px;border-radius:10px;background:var(--tipbg);color:var(--tipink);font-size:13px;opacity:0;transition:opacity .2s;pointer-events:none}
	.toast.show{opacity:1}
	@media (max-width:1180px){.g5{grid-template-columns:repeat(3,minmax(0,1fr))}.g4{grid-template-columns:repeat(2,minmax(0,1fr))}}
	@media (max-width:860px){.g2,.g3{grid-template-columns:1fr}.span2{grid-column:auto}.g5{grid-template-columns:repeat(2,minmax(0,1fr))}.brief h2{font-size:19px}.hero{grid-template-columns:1fr}}
	@media (max-width:520px){.top .wrap,.tabs .wrap{padding-left:12px}.brand .logo{position:static;width:56px;height:56px;box-shadow:none}}
	@media (max-width:520px){.wrap{padding:0 12px}.g5,.g4{grid-template-columns:1fr}.action{grid-template-columns:minmax(0,1fr);padding:12px}.card{padding:14px}.brief{padding:16px}.brief h2{font-size:17px}.meta{gap:8px}.action .rank,.action .go{display:none}.bars li{grid-template-columns:1fr 80px}.bars .track{grid-column:1/-1;order:3}.meta .chip{display:none}.theme span{display:none}}
	@media (prefers-reduced-motion:reduce){*{transition:none!important}}
}

XData Script [ MimeType = text/javascript ]
{
	(function () {
	  "use strict";
	  var DATA = "CrunchCo.Board.Data.cls";
	  var TABS = [
	    ["today", "Today"], ["suppliers", "Suppliers"], ["stock", "Stock"], ["humidity", "Humidity"], ["sales", "Sales"]
	  ];
	  var TYPES = {
	    HUMIDITY: { label: "Humidity", prio: "Now", cls: "crit", tab: "humidity" },
	    SHORTAGE: { label: "Shortage", prio: "Now", cls: "crit", tab: "sales" },
	    CALL: { label: "Call", prio: "Today", cls: "warn", tab: "suppliers" },
	    USE_OR_LOSE: { label: "Use or lose", prio: "Today", cls: "warn", tab: "stock" },
	    REORDER: { label: "Reorder", prio: "Watch", cls: "none", tab: "stock" },
	    ALL_CLEAR: { label: "All clear", prio: "OK", cls: "ok", tab: "today" }
	  };
	  var board = null;
	  var app = document.getElementById("app");

	  // ---------- formatting ----------
	  function esc(s) {
	    // Character codes, not quote characters: the class compiler pairs quotes in the stored page.
	    return String(s == null ? "" : s).replace(/[&<>\x22\x27]/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; });
	  }
	  function num(n, d) {
	    if (n == null || n === "" || isNaN(n)) return "n/a";
	    return Number(n).toLocaleString("en-US", { minimumFractionDigits: d || 0, maximumFractionDigits: d || 0 });
	  }
	  function money(n) { return "$" + num(n); }
	  var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
	  var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
	  function parseDay(s) {
	    var m = /^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}))?/.exec(s || "");
	    return m ? new Date(Date.UTC(+m[1], +m[2] - 1, +m[3], +(m[4] || 0), +(m[5] || 0))) : null;
	  }
	  function dayLabel(s, year) {
	    var d = parseDay(s);
	    if (!d) return esc(s);
	    return DAYS[d.getUTCDay()] + " " + d.getUTCDate() + " " + MONTHS[d.getUTCMonth()] + (year ? " " + d.getUTCFullYear() : "");
	  }
	  function hourLabel(s) {
	    var d = parseDay(s);
	    return d ? DAYS[d.getUTCDay()] + " " + String(d.getUTCHours()).padStart(2, "0") + ":00" : "";
	  }
	  function cls(status) {
	    return { OK: "ok", WARNING: "warn", CRITICAL: "crit" }[status] || "none";
	  }
	  function clamp(p) { return Math.max(0, Math.min(100, +p || 0)); }
	  function kpi(name) { return (board.kpis[name] || [])[0] || {}; }
	  function rows(name) { return board.kpis[name] || []; }

	  // ---------- building blocks ----------
	  function badge(status) {
	    return '<span class="badge ' + cls(status) + '">' + esc(status || "NO DATA") + "</span>";
	  }
	  function meter(value, target) {
	    return '<div class="meter" title="Target ' + esc(target) + '%"><span class="fill" style="width:' + clamp(value) +
	      '%"></span><span class="mark" style="left:' + clamp(target) + '%"></span></div>';
	  }
	  function tile(t) {
	    // The label has its own line and the status sits next to the value, so the values of a row of tiles align.
	    return '<div class="card tile ' + (t.status ? cls(t.status) : "info") + '"><div class="label" title="' + esc(t.label) + '">' + esc(t.label) +
	      '</div><div class="row"><div class="value">' + t.value + "</div>" + (t.status ? badge(t.status) : "") + "</div>" +
	      (t.meter || "") + '<div class="sub">' + t.sub + "</div></div>";
	  }
	  function card(title, hint, body, extra) {
	    return '<section class="card' + (extra || "") + '"><div class="card-head"><div><h3>' + esc(title) + "</h3>" +
	      (hint ? '<p class="hint">' + hint + "</p>" : "") + "</div></div>" + body + "</section>";
	  }
	  function table(head, body, empty) {
	    if (!body.length) return '<p class="empty">' + esc(empty) + "</p>";
	    return '<div class="scroll"><table><thead><tr>' + head.map(function (h) {
	      return "<th" + (h[1] ? ' class="n"' : "") + ">" + esc(h[0]) + "</th>";
	    }).join("") + "</tr></thead><tbody>" + body.join("") + "</tbody></table></div>";
	  }
	  function shortId(id) { return String(id || "").split("-")[0]; }

	  // ---------- tiles ----------
	  function tiles(which) {
	    var h = board.humidity.state, b = board.monday.baskets, e = kpi("NearExpiryStockPct"),
	      s = kpi("SalesOrdersOnTimePct"), d = kpi("OnTimeDelivery");
	    var all = {
	      humidity: tile({ label: "Humidity now", status: h.status, value: h.current == null ? "n/a" : num(h.current) + "<small>%</small>",
	        sub: "48 h peak " + num(h.forecastMax) + "%, alert at " + num(h.threshold) + "%" + (h.stale ? ", stale data" : ""),
	        meter: meter(h.current, h.threshold) }),
	      baskets: tile({ label: "Baskets this week", status: b.status, value: num(b.orders),
	        sub: num(b.ordersReady) + " ready, " + num(b.ordersWaiting) + " waiting on trucks, " + num(b.ordersAtRisk) + " at risk",
	        meter: meter(b.orders ? b.ordersReady / b.orders * 100 : 0, 100) }),
	      expiry: tile({ label: "Near expiry", status: e.Status, value: num(e.NearExpiryPct, 1) + "<small>%</small>",
	        sub: num(e.NearExpiryQuantity) + " of " + num(e.TotalQuantity) + " units expire within 21 days" }),
	      sales: tile({ label: "Sales on time", status: s.Status, value: num(s.OnTimePct, 1) + "<small>%</small>",
	        sub: num(s.LateSalesOrders) + " late of " + num(s.TotalDue) + " due; target " + num(s.Target) + "%", meter: meter(s.OnTimePct, s.Target) }),
	      suppliers: tile({ label: "Suppliers on time", status: d.Status, value: num(d.OnTimeRate, 1) + "<small>%</small>",
	        sub: num(d.OnTimeDeliveries) + " of " + num(d.TotalDeliveries) + " deliveries; target " + num(d.Target) + "%", meter: meter(d.OnTimeRate, d.Target) })
	    };
	    return which.map(function (k) { return all[k]; }).join("");
	  }

	  // ---------- lists ----------
	  function callList() {
	    var body = board.monday.calls.map(function (c) {
	      return '<tr><td class="name">' + esc(c.name) + (c.waitingFor ? '<div class="sub2">Baskets wait for ' + esc(c.waitingFor) + "</div>" : "") +
	        '</td><td class="n">' + num(c.lateShipments) + '</td><td class="n">' + num(c.lateShipmentUnits) + '</td><td class="n">' +
	        num(c.daysLate) + ' d</td><td class="n">' + num(c.basketsWaiting) + "</td></tr>";
	    });
	    return card("Call list", "Suppliers with trucks past their ETA, most urgent first",
	      table([["Supplier"], ["Trucks", 1], ["Units", 1], ["Late", 1], ["Baskets", 1]], body, "No truck is late."));
	  }
	  function packFirst() {
	    var body = rows("PackFirst").map(function (r) {
	      return '<tr title="Lot ' + esc(r.Lot) + '"><td class="name">' + esc(r.name) + '</td><td class="d">' + esc(r.Expires) +
	        '</td><td class="n">' + num(r.DaysLeft) + ' d</td><td class="n">' + num(r.Quantity) + "</td></tr>";
	    });
	    return card("Pack first", "The next lot of the five products closest to expiry (21-day rule)",
	      table([["Product"], ["Expires"], ["Left", 1], ["Units", 1]], body, "No lot to pack."));
	  }
	  function useOrLose() {
	    var body = board.monday.useOrLose.map(function (r) {
	      return '<tr title="Lot ' + esc(r.lotId) + '"><td class="name">' + esc(r.name) + '</td><td class="d">' + esc(r.useBy) +
	        '</td><td class="n">' + num(r.units) + "</td></tr>";
	    });
	    return card("Use it or lose it", "Stock the demand plan will not use before its last shipping day",
	      table([["Product"], ["Use by"], ["Units at risk", 1]], body, "Nothing at risk."));
	  }

	  // ---------- actions ----------
	  function refs(a) {
	    var out = [];
	    if (a.issueId) out.push('<span class="ref" title="' + esc(a.issueId) + '"><span>SCO issue</span>' + esc(a.issueId.replace(/^CRUNCHCO-/, "")) + "</span>");
	    if (a.supplierId) out.push('<span class="ref"><span>supplier</span>' + esc(a.supplierId) + "</span>");
	    if (a.itemId) out.push('<span class="ref"><span>item</span>' + esc(a.itemId) + "</span>");
	    if (a.lotId) out.push('<span class="ref" title="' + esc(a.lotId) + '"><span>lot</span>' + esc(shortId(a.lotId)) + "</span>");
	    return out.length ? '<div class="refs">' + out.join("") + "</div>" : "";
	  }
	  function actionList() {
	    return '<ol class="actions">' + board.monday.actions.map(function (a) {
	      var t = TYPES[a.type] || { label: a.type, prio: "", cls: "none", tab: "today" };
	      return '<li class="action ' + t.cls + '" id="act-' + a.rank + '" tabindex="-1"><span class="rank">' + String(a.rank).padStart(2, "0") + '</span><div><p class="title">' +
	        '<span class="prio ' + t.cls + '">' + esc(t.prio) + "</span>" + esc(a.title) + '</p><p title="' + esc(a.detail) + '">' + esc(a.reason) +
	        "</p>" + refs(a) + "</div>" + (t.tab !== "today" ? '<a class="btn go" href="#' + t.tab + '">' + esc(t.label) + " details</a>" : "") + "</li>";
	    }).join("") + "</ol>";
	  }

	  // ---------- tabs ----------
	  function today() {
	    var acts = board.monday.actions.length;
	    return '<div class="stack"><section class="card brief"><p class="kicker">Monday brief <span class="tag">' + dayLabel(board.asOf, true) +
	      '</span><span class="tag">' + acts + " action" + (acts === 1 ? "" : "s") + '</span></p><h2>' + esc(board.headline) +
	      '</h2><p class="sub">Read from the SCO data of ' + esc(board.warehouse.name || board.warehouse.id) + ' at the reference date. The rules rank the work; Sam decides.</p>' +
	      '<div class="row"><button class="btn primary" id="copy" type="button">Copy the brief</button>' +
	      '<span class="fine">Read only: nothing here changes SCO data.</span></div></section>' +
	      '<div class="grid g5">' + tiles(["humidity", "baskets", "expiry", "sales", "suppliers"]) + "</div>" +
	      card("What to do first", "Ranked: humidity and shortages first, then calls, stock to use and reorders", actionList()) +
	      '<div class="grid g2">' + callList() + packFirst() + "</div></div>";
	  }

	  function suppliers() {
	    var d = kpi("OnTimeDelivery"), target = d.Target || 90, floor = d.WarningFloor || 80;
	    var list = board.suppliers.slice().sort(function (a, b) { return (a.onTimeRate || 0) - (b.onTimeRate || 0); });
	    var below = list.filter(function (s) { return s.status === "CRITICAL"; }).length;
	    var body = list.map(function (s) {
	      return '<tr><td class="name">' + esc(s.supplierName) + '</td><td style="width:34%"><div class="bar ' + cls(s.status) + '"><i style="width:' +
	        clamp(s.onTimeRate) + '%"></i><b style="left:' + clamp(target) + '%" title="Target ' + target + '%"></b></div></td><td class="n">' +
	        num(s.onTimeRate, 1) + '%</td><td class="n">' + num(s.onTimeDeliveries) + " / " + num(s.totalDeliveries) + '</td><td class="n">' +
	        num(s.avgDelayDays, 1) + ' d</td><td class="n">' + num(s.atRisk) + "</td><td>" + badge(s.status) + "</td></tr>";
	    });
	    return '<div class="stack"><div class="grid g4">' + tiles(["suppliers"]) +
	      tile({ label: "Late deliveries", status: d.LateDeliveries ? "WARNING" : "OK", value: num(d.LateDeliveries), sub: "delivered after the promised date" }) +
	      tile({ label: "In transit, past due", status: d.AtRiskDeliveries ? "WARNING" : "OK", value: num(d.AtRiskDeliveries), sub: "shipments not arrived by their date" }) +
	      tile({ label: "Suppliers below " + floor + "%", status: below ? "CRITICAL" : "OK", value: num(below), sub: "of " + list.length + " suppliers" }) +
	      "</div>" + card("On-time delivery by supplier", "Deliveries that arrived by the promised date (F1); the mark is the " + target + "% target",
	        table([["Supplier"], ["On-time rate"], ["Rate", 1], ["On time", 1], ["Avg delay", 1], ["At risk", 1], ["Status"]], body, "No deliveries.")) +
	      callList() + "</div>";
	  }

	  function stock() {
	    var buckets = rows("FreshByChristmas"), total = buckets.reduce(function (t, r) { return t + (r.Quantity || 0); }, 0);
	    var shelf = buckets.map(function (r, i) {
	      if (!r.Quantity) return "";
	      return '<span class="c' + (i + 1) + '" style="width:' + (total ? r.Quantity / total * 100 : 0) + '%" title="' + esc(r.name) + ": " + num(r.Quantity) + ' units"></span>';
	    }).join("");
	    var legend = buckets.map(function (r, i) {
	      return '<li><span class="dot c' + (i + 1) + '"></span><span>' + esc(r.name) + '</span><span class="n">' + num(r.Quantity) +
	        '</span><span class="pct">' + num(total ? r.Quantity / total * 100 : 0, 1) + "%</span></li>";
	    }).join("");
	    var opts = board.products.map(function (p) { return '<option value="' + esc(p.itemId) + '">' + esc(p.name) + " (" + esc(p.itemId) + ")</option>"; }).join("");
	    return '<div class="stack"><div class="grid g2">' +
	      card("Shelf life of the stock", num(total) + " units in the warehouse, by days left at the reference date",
	        '<div class="shelf">' + shelf + '</div><ul class="legend">' + legend + "</ul>") +
	      card("Lot picker", "Which lot of a product to pack next: first expired, first out, skipping lots with fewer than 21 days left (F2)",
	        '<div class="picker"><select id="item" aria-label="Product"><option value="">Choose a product</option>' + opts +
	        '</select></div><div id="lot"></div>') +
	      "</div>" + '<div class="grid g2">' + packFirst() + useOrLose() + "</div></div>";
	  }

	  function lotResult(r) {
	    if (r.error) {
	      var d = r.error.details;
	      return '<div class="result crit"><b>' + esc(r.error.code.replace(/_/g, " ")) + "</b><p class=\"hint\">" + esc(r.error.message) + "</p>" +
	        (d ? '<div class="kv"><div>Lots checked<b>' + num(d.lotsChecked) + "</b></div><div>Expired<b>" + num(d.expired) +
	          "</b></div><div>Under " + num(d.windowDays) + " days<b>" + num(d.expiringSoon) + "</b></div><div>Out of stock<b>" + num(d.outOfStock) + "</b></div></div>" : "") + "</div>";
	    }
	    return '<div class="result ok"><b>Pack this lot</b><div class="kv"><div>Lot<b title="' + esc(r.batchId) + '">' + esc(shortId(r.batchId)) +
	      "</b></div><div>Expires<b>" + esc(String(r.expirationDate || "").slice(0, 10)) + "</b></div><div>Days left<b>" + num(r.daysToExpire) +
	      "</b></div><div>On hand<b>" + num(r.quantityOnHand) + "</b></div></div></div>";
	  }

	  function humidity() {
	    var h = board.humidity.state, list = board.humidity.sensitive;
	    var body = list.map(function (p) { return '<tr><td class="name">' + esc(p.name) + '</td><td class="d">' + esc(p.id) + '</td><td class="n">' + num(p.quantity) + "</td></tr>"; });
	    return '<div class="stack"><section class="card"><div class="hero ' + cls(h.status) + '"><div class="big">' + (h.current == null ? "n/a" : num(h.current) + "%") +
	      '</div><div><p class="kicker">Frost Watch ' + badge(h.status) + '</p><h3>' + (h.status === "CRITICAL" ? "Humidity is above the alert level: protect the cookies"
	        : h.status === "WARNING" ? "Humidity is forecast to reach the alert level" : h.status === "OK" ? "Humidity is below the alert level" : "No humidity data") +
	      '</h3><p class="hint">Observed ' + esc(hourLabel(h.currentTime)) + "; 48 h peak " + num(h.forecastMax) + "% on " + esc(hourLabel(h.forecastMaxTime)) +
	      "; alert at " + num(h.threshold) + "%; source " + esc(h.source || "n/a") + (h.stale ? " (stale)" : "") + "</p>" +
	      (h.issueId ? '<div class="refs"><span class="ref" title="' + esc(h.issueId) + '"><span>SCO issue</span>' + esc(h.issueId) + "</span></div>" : "") +
	      "</div></div></section>" + card("Relative humidity, observed and forecast", "Hourly readings from the weather feed: dot observed, dashed line forecast, red line the alert level", chart()) +
	      card("Humidity-sensitive stock in the warehouse", "What to move away from the dock when the alert is on", table([["Product"], ["Item"], ["Units", 1]], body, "No sensitive stock.")) +
	      "</div>";
	  }

	  function chart() {
	    var pts = board.humidity.series, h = board.humidity.state;
	    if (!pts.length) return '<p class="empty">No readings yet.</p>';
	    var W = 760, H = 250, L = 40, R = 14, T = 14, B = 30;
	    var t0 = parseDay(pts[0].time).getTime(), t1 = parseDay(pts[pts.length - 1].time).getTime();
	    if (t1 === t0) t1 = t0 + 3600000;
	    var lo = Math.min(h.threshold || 100, Math.min.apply(null, pts.map(function (p) { return p.rh; }))) - 10;
	    lo = Math.max(0, Math.floor(lo / 10) * 10);
	    function x(t) { return L + (parseDay(t).getTime() - t0) / (t1 - t0) * (W - L - R); }
	    function y(v) { return T + (100 - v) / (100 - lo) * (H - T - B); }
	    var svg = '<svg class="chart" viewBox="0 0 ' + W + " " + H + '" role="img" aria-label="Relative humidity chart">';
	    for (var v = lo; v <= 100; v += 10) {
	      svg += '<line class="axis" x1="' + L + '" x2="' + (W - R) + '" y1="' + y(v) + '" y2="' + y(v) + '"/><text x="' + (L - 8) + '" y="' + (y(v) + 4) + '" text-anchor="end">' + v + "%</text>";
	    }
	    var step = 6 * 3600000;
	    for (var t = Math.ceil(t0 / step) * step; t <= t1; t += step) {
	      var d = new Date(t), xx = L + (t - t0) / (t1 - t0) * (W - L - R);
	      svg += '<text x="' + xx + '" y="' + (H - 8) + '" text-anchor="middle">' + DAYS[d.getUTCDay()] + " " + String(d.getUTCHours()).padStart(2, "0") + ":00</text>";
	    }
	    // Colors come from the theme (CSS classes), so the chart follows the light and dark mode without redrawing.
	    if (h.threshold != null) {
	      svg += '<rect class="band" x="' + L + '" y="' + y(100) + '" width="' + (W - L - R) + '" height="' + (y(h.threshold) - y(100)) + '"/>' +
	        '<line class="alert" x1="' + L + '" x2="' + (W - R) + '" y1="' + y(h.threshold) + '" y2="' + y(h.threshold) + '"/>' +
	        '<text class="alert-label" x="' + (W - R) + '" y="' + (y(h.threshold) - 6) + '" text-anchor="end">Alert ' + h.threshold + "%</text>";
	    }
	    var line = pts.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" ");
	    var area = line + " L" + x(pts[pts.length - 1].time).toFixed(1) + " " + y(lo) + " L" + x(pts[0].time).toFixed(1) + " " + y(lo) + " Z";
	    // Observed readings: solid line; forecast (from the last observed reading on): dashed.
	    var cut = 0;
	    pts.forEach(function (p, i) { if (p.kind === "observed") cut = i; });
	    var seen = pts.slice(0, cut + 1), ahead = pts.slice(cut);
	    var path = function (list) { return list.map(function (p, i) { return (i ? "L" : "M") + x(p.time).toFixed(1) + " " + y(p.rh).toFixed(1); }).join(" "); };
	    svg += '<path class="area" d="' + area + '"/>';
	    if (seen.length > 1) svg += '<path class="seen" d="' + path(seen) + '"/>';
	    if (ahead.length > 1) svg += '<path class="ahead" d="' + path(ahead) + '"/>';
	    pts.forEach(function (p) {
	      if (p.kind === "observed") svg += '<circle class="dot" cx="' + x(p.time) + '" cy="' + y(p.rh) + '" r="5"/>';
	    });
	    if (h.forecastMaxTime) {
	      var px = x(h.forecastMaxTime), py = y(h.forecastMax);
	      svg += '<circle class="peak" cx="' + px + '" cy="' + py + '" r="5"/><text class="peak-label" x="' + px + '" y="' + (py - 10) +
	        '" text-anchor="middle">Peak ' + h.forecastMax + "%</text>";
	    }
	    // Hover layer: a guide line and a ring on the nearest reading, with a tooltip (see hoverChart).
	    svg += '<g class="hover" visibility="hidden"><line class="cross" x1="0" x2="0" y1="' + T + '" y2="' + (H - B) + '"/><circle class="hdot" r="6" cx="0" cy="0"/></g>';
	    CHART = { pts: pts, x: x, y: y, W: W, H: H };
	    return '<div class="chartbox" id="hchart">' + svg + '</svg><div class="tip" hidden></div></div>';
	  }

	  var CHART = null;
	  function hoverChart(box) {
	    var svg = box.querySelector("svg"), g = svg.querySelector(".hover"), cross = g.querySelector("line"), ring = g.querySelector("circle"), tip = box.querySelector(".tip");
	    function hide() { g.setAttribute("visibility", "hidden"); tip.hidden = true; }
	    function show(ev) {
	      var r = svg.getBoundingClientRect(), sx = (ev.clientX - r.left) / r.width * CHART.W, best = null;
	      CHART.pts.forEach(function (p) { var d = Math.abs(CHART.x(p.time) - sx); if (!best || d < best.d) best = { d: d, p: p }; });
	      if (!best) { hide(); return; }
	      var px = CHART.x(best.p.time), py = CHART.y(best.p.rh);
	      cross.setAttribute("x1", px);
	      cross.setAttribute("x2", px);
	      ring.setAttribute("cx", px);
	      ring.setAttribute("cy", py);
	      g.setAttribute("visibility", "visible");
	      tip.innerHTML = "<b>" + num(best.p.rh) + "%</b>" + esc(hourLabel(best.p.time)) + " · " + (best.p.kind === "observed" ? "observed" : "forecast");
	      tip.hidden = false;
	      tip.style.left = Math.min(Math.max(px / CHART.W * r.width, 80), r.width - 80) + "px";
	      tip.style.top = py / CHART.H * r.height + "px";
	    }
	    svg.addEventListener("pointermove", show);
	    svg.addEventListener("pointerdown", show);
	    svg.addEventListener("pointerleave", hide);
	  }

	  function sales() {
	    var b = board.monday.baskets, rev = rows("RevenueByProduct"), max = Math.max.apply(null, rev.map(function (r) { return r.Revenue || 0; }).concat([1]));
	    var total = rev.reduce(function (t, r) { return t + (r.Revenue || 0); }, 0);
	    var parts = [["Ready from stock", b.basketsReady, "c4"], ["Waiting on trucks", b.basketsWaiting, "c3"], ["At risk", b.basketsAtRisk, "c1"]];
	    var all = b.baskets || 1;
	    var bars = rev.map(function (r) {
	      return '<li><span class="label" title="' + esc(r.name) + '">' + esc(r.name) + '</span><span class="track"><i style="width:' + (r.Revenue / max * 100) +
	        '%"></i></span><span class="n">' + money(r.Revenue) + "</span></li>";
	    }).join("");
	    return '<div class="stack"><div class="grid g3">' + tiles(["baskets", "sales"]) +
	      tile({ label: "Sales order revenue", status: null, value: money(total), sub: "over " + rev.length + " gift baskets" }) + "</div>" +
	      '<div class="grid g2">' + card("Baskets due by " + dayLabel(board.monday.horizonEnd), num(b.baskets) + " baskets in " + num(b.orders) + " open orders",
	        '<div class="shelf">' + parts.map(function (p) { return p[1] ? '<span class="' + p[2] + '" style="width:' + p[1] / all * 100 + '%" title="' + p[0] + ": " + num(p[1]) + '"></span>' : ""; }).join("") +
	        '</div><ul class="legend">' + parts.map(function (p) {
	          return '<li><span class="dot ' + p[2] + '"></span><span>' + p[0] + '</span><span class="n">' + num(p[1]) + '</span><span class="pct">' + num(p[1] / all * 100, 1) + "%</span></li>";
	        }).join("") + "</ul>") +
	      card("Revenue by gift basket", "Sales order value per basket (USD)", '<ul class="bars">' + bars + "</ul>") + "</div></div>";
	  }

	  // ---------- page ----------
	  var VIEWS = { today: today, suppliers: suppliers, stock: stock, humidity: humidity, sales: sales };
	  function current() {
	    var t = location.hash.replace("#", "");
	    return VIEWS[t] ? t : "today";
	  }
	  function render() {
	    var tab = current();
	    document.querySelectorAll(".tabs button").forEach(function (b) { b.setAttribute("aria-selected", String(b.dataset.tab === tab)); });
	    app.innerHTML = '<div class="wrap">' + VIEWS[tab]() + "</div>";
	    var copy = document.getElementById("copy");
	    if (copy) copy.addEventListener("click", copyBrief);
	    var item = document.getElementById("item");
	    if (item) item.addEventListener("change", pickLot);
	    var hc = document.getElementById("hchart");
	    if (hc) hoverChart(hc);
	  }
	  function tabsBar() {
	    var nav = document.querySelector(".tabs .wrap"), urgent = board.monday.actions.filter(function (a) { return (TYPES[a.type] || {}).cls === "crit"; }).length;
	    nav.innerHTML = TABS.map(function (t) {
	      var label = urgent + " urgent action" + (urgent === 1 ? "" : "s") + ": click to see " + (urgent === 1 ? "it" : "them");
	      return '<button type="button" role="tab" data-tab="' + t[0] + '"' + (t[0] === "today" && urgent ? ' aria-label="Today, ' + label + '"' : "") + ">" + t[1] +
	        (t[0] === "today" && urgent ? '<span class="count" data-jump title="' + label + '">' + urgent + "</span>" : "") + "</button>";
	    }).join("");
	    nav.querySelectorAll("button").forEach(function (b) {
	      b.addEventListener("click", function (ev) {
	        if (ev.target.closest("[data-jump]")) { showUrgent(); return; }
	        location.hash = b.dataset.tab;
	      });
	    });
	  }
	  // The red count on Today: open Today (if needed), scroll to the first urgent action and highlight all of them.
	  var jumpAfterRender = false;
	  function showUrgent() {
	    if (current() !== "today") { jumpAfterRender = true; location.hash = "today"; return; }
	    var list = app.querySelectorAll(".action.crit");
	    if (!list.length) return;
	    var still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
	    list[0].scrollIntoView({ block: "center", behavior: still ? "auto" : "smooth" });
	    list[0].focus({ preventScroll: true });
	    list.forEach(function (el) { el.classList.add("flash"); });
	    setTimeout(function () { list.forEach(function (el) { el.classList.remove("flash"); }); }, 2200);
	  }
	  function header() {
	    var w = board.warehouse;
	    document.getElementById("where").textContent = "Sam's operations desk · " + (w.name || w.id) + (w.city ? ", " + w.city + (w.state ? ", " + w.state : "") : "");
	    document.getElementById("asof").textContent = dayLabel(board.asOf, true);
	  }

	  // ---------- light and dark theme ----------
	  // The theme only switches CSS variables: the open tab, the chosen lot and the data stay as they are.
	  var THEME = "sleighboard.theme";
	  function theme() { return document.documentElement.getAttribute("data-theme") === "dark" ? "dark" : "light"; }
	  function saved() { try { return localStorage.getItem(THEME); } catch (e) { return null; } }
	  function showTheme() {
	    var b = document.getElementById("theme"), next = theme() === "dark" ? "light" : "dark";
	    b.title = "Switch to " + next + " mode";
	    b.setAttribute("aria-label", b.title);
	    b.querySelector("span").textContent = next === "dark" ? "Dark" : "Light";
	  }
	  function setTheme(t, keep) {
	    document.documentElement.setAttribute("data-theme", t);
	    if (keep) { try { localStorage.setItem(THEME, t); } catch (e) { /* private browsing: the choice is not kept */ } }
	    showTheme();
	  }
	  function themeButton() {
	    document.getElementById("theme").addEventListener("click", function () { setTheme(theme() === "dark" ? "light" : "dark", true); });
	    if (window.matchMedia) {
	      var system = matchMedia("(prefers-color-scheme: dark)");
	      var follow = function (ev) { if (!saved()) setTheme(ev.matches ? "dark" : "light", false); };
	      if (system.addEventListener) system.addEventListener("change", follow);
	    }
	    showTheme();
	  }
	  function toast(text) {
	    var t = document.getElementById("toast");
	    t.textContent = text;
	    t.classList.add("show");
	    setTimeout(function () { t.classList.remove("show"); }, 1800);
	  }
	  function copyBrief() {
	    var text = "Sleigh Board, " + dayLabel(board.asOf, true) + "\n" + board.headline + "\n\n" + board.monday.actions.map(function (a) {
	      return a.rank + ". " + a.title + ": " + a.reason;
	    }).join("\n");
	    var done = function () { toast("Brief copied"); };
	    if (navigator.clipboard && window.isSecureContext) {
	      navigator.clipboard.writeText(text).then(done);
	    } else {
	      var area = document.createElement("textarea");
	      area.value = text;
	      document.body.appendChild(area);
	      area.select();
	      document.execCommand("copy");
	      area.remove();
	      done();
	    }
	  }
	  // Answers that are not JSON. 503: IRIS has no free connection (the Community Edition allows 8 at once); the session
	  // is still valid, so say so and let Sam try again. Any other: after 15 minutes without use the session ended and
	  // IRIS answered its login page; reload, so IRIS shows the login and then this page again.
	  function readJSON(r) {
	    if (r.status === 503) throw new Error("IRIS is busy: the Community Edition serves only a few connections at once. Try again in a minute.");
	    var type = r.headers.get("Content-Type") || "";
	    if (type.indexOf("json") < 0) { location.reload(); throw new Error("Your session ended. Log in again."); }
	    return r.json();
	  }

	  function pickLot(ev) {
	    var out = document.getElementById("lot"), id = ev.target.value;
	    if (!id) { out.innerHTML = ""; return; }
	    out.innerHTML = '<p class="hint">Looking for the next lot…</p>';
	    fetch(DATA + "?view=next&item=" + encodeURIComponent(id), { credentials: "same-origin" })
	      .then(function (r) { return readJSON(r); })
	      .then(function (r) { out.innerHTML = lotResult(r); })
	      .catch(function (err) { out.innerHTML = '<div class="result crit"><b>The lot could not be read.</b><p class="hint">' + esc(err.message) + "</p></div>"; });
	  }
	  function load() {
	    fetch(DATA + "?view=board", { credentials: "same-origin" })
	      .then(function (r) { return readJSON(r); })
	      .then(function (data) {
	        if (data.error) throw new Error(data.error.message);
	        board = data;
	        header();
	        tabsBar();
	        render();
	      })
	      .catch(function (err) {
	        document.getElementById("live").className = "live off";
	        app.innerHTML = '<div class="wrap failed"><b>The Sleigh Board could not read its data.</b><p>' + esc(err.message) + "</p></div>";
	      });
	  }
	  window.addEventListener("hashchange", function () {
	    if (!board) return;
	    render();
	    if (jumpAfterRender) { jumpAfterRender = false; showUrgent(); } else window.scrollTo(0, 0);
	  });
	  themeButton();
	  load();
	})();
}

}
