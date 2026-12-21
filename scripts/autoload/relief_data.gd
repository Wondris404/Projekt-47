extends RefCounted

# ETOPO 2022 and Natural Earth. 15° tiles, 60 separately compressed strips.
const SCALE := Vector2(1439,719)
const GRID := Vector2(24,12)
const TYPES := ["sea","plains","lake","river","mountains","hills"]
const DIR := "res://data/land/"
var cache := {}
var missing := {}
var base := PackedByteArray()

func path(id: Vector2i) -> String:
	return DIR+"%d_%d.geo"%[id.x,id.y]

func overview() -> PackedByteArray:
	if base.is_empty():
		base=FileAccess.get_file_as_bytes(DIR+"base.geo").decompress(7200*3600*2,FileAccess.COMPRESSION_DEFLATE)
	return base

func block(id:Vector2i,j:int) -> PackedByteArray:
	var key:=Vector3i(id.x,id.y,j)
	if cache.has(key): return cache[key]
	if missing.has(id):return PackedByteArray()
	var f:=FileAccess.open(path(id),FileAccess.READ)
	if not f:
		missing[id]=true
		return PackedByteArray()
	f.seek(j*4)
	var start:=f.get_32()
	var length:=f.get_32()-start
	f.seek(start)
	var data:=f.get_buffer(length).decompress(432000,FileAccess.COMPRESSION_DEFLATE)
	if cache.size()>=48:cache.erase(cache.keys()[0])
	cache[key]=data
	return data

func tile(id:Vector2i) -> ImageTexture:
	var f:=FileAccess.open(path(id),FileAccess.READ)
	if not f:return null
	var pos:=f.get_buffer(244)
	var data:=PackedByteArray()
	for j in 60:
		var n:=pos.decode_u32(4*j+4)-pos.decode_u32(4*j)
		data.append_array(f.get_buffer(n).decompress(432000,FileAccess.COMPRESSION_DEFLATE))
	if data.size()!=25920000:return null
	return ImageTexture.create_from_image(Image.create_from_data(3600,3600,false,Image.FORMAT_RG8,data))

func sample(p:Vector2) -> Vector2i:
	var uv:Vector2=(p/SCALE).clamp(Vector2.ZERO,Vector2(.999999,.999999))
	var pixel:=Vector2i(uv*GRID*3600.0)
	var j:=int(pixel.y/60)%60
	var buf:=block(Vector2i(uv*GRID),j)
	if buf.size()==432000:
		var offset:=((pixel.y%60)*3600+pixel.x%3600)*2
		return Vector2i(buf[offset],buf[offset+1])
	var idx:=(int(uv.y*3600)*7200+int(uv.x*7200))*2
	var coarse:=overview()
	if idx+1>=coarse.size():return Vector2i.ZERO
	return Vector2i(coarse[idx],coarse[idx+1])

func describe(p:Vector2) -> Dictionary:
	var cell:=sample(p)
	var m:=roundi(pow(maxi(cell.x-14,0)/2.5,2)) if cell.x>=14 else (cell.x-14)*38
	return {"kind":TYPES[cell.y],"meters":0 if cell.y==0 else m}
