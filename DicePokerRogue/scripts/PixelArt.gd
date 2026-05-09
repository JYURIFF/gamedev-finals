extends Node
class_name PixelArt

# Generates ImageTexture pixel art sprites procedurally
# All sprites are drawn as pixel grids then scaled up

static func make_texture(pixel_grid: Array, scale: int = 4) -> ImageTexture:
	var h = pixel_grid.size()
	var w = pixel_grid[0].size() if h > 0 else 1
	var img = Image.create(w * scale, h * scale, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		for x in range(w):
			var c = pixel_grid[y][x]
			if c is Color and c.a > 0:
				for dy in range(scale):
					for dx in range(scale):
						img.set_pixel(x * scale + dx, y * scale + dy, c)
	return ImageTexture.create_from_image(img)

# ── Palette helpers ──────────────────────────────────────────
static func rgb(r: int, g: int, b: int, a: int = 255) -> Color:
	return Color(r/255.0, g/255.0, b/255.0, a/255.0)

static func X() -> Color: return Color(0,0,0,0)   # transparent

# ── Sprites ─────────────────────────────────────────────────

static func sprite_sword() -> ImageTexture:
	var X = Color(0,0,0,0)
	var s = rgb(200,200,210)  # blade
	var g = rgb(180,140, 60)  # guard
	var h = rgb(120, 80, 30)  # hilt
	var e = rgb(240,240,255)  # edge
	var grid = [
		[X,X,X,X,X,X,e,X],
		[X,X,X,X,X,e,s,X],
		[X,X,X,X,e,s,s,X],
		[X,X,X,e,s,s,X,X],
		[X,X,e,s,s,X,X,X],
		[X,e,s,s,X,X,X,X],
		[g,g,g,g,g,X,X,X],
		[X,h,X,X,X,X,X,X],
		[X,h,X,X,X,X,X,X],
	]
	return make_texture(grid, 5)

static func sprite_skull() -> ImageTexture:
	var X = Color(0,0,0,0)
	var w = rgb(230,225,215)
	var d = rgb(160,155,145)
	var b = rgb(20,18,15)
	var grid = [
		[X,X,w,w,w,w,X,X],
		[X,w,w,w,w,w,w,X],
		[w,b,b,w,w,b,b,w],
		[w,b,b,w,w,b,b,w],
		[w,w,w,w,w,w,w,w],
		[X,w,w,w,w,w,w,X],
		[X,w,b,w,b,w,b,X],
		[X,X,w,w,w,w,X,X],
	]
	return make_texture(grid, 5)

static func sprite_crown() -> ImageTexture:
	var X = Color(0,0,0,0)
	var g = rgb(255,210, 30)
	var d = rgb(180,140, 10)
	var r = rgb(220, 40, 40)
	var grid = [
		[g,X,g,X,g,X,g,X,g],
		[g,X,g,X,g,X,g,X,g],
		[g,g,g,g,g,g,g,g,g],
		[g,r,g,r,g,r,g,r,g],
		[g,g,g,g,g,g,g,g,g],
		[d,d,d,d,d,d,d,d,d],
	]
	return make_texture(grid, 5)

static func sprite_potion() -> ImageTexture:
	var X = Color(0,0,0,0)
	var r = rgb(220, 50, 50)
	var p = rgb(255,120,120)
	var w = rgb(230,230,240)
	var b = rgb(80, 60, 40)
	var grid = [
		[X,X,b,b,X,X],
		[X,X,b,b,X,X],
		[X,b,r,r,b,X],
		[b,r,p,r,r,b],
		[b,r,r,r,r,b],
		[b,r,r,r,r,b],
		[X,b,r,r,b,X],
		[X,X,b,b,X,X],
	]
	return make_texture(grid, 5)

static func sprite_chest() -> ImageTexture:
	var X = Color(0,0,0,0)
	var b = rgb( 80, 55, 25)
	var l = rgb(140, 95, 40)
	var g = rgb(210,170, 30)
	var y = rgb(255,220, 60)
	var grid = [
		[b,b,b,b,b,b,b,b],
		[b,l,l,l,l,l,l,b],
		[b,l,g,g,g,g,l,b],
		[g,g,g,y,y,g,g,g],
		[b,l,g,g,g,g,l,b],
		[b,l,l,l,l,l,l,b],
		[b,b,b,b,b,b,b,b],
	]
	return make_texture(grid, 5)

static func sprite_shop() -> ImageTexture:
	var X = Color(0,0,0,0)
	var r = rgb(180, 50, 40)
	var w = rgb(230,220,200)
	var b = rgb( 80, 60, 30)
	var g = rgb(200,170, 40)
	var d = rgb(120, 80, 30)
	var grid = [
		[r,r,r,r,r,r,r,r],
		[r,r,r,r,r,r,r,r],
		[w,w,w,w,w,w,w,w],
		[w,g,w,d,d,w,g,w],
		[w,w,w,d,d,w,w,w],
		[w,w,w,d,d,w,w,w],
		[b,b,b,d,d,b,b,b],
		[b,b,b,d,d,b,b,b],
	]
	return make_texture(grid, 5)

static func sprite_campfire() -> ImageTexture:
	var X = Color(0,0,0,0)
	var o = rgb(255,140, 20)
	var y = rgb(255,230, 60)
	var r = rgb(220, 60, 20)
	var b = rgb(100, 70, 30)
	var grid = [
		[X,X,X,y,X,X,X],
		[X,X,y,o,y,X,X],
		[X,y,o,o,o,y,X],
		[X,o,r,o,r,o,X],
		[X,r,r,r,r,r,X],
		[b,b,b,b,b,b,b],
	]
	return make_texture(grid, 5)

static func sprite_question() -> ImageTexture:
	var X = Color(0,0,0,0)
	var p = rgb(160, 80,220)
	var l = rgb(200,140,255)
	var w = rgb(230,220,240)
	var grid = [
		[X,p,p,p,p,X],
		[p,p,X,X,p,p],
		[X,X,X,X,p,p],
		[X,X,p,p,p,X],
		[X,X,p,p,X,X],
		[X,X,X,X,X,X],
		[X,X,p,p,X,X],
		[X,X,p,p,X,X],
	]
	return make_texture(grid, 5)

static func sprite_dice(face: int) -> ImageTexture:
	var X = Color(0,0,0,0)
	var w = rgb(235,228,215)
	var d = rgb( 40, 35, 30)
	var e = rgb(180,170,155)
	# 8x8 dice face
	var grid = []
	for _y in range(8): grid.append([w,w,w,w,w,w,w,w])
	# border
	for x in range(8):
		grid[0][x] = e; grid[7][x] = e
	for y in range(8):
		grid[y][0] = e; grid[y][7] = e

	# Dot positions per face
	var dots = {
		1: [[3,3]],
		2: [[1,1],[5,5]],
		3: [[1,1],[3,3],[5,5]],
		4: [[1,1],[1,5],[5,1],[5,5]],
		5: [[1,1],[1,5],[3,3],[5,1],[5,5]],
		6: [[1,1],[1,5],[3,1],[3,5],[5,1],[5,5]],
	}
	for dot in dots.get(clampi(face,1,6), []):
		grid[dot[0]][dot[1]] = d

	return make_texture(grid, 5)

static func sprite_heart() -> ImageTexture:
	var X = Color(0,0,0,0)
	var r = rgb(220, 40, 55)
	var p = rgb(255,110,120)
	var grid = [
		[X,r,r,X,r,r,X],
		[r,r,p,r,p,r,r],
		[r,r,r,r,r,r,r],
		[r,r,r,r,r,r,r],
		[X,r,r,r,r,r,X],
		[X,X,r,r,r,X,X],
		[X,X,X,r,X,X,X],
	]
	return make_texture(grid, 4)

static func sprite_coin() -> ImageTexture:
	var X = Color(0,0,0,0)
	var g = rgb(220,185, 30)
	var y = rgb(255,225, 80)
	var d = rgb(160,130, 10)
	var grid = [
		[X,g,g,g,g,X],
		[g,g,y,y,g,g],
		[g,y,g,y,g,g],
		[g,y,y,y,g,g],
		[g,g,y,g,g,g],
		[X,g,g,g,g,X],
	]
	return make_texture(grid, 5)

static func sprite_shield() -> ImageTexture:
	var X = Color(0,0,0,0)
	var b = rgb( 60, 90,180)
	var l = rgb(100,140,220)
	var s = rgb(200,210,230)
	var grid = [
		[b,b,b,b,b,b,b],
		[b,l,l,l,l,l,b],
		[b,l,s,l,s,l,b],
		[b,l,l,l,l,l,b],
		[X,b,l,l,l,b,X],
		[X,X,b,l,b,X,X],
		[X,X,X,b,X,X,X],
	]
	return make_texture(grid, 5)

# Enemy sprites
static func sprite_goblin() -> ImageTexture:
	var X = Color(0,0,0,0)
	var g = rgb( 80,150, 60)
	var d = rgb( 50,100, 35)
	var e = rgb(240, 50, 50)
	var t = rgb(220,180, 80)
	var grid = [
		[X,X,g,g,g,X,X],
		[X,g,g,g,g,g,X],
		[g,g,e,g,e,g,g],
		[g,g,g,g,g,g,g],
		[g,t,g,g,g,t,g],
		[X,g,d,d,d,g,X],
		[X,d,X,X,X,d,X],
	]
	return make_texture(grid, 5)

static func sprite_skeleton() -> ImageTexture:
	var X = Color(0,0,0,0)
	var w = rgb(220,215,200)
	var b = rgb( 20, 18, 15)
	var y = rgb(200,195,180)
	var grid = [
		[X,w,w,w,w,X],
		[w,b,b,w,b,w],
		[w,w,w,w,w,w],
		[X,w,w,w,w,X],
		[X,w,X,X,w,X],
		[X,w,w,w,w,X],
		[w,X,X,X,X,w],
		[w,X,X,X,X,w],
	]
	return make_texture(grid, 5)

static func sprite_dragon() -> ImageTexture:
	var X = Color(0,0,0,0)
	var r = rgb(180, 35, 20)
	var d = rgb(120, 20, 10)
	var o = rgb(240,120, 30)
	var y = rgb(255,220, 50)
	var grid = [
		[X,X,r,X,X,r,X],
		[X,r,r,r,r,r,X],
		[r,r,o,r,o,r,r],
		[r,r,r,r,r,r,r],
		[r,d,r,r,r,d,r],
		[X,r,r,d,r,r,X],
		[X,X,r,r,r,X,X],
		[r,X,X,r,X,X,r],
	]
	return make_texture(grid, 5)

static func sprite_lich() -> ImageTexture:
	var X = Color(0,0,0,0)
	var p = rgb(100, 60,180)
	var l = rgb(160,100,240)
	var w = rgb(220,215,210)
	var b = rgb( 20, 15, 25)
	var grid = [
		[X,p,p,p,p,X],
		[p,w,w,w,w,p],
		[p,b,p,p,b,p],
		[p,w,p,p,w,p],
		[p,l,l,l,l,p],
		[X,p,l,l,p,X],
		[X,p,X,X,p,X],
		[p,p,X,X,p,p],
	]
	return make_texture(grid, 5)

static func sprite_void_king() -> ImageTexture:
	var X = Color(0,0,0,0)
	var v = rgb( 30, 10, 60)
	var p = rgb(120, 40,200)
	var l = rgb(180, 80,255)
	var g = rgb(220,180, 30)
	var w = rgb(200,195,210)
	var grid = [
		[X,g,g,g,g,g,g,X],
		[v,v,v,v,v,v,v,v],
		[v,l,v,w,w,v,l,v],
		[v,v,l,v,v,l,v,v],
		[v,v,v,v,v,v,v,v],
		[v,p,v,v,v,v,p,v],
		[v,v,p,p,p,p,v,v],
		[p,v,v,v,v,v,v,p],
		[p,p,v,v,v,v,p,p],
	]
	return make_texture(grid, 6)

static func sprite_card_back() -> ImageTexture:
	var b = rgb( 30, 20, 80)
	var l = rgb( 60, 40,140)
	var p = rgb( 90, 55,160)
	var grid = []
	for y in range(9):
		var row = []
		for x in range(7):
			var c = b
			if (x + y) % 2 == 0: c = l
			if x == 0 or x == 6 or y == 0 or y == 8: c = p
			row.append(c)
		grid.append(row)
	return make_texture(grid, 5)

static func sprite_star_particle() -> ImageTexture:
	var X = Color(0,0,0,0)
	var y = rgb(255,230,80)
	var w = rgb(255,255,200)
	var grid = [
		[X,X,y,X,X],
		[X,X,y,X,X],
		[y,y,w,y,y],
		[X,X,y,X,X],
		[X,X,y,X,X],
	]
	return make_texture(grid, 3)

static func sprite_fire_particle() -> ImageTexture:
	var X = Color(0,0,0,0)
	var r = rgb(220, 60, 20)
	var o = rgb(255,140, 30)
	var y = rgb(255,220, 60)
	var grid = [
		[X,X,y,X,X],
		[X,y,o,y,X],
		[y,o,r,o,y],
		[X,o,r,o,X],
		[X,X,o,X,X],
	]
	return make_texture(grid, 3)
