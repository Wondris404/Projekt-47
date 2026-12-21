extends RefCounted

func run() -> int:
	var failed:=0
	var rows := [[48.14375,17.110417,"river"],[27.988,86.925,"mountains"],[46.58,12.25,"mountains"],[49.16,20.13,"mountains"],[35.36,138.73,"mountains"],[-32.65,-70.01,"mountains"],[-3.07,37.35,"mountains"],[0,-30,"sea"],[47.7,-87,"lake"],[-1,33,"lake"],[47,19.4,"plains"],[52.38,4.9,"plains"]]
	for row in rows:
		var p := TerrainSystem.project(row[0],row[1])
		var info:Dictionary=TerrainSystem.relief.describe(p)
		print(row," ",info)
		if info.kind!=row[2]:failed+=1
	for s in [["wheat_farm","NP",27.988,86.925],["steel_mill","US",47.7,-87],["airport","SK",49.16,20.13],["steel_mill","SK",48.14375,17.110417]]:
		var result:=TerrainSystem.can_place(s[0],s[1],TerrainSystem.project(s[2],s[3]))
		print(s," ",result)
		if result.ok:failed+=1
	var total := 0
	for iso in DataLoader.countries:
		var c:Dictionary=DataLoader.countries[iso]
		var pos:=TerrainSystem.project(float(c.lat),float(c.lon))
		if FileAccess.file_exists(TerrainSystem.relief.path(Vector2i(pos/Vector2(1439,719)*Vector2(24,12)))):total+=1
		else:print("Missing ",iso)
	print("COUNTRIES ",total,"/",DataLoader.countries.size()," FAIL ",failed)
	return int(failed>0 or total!=DataLoader.countries.size())
