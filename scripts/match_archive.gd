extends RefCounted
## Local, bounded, append-only archive. Different matches may have identical
## moves; different completed revisions of the same match are preserved.
const Record=preload("res://scripts/match_record.gd")
const PATH="user://royal_match_archive_v1.json"
const MAX_RECORDS=200
const MAX_BYTES=4*1024*1024

static func load_records(path:String=PATH)->Dictionary:
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):return {"ok":false,"error":"History path is not a file"}
	if not FileAccess.file_exists(path):return {"ok":true,"records":[]}
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>MAX_BYTES:return {"ok":false,"error":"History unreadable or too large"}
	var parser:=JSON.new()
	var error:=parser.parse(f.get_as_text());f.close()
	if error!=OK:return {"ok":false,"error":"History format invalid"}
	var data:Variant=parser.data
	if data is not Dictionary or data.get("version")!=1 or data.get("records") is not Array or data.records.size()>MAX_RECORDS:return {"ok":false,"error":"History format invalid"}
	var ids:Dictionary={}
	for record in data.records:
		if record is not Dictionary or not Record.valid_header(record):return {"ok":false,"error":"Invalid history record"}
		var id_:String=Record.identity(record)
		if ids.has(id_):return {"ok":false,"error":"Duplicate history identity"}
		ids[id_]=true
	return {"ok":true,"records":data.records}

static func append(record:Dictionary,path:String=PATH)->Dictionary:
	# Validate only the new record here; replay of a selected historical
	# record validates that record independently. Never rewrite malformed files.
	var verified:=Record.open(record)
	if verified.is_empty():return {"ok":false,"error":"Invalid completed match"}
	var data:=load_records(path)
	if not data.ok:return data
	var records:Array=data.records
	var id_:String=Record.identity(verified.record)
	for saved in records:
		if Record.identity(saved)==id_:
			var canonical:=Record.open(saved)
			if not canonical.is_empty() and Record.equivalent(canonical.record,verified.record):return {"ok":true,"added":false}
			return {"ok":false,"error":"History identity conflict"}
	if records.size()>=MAX_RECORDS:return {"ok":false,"error":"History full; existing matches retained"}
	records.append(verified.record)
	var json:=JSON.stringify({"version":1,"records":records},"",true,true)
	if json.to_utf8_buffer().size()>MAX_BYTES:return {"ok":false,"error":"History full; existing matches retained"}
	var temp:=path+".tmp"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return {"ok":false,"error":"Cannot write history"}
	f.store_string(json);f.flush();var error:=f.get_error();f.close()
	if error!=OK:return {"ok":false,"error":"Cannot finish history write"}
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))!=OK:return {"ok":false,"error":"Cannot commit history"}
	return {"ok":true,"added":true}
