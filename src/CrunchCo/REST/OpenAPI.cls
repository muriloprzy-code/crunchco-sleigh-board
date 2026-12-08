/// Builds an OpenAPI 3.0 document from a hand-written %CSP.REST dispatch class: its UrlMap, the
/// signatures and /// comments of the handler methods, and an optional XData OpenAPIComponents block.
/// Used by CrunchCo.REST.DocsBase (Community Idea DPI-I-767). Nothing here is specific to Sleigh Board.
///
/// What is read:
/// - every Route of XData UrlMap (Map elements are followed into the forwarded class);
/// - ":name" URL segments become "{name}" path parameters (required strings, or integer/number/boolean
///   when the handler argument has that type);
/// - the first line of the handler's description is the summary, the other plain lines the description;
/// - optional tags in the handler's description, one per line:
///     @tag <name>
///     @query <name> <string|integer|number|boolean|date|date-time> [required] <description>
///     @param <name> <description>                 (describes a path parameter)
///     @response <code> [{SchemaName}] <description> (schema from XData OpenAPIComponents)
/// The class parameters DOCSTITLE and DOCSVERSION and the class description fill "info";
/// DOCSREQUIRELOGIN adds an HTTP Basic security scheme.
Class CrunchCo.REST.OpenAPI
{

Parameter OPENAPIVERSION = "3.0.3";

/// Cached spec: regenerated when the dispatch class is recompiled (cache key = compile time).
ClassMethod Spec(class As %String, basePath As %String) As %DynamicObject
{
	set key = ..CacheKey(class)
	set cached = $get(^CrunchCo.OpenAPICache(class))
	if (key '= "") && ($listget(cached, 1) = key) && ($listget(cached, 2) = basePath) {
		quit ##class(%DynamicObject).%FromJSON($listget(cached, 3))
	}
	set spec = ..Build(class, basePath)
	set:key'="" ^CrunchCo.OpenAPICache(class) = $lb(key, basePath, spec.%ToJSON())
	quit spec
}

/// Compile time of the class ("" when not compiled).
ClassMethod CacheKey(class As %String) As %String
{
	set compiled = ##class(%Dictionary.CompiledClass).%OpenId(class, 0)
	quit:'$isobject(compiled) ""
	quit compiled.TimeChanged
}

/// Build the document without the cache. basePath is the web application path, e.g. /crunchco/api/v1.
ClassMethod Build(class As %String, basePath As %String = "") As %DynamicObject
{
	set title = ..Param(class, "DOCSTITLE")
	set version = ..Param(class, "DOCSVERSION")
	set spec = {
		"openapi": (..#OPENAPIVERSION),
		"info": {
			"title": ($select(title'="": title, 1: class)),
			"version": ($select(version'="": version, 1: "1.0.0"))
		},
		"servers": [ {"url": ($select(basePath'="": basePath, 1: "/"))} ],
		"paths": {}
	}
	set description = ..ClassDescription(class)
	do:description'="" spec.info.%Set("description", description)
	set components = ..Components(class)
	if ..Param(class, "DOCSREQUIRELOGIN") {
		// The API routes need an IRIS login: declare HTTP Basic so Swagger UI shows "Authorize".
		set:'$isobject(components) components = {}
		do:'$isobject(components.securitySchemes) components.%Set("securitySchemes", {})
		do components.securitySchemes.%Set("basicAuth", {"type": "http", "scheme": "basic", "description": "IRIS user name and password"})
		do spec.%Set("security", [ {"basicAuth": []} ])
	}
	do:$isobject(components) spec.%Set("components", components)
	do ..AddRoutes(spec, class, "")
	quit spec
}

ClassMethod AddRoutes(spec As %DynamicObject, class As %String, prefix As %String) [ Private ]
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId(class_"||UrlMap", 0)
	quit:'$isobject(xdata)
	set reader = ""
	set sc = ##class(%XML.TextReader).ParseStream(xdata.Data, .reader)
	quit:$$$ISERR(sc)
	while reader.Read() {
		continue:reader.NodeType'="element"
		kill attr
		for i = 1:1:reader.AttributeCount {
			do reader.MoveToAttributeIndex(i)
			set attr(reader.LocalName) = reader.Value
		}
		do reader.MoveToElement()
		if reader.LocalName = "Route" {
			do ..AddOperation(spec, class, prefix_$get(attr("Url")), $zconvert($get(attr("Method"), "GET"), "L"), $get(attr("Call")))
		} elseif reader.LocalName = "Map" {
			do:$get(attr("Forward"))'="" ..AddRoutes(spec, attr("Forward"), prefix_$get(attr("Prefix")))
		}
	}
}

ClassMethod AddOperation(spec As %DynamicObject, class As %String, url As %String, verb As %String, call As %String) [ Private ]
{
	set handlerClass = class, handler = call
	if call [ ":" { set handlerClass = $piece(call, ":"), handler = $piece(call, ":", 2) }
	set method = ##class(%Dictionary.CompiledMethod).%OpenId(handlerClass_"||"_handler, 0)
	set args = ..Arguments($select($isobject(method): method.FormalSpecParsed, 1: ""))

	// URL: ":name" segments and regex groups become path parameters, in order.
	set path = "", params = [], position = 0
	for i = 1:1:$length(url, "/") {
		set segment = $piece(url, "/", i)
		if (segment [ "(") || ($extract(segment) = ":") {
			set position = position + 1
			set name = $select($extract(segment) = ":": $extract(segment, 2, *), 1: $listget($listget(args, position)))
			set:name="" name = "arg"_position
			set segment = "{"_name_"}"
			do params.%Push({"name": (name), "in": "path", "required": true, "schema": (..Schema($listget($listget(args, position), 2)))})
		}
		set path = path_$select(i > 1: "/", 1: "")_segment
	}
	set:path="" path = "/"

	set op = {"operationId": (handler)}
	set text = $select($isobject(method): method.Description, 1: "")
	set (summary, description) = "", responses = {}
	for i = 1:1:$length(text, $char(13, 10)) {
		set line = $zstrip($piece(text, $char(13, 10), i), "<>W")
		continue:line=""
		set tag = $piece(line, " "), rest = $zstrip($piece(line, " ", 2, *), "<>W")
		if tag = "@tag" {
			do:'$isobject(op.tags) op.%Set("tags", [])
			do op.tags.%Push(rest)
		} elseif tag = "@query" {
			do params.%Push(..QueryParam(rest))
		} elseif tag = "@param" {
			do ..DescribeParam(params, $piece(rest, " "), $piece(rest, " ", 2, *))
		} elseif tag = "@response" {
			do responses.%Set($piece(rest, " "), ..Response($piece(rest, " ", 2, *)))
		} elseif $extract(tag) = "@" {
			// unknown tag: ignored
		} elseif summary = "" {
			set summary = line
		} else {
			set description = description_$select(description'="": " ", 1: "")_line
		}
	}
	do:summary'="" op.%Set("summary", summary)
	do:description'="" op.%Set("description", description)
	do:params.%Size()>0 op.%Set("parameters", params)
	do:responses.%Size()=0 responses.%Set("200", {"description": "OK"})
	do op.%Set("responses", responses)

	if 'spec.paths.%IsDefined(path) { do spec.paths.%Set(path, {}) }
	do spec.paths.%Get(path).%Set(verb, op)
}

/// "@query name type [required] description"
ClassMethod QueryParam(text As %String) As %DynamicObject [ Private ]
{
	set name = $piece(text, " "), type = $piece(text, " ", 2), rest = $piece(text, " ", 3, *)
	set required = ($piece(rest, " ") = "required")
	set:required rest = $piece(rest, " ", 2, *)
	set param = {"name": (name), "in": "query"}
	do param.%Set("required", required, "boolean")
	do param.%Set("schema", ..Schema(type))
	do:rest'="" param.%Set("description", rest)
	quit param
}

ClassMethod DescribeParam(params As %DynamicArray, name As %String, description As %String) [ Private ]
{
	set iter = params.%GetIterator()
	while iter.%GetNext(, .param) {
		do:param.name=name param.%Set("description", description)
	}
}

/// "[{Schema}] description"
ClassMethod Response(text As %String) As %DynamicObject [ Private ]
{
	set schema = ""
	if $extract(text) = "{" {
		set schema = $piece($extract(text, 2, *), "}")
		set text = $zstrip($piece(text, "}", 2, *), "<>W")
	}
	set response = {"description": ($select(text'="": text, 1: "Response"))}
	if schema '= "" {
		do response.%Set("content", {"application/json": {"schema": {"$ref": ("#/components/schemas/"_schema)}}})
	}
	quit response
}

/// OpenAPI schema for a doc type name or an ObjectScript argument type.
ClassMethod Schema(type As %String) As %DynamicObject [ Private ]
{
	set type = $zconvert(type, "L")
	quit:(type = "integer")||(type = "%integer")||(type = "%library.integer") {"type": "integer"}
	quit:(type = "number")||(type = "%numeric")||(type = "%library.numeric")||(type = "%decimal") {"type": "number"}
	quit:(type = "boolean")||(type = "%boolean")||(type = "%library.boolean") {"type": "boolean"}
	quit:type="date" {"type": "string", "format": "date"}
	quit:type="date-time" {"type": "string", "format": "date-time"}
	quit {"type": "string"}
}

/// $lb($lb(name, type), ...) from a FormalSpecParsed value.
ClassMethod Arguments(parsed As %List) As %List [ Private ]
{
	set args = ""
	for i = 1:1:$listlength(parsed) {
		set arg = $list(parsed, i)
		set args = args_$lb($lb($listget(arg, 1), $listget(arg, 2)))
	}
	quit args
}

/// Optional XData OpenAPIComponents (JSON) of the dispatch class.
ClassMethod Components(class As %String) As %DynamicObject [ Private ]
{
	set xdata = ##class(%Dictionary.CompiledXData).%OpenId(class_"||OpenAPIComponents", 0)
	quit:'$isobject(xdata) ""
	quit ##class(%DynamicObject).%FromJSON(xdata.Data)
}

ClassMethod ClassDescription(class As %String) As %String [ Private ]
{
	set compiled = ##class(%Dictionary.CompiledClass).%OpenId(class, 0)
	quit:'$isobject(compiled) ""
	quit $zstrip($replace(compiled.Description, $char(13, 10), " "), "<>W")
}

ClassMethod Param(class As %String, name As %String) As %String [ Private ]
{
	quit:'##class(%Dictionary.CompiledParameter).%ExistsId(class_"||"_name) ""
	quit $parameter(class, name)
}

/// Serialize a JSON value as YAML (block style; every string double-quoted, so the output parses
/// back to exactly the same document). Used to keep docs/openapi.yaml in step with the class.
ClassMethod ToYAML(value As %DynamicAbstractObject) As %String
{
	set lf = $char(10)
	quit $zstrip(..YAMLBlock(value, ""), ">", lf)_lf
}

ClassMethod YAMLBlock(value As %DynamicAbstractObject, indent As %String) As %String [ Private ]
{
	set lf = $char(10), out = ""
	set isArray = value.%IsA("%DynamicArray")
	set iter = value.%GetIterator()
	while iter.%GetNext(.key, .item, .type) {
		set lead = indent_$select(isArray: "- ", 1: ..YAMLKey(key)_":")
		if (type = "object") || (type = "array") {
			if item.%Size() = 0 {
				set out = out_lead_$select(isArray: "", 1: " ")_$select(type = "object": "{}", 1: "[]")_lf
			} elseif isArray {
				// first line of the nested block goes on the dash line
				set nested = ..YAMLBlock(item, indent_"  ")
				set out = out_indent_"- "_$extract(nested, $length(indent) + 3, *)
			} else {
				set out = out_lead_lf_..YAMLBlock(item, indent_"  ")
			}
		} else {
			set out = out_lead_$select(isArray: "", 1: " ")_..YAMLScalar(item, type)_lf
		}
	}
	quit out
}

ClassMethod YAMLKey(key As %String) As %String [ Private ]
{
	quit:key?1A.(1AN,1"_",1"-",1".") key
	quit """"_$zconvert(key, "O", "JSON")_""""
}

ClassMethod YAMLScalar(value As %String, type As %String) As %String [ Private ]
{
	quit:type="null" "null"
	quit:type="boolean" $select(value: "true", 1: "false")
	quit:type="number" value
	quit """"_$replace($zconvert(value, "O", "JSON"), "\/", "/")_""""
}

}
