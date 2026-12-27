-- TDMacro.lua : TD Macro (satu file, sudah termasuk GUI) (record/play, auto join, auto restart/leave)
--================ CONFIG ================
local SCRIPT_URL = "https://raw.githubusercontent.com/ambaridhoo77-netizen/Test-/main/TDMacro.lua" -- isi link raw file ini kalau sudah diupload
local CONFIG = {
	MoneyNames = { "money", "cash", "yen", "gold", "coins" }, -- nama nilai uang dalam match
	EndWords = { "victory", "defeat", "game over", "you win", "you lose" }, -- teks layar hasil
	StartDelay = 6,   -- detik sebelum auto play / auto join
	EndDelay = 4,     -- detik sebelum restart / leave
	PlaceRadius = 6,  -- jarak (stud) untuk mengenali unit yang baru ditaruh
}
--========================================

local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local G = getgenv()

if not game:IsLoaded() then game.Loaded:Wait() end
assert(hookmetamethod and getnamecallmethod and checkcaller, "Executor tidak mendukung hookmetamethod")

if G.TDM_Kill then G.TDM_Kill() end
local alive = true

local UI = (function()
-- ui.lua : library GUI buatan sendiri (tanpa Rayfield/Orion)
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

local UI = {}

local C = {
	bg = Color3.fromRGB(18, 20, 28), panel = Color3.fromRGB(28, 31, 43),
	item = Color3.fromRGB(39, 43, 59), accent = Color3.fromRGB(99, 132, 255),
	on = Color3.fromRGB(64, 200, 130), text = Color3.fromRGB(235, 238, 250),
	dim = Color3.fromRGB(150, 156, 180),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end

local function label(parent, props)
	local base = { BackgroundTransparency = 1, TextColor3 = C.text, Font = Enum.Font.Gotham,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end

local function button(parent, props)
	local base = { BackgroundColor3 = C.item, TextColor3 = C.text, Font = Enum.Font.GothamMedium,
		TextSize = 12, AutoButtonColor = true, BorderSizePixel = 0 }
	for k, v in pairs(props) do base[k] = v end
	local b = new("TextButton", base, parent)
	corner(b)
	return b
end

function UI.Window(title)
	local gui = new("ScreenGui", { Name = "TDMacroUI", ResetOnSpawn = false, DisplayOrder = 999 })
	local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok then gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end

	local main = new("Frame", { Size = UDim2.fromOffset(430, 300), Position = UDim2.new(0.5, -215, 0.5, -150),
		BackgroundColor3 = C.bg, BorderSizePixel = 0 }, gui)
	corner(main, 10)
	new("UIStroke", { Color = C.accent, Transparency = 0.5 }, main)

	local top = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Active = true }, main)
	label(top, { Text = title, Font = Enum.Font.GothamBold, TextSize = 14,
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0) })
	local close = button(top, { Text = "X", Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -32, 0, 6) })
	local mini = button(top, { Text = "-", Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, -62, 0, 6) })

	-- tombol bulat untuk membuka lagi (berguna di HP)
	local bubble = button(gui, { Text = "TD", Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(10, 120),
		BackgroundColor3 = C.accent, Visible = false })
	bubble:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 22)

	local function toggleShow()
		main.Visible = not main.Visible
		bubble.Visible = not main.Visible
	end
	mini.MouseButton1Click:Connect(toggleShow)
	bubble.MouseButton1Click:Connect(toggleShow)

	local conns = {}
	local drag, from, start
	table.insert(conns, top.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, from, start = true, i.Position, main.Position
		end
	end))
	table.insert(conns, UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - from
			main.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
		end
	end))
	table.insert(conns, UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = false
		end
	end))
	table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
		if not gp and i.KeyCode == Enum.KeyCode.RightControl then toggleShow() end
	end))

	local side = new("Frame", { Size = UDim2.new(0, 90, 1, -42), Position = UDim2.fromOffset(8, 34),
		BackgroundTransparency = 1 }, main)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, side)
	local body = new("Frame", { Size = UDim2.new(1, -114, 1, -42), Position = UDim2.fromOffset(106, 34),
		BackgroundColor3 = C.panel, BorderSizePixel = 0 }, main)
	corner(body, 8)

	local Window = { Gui = gui }
	local tabs = {}

	function Window:Destroy()
		for _, c in ipairs(conns) do c:Disconnect() end
		gui:Destroy()
	end
	function Window:OnClose(fn)
		close.MouseButton1Click:Connect(function() fn(); self:Destroy() end)
	end

	function Window:Tab(name)
		local btn = button(side, { Text = name, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = #tabs })
		local page = new("ScrollingFrame", { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6),
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, Visible = #tabs == 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, body)
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, page)
		table.insert(tabs, { btn = btn, page = page })
		if #tabs == 1 then btn.BackgroundColor3 = C.accent end
		btn.MouseButton1Click:Connect(function()
			for _, t in ipairs(tabs) do
				t.page.Visible = t.page == page
				t.btn.BackgroundColor3 = (t.page == page) and C.accent or C.item
			end
		end)

		local Tab, order = {}, 0
		local function nextOrder() order += 1; return order end

		function Tab:Label(text)
			local l = label(page, { Text = text, TextColor3 = C.dim, TextWrapped = true, LayoutOrder = nextOrder(),
				Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
			return { Set = function(_, v) l.Text = v end }
		end

		function Tab:Button(text, fn)
			local b = button(page, { Text = text, Size = UDim2.new(1, -6, 0, 28), LayoutOrder = nextOrder() })
			b.MouseButton1Click:Connect(function() task.spawn(fn) end)
			return { Set = function(_, v) b.Text = v end }
		end

		function Tab:Toggle(text, default, fn)
			local state = default and true or false
			local b = button(page, { Size = UDim2.new(1, -6, 0, 28), LayoutOrder = nextOrder() })
			local function paint()
				b.Text = text .. (state and "  [ON]" or "  [OFF]")
				b.BackgroundColor3 = state and C.on or C.item
			end
			paint()
			local T = {}
			function T:Set(v, silent)
				state = v; paint()
				if not silent then task.spawn(fn, v) end
			end
			b.MouseButton1Click:Connect(function() T:Set(not state) end)
			return T
		end

		function Tab:Input(placeholder, default, fn)
			local box = new("TextBox", { Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = C.item, TextColor3 = C.text,
				PlaceholderText = placeholder, Text = default or "", Font = Enum.Font.Gotham, TextSize = 12,
				ClearTextOnFocus = false, BorderSizePixel = 0, LayoutOrder = nextOrder() }, page)
			corner(box)
			box.FocusLost:Connect(function() fn(box.Text) end)
		end

		function Tab:Log(max)
			local lines = {}
			local l = self:Label("(belum ada log)")
			return {
				Add = function(_, t)
					table.insert(lines, 1, t)
					lines[(max or 60) + 1] = nil
					l:Set(table.concat(lines, "\n"))
				end,
			}
		end

		return Tab
	end

	return Window
end

return UI
end)()

--============ SIMPAN DATA ============
local FILE = "TDMacro/" .. game.GameId .. ".json"
local data = { actions = {}, joins = {}, macros = {}, set = { macro = "default" } }
if isfolder and not isfolder("TDMacro") then makefolder("TDMacro") end
if isfile and isfile(FILE) then
	local ok, d = pcall(function() return Http:JSONDecode(readfile(FILE)) end)
	if ok then
		for k, v in pairs(d) do data[k] = v end
	end
end
local function save() if writefile then writefile(FILE, Http:JSONEncode(data)) end end

--============ UI ============
local win = UI.Window("TD Macro")
local tSetup, tMacro, tAuto, tLog = win:Tab("Ajari"), win:Tab("Macro"), win:Tab("Auto"), win:Tab("Log")
local logger = tLog:Log(60)
local status = tMacro:Label("Status: diam")
local function log(s) logger:Add(os.date("%H:%M:%S ") .. s); print("[TDM] " .. s) end

--============ UTIL ============
local function pathOf(inst)
	local p = {}
	while inst and inst ~= game do
		table.insert(p, 1, inst.Name)
		inst = inst.Parent
	end
	return p
end
local function resolve(path)
	local cur = game
	for i, name in ipairs(path) do
		local nxt = cur:FindFirstChild(name)
		if not nxt and i == 1 then
			local ok, s = pcall(game.GetService, game, name)
			nxt = ok and s or nil
		end
		if not nxt then return nil end
		cur = nxt
	end
	return cur
end

local function getMoney()
	local function match(name)
		name = name:lower()
		for _, n in ipairs(CONFIG.MoneyNames) do
			if name == n then return true end
		end
		return false
	end
	for name, v in pairs(LP:GetAttributes()) do
		if type(v) == "number" and match(name) then return v end
	end
	for _, o in ipairs(LP:GetDescendants()) do
		if (o:IsA("IntValue") or o:IsA("NumberValue")) and match(o.Name) then return o.Value end
	end
end

local function findPos(v, depth)
	local t = typeof(v)
	if t == "Vector3" then return v end
	if t == "CFrame" then return v.Position end
	if t == "table" and (depth or 0) < 4 then
		for _, x in pairs(v) do
			local p = findPos(x, (depth or 0) + 1)
			if p then return p end
		end
	end
end
local function flat(a, b) return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end

--============ MAP ============
-- cari permukaan map di bawah posisi (ghost/preview dan karakter diabaikan)
local function ground(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then table.insert(ignore, plr.Character) end
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
	if hit then return { name = hit.Instance.Name, y = hit.Position.Y } end
end

-- seberapa cocok macro dengan map sekarang (0 sampai 1)
local function fit(m)
	if not m or m.placeId ~= game.PlaceId then return 0 end
	local total, good = 0, 0
	for _, s in ipairs(m.steps) do
		if s.kind == "Place" and s.ground then
			total += 1
			local g = ground(Vector3.new(s.pos[1], s.pos[2], s.pos[3]))
			if g and g.name == s.ground.name and math.abs(g.y - s.ground.y) < 1 then good += 1 end
		end
	end
	return total > 0 and good / total or 0
end

-- macro terpilih diutamakan; kalau tidak cocok, cari macro lain yang cocok
local function pickMacro()
	local best, score = data.set.macro, fit(data.macros[data.set.macro])
	for name, m in pairs(data.macros) do
		local f = fit(m)
		if f > score then best, score = name, f end
	end
	if score >= 0.7 then return best end
end

--============ TOWER ============
local towers = {} -- [nomor] = { model, pos, folder }

local function isTaken(m)
	for _, t in pairs(towers) do
		if t.model == m then return true end
	end
	return false
end

-- pantau model baru di sekitar posisi (panggilan terbaru diprioritaskan)
local watchers = {}
local spawnConn = workspace.DescendantAdded:Connect(function(m)
	if #watchers == 0 or not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then return end
	task.delay(0.15, function()
		if not m.Parent or isTaken(m) then return end
		local p = m:GetPivot().Position
		for i = #watchers, 1, -1 do
			local w = watchers[i]
			if not w.found and flat(p, w.pos) <= CONFIG.PlaceRadius then
				w.found = m
				towers[w.idx] = { model = m, pos = w.pos, folder = m.Parent }
				return
			end
		end
	end)
end)
local function watchSpawn(pos, idx)
	local w = { pos = pos, idx = idx }
	table.insert(watchers, w)
	return function(timeout)
		local t0 = os.clock()
		while not w.found and os.clock() - t0 < timeout do task.wait(0.1) end
		local i = table.find(watchers, w)
		if i then table.remove(watchers, i) end
		return w.found
	end
end

-- beberapa game mengganti model saat upgrade, jadi cari ulang berdasarkan posisi
local function towerModel(idx)
	local t = towers[idx]
	if not t then return nil end
	if t.model.Parent then return t.model end
	if t.folder and t.folder.Parent then
		for _, m in ipairs(t.folder:GetChildren()) do
			if m:IsA("Model") and not isTaken(m) and flat(m:GetPivot().Position, t.pos) <= CONFIG.PlaceRadius then
				t.model = m
				return m
			end
		end
	end
end

local function idKeys(m)
	local keys = {}
	for k, v in pairs(m:GetAttributes()) do
		if k:lower():find("id") then keys["attr:" .. k] = v end
	end
	for _, c in ipairs(m:GetChildren()) do
		if c:IsA("ValueBase") and c.Name:lower():find("id") then keys["val:" .. c.Name] = c.Value end
	end
	keys.name = m.Name
	return keys
end

local function findRef(v)
	for idx in pairs(towers) do
		local m = towerModel(idx)
		if m then
			if typeof(v) == "Instance" then
				if v == m or v:IsDescendantOf(m) then
					local sub, cur = {}, v
					while cur ~= m do table.insert(sub, 1, cur.Name); cur = cur.Parent end
					return { T = "tower", i = idx, kind = "inst", sub = sub }
				end
			elseif type(v) == "string" or type(v) == "number" then
				for kind, val in pairs(idKeys(m)) do
					if val == v then
						local unique = true
						if kind == "name" then
							for j in pairs(towers) do
								local o = j ~= idx and towerModel(j)
								if o and o.Name == v then unique = false end
							end
						end
						if unique then return { T = "tower", i = idx, kind = kind } end
					end
				end
			end
		end
	end
end

--============ ENCODE / DECODE argumen ============
local function encode(v, refs)
	if refs then
		local r = findRef(v)
		if r then return r end
	end
	local t = typeof(v)
	if t == "Vector3" then return { T = "v3", v.X, v.Y, v.Z } end
	if t == "CFrame" then return { T = "cf", v:GetComponents() } end
	if t == "Color3" then return { T = "c3", v.R, v.G, v.B } end
	if t == "Instance" then return { T = "inst", p = pathOf(v) } end
	if t == "EnumItem" then return { T = "enum", e = tostring(v.EnumType), n = v.Name } end
	if t == "table" then
		local pairsList = {}
		for k, x in pairs(v) do table.insert(pairsList, { k = k, v = encode(x, refs) }) end
		return { T = "tbl", list = pairsList }
	end
	return v
end

local function decode(v)
	if type(v) ~= "table" then return v end
	-- JSON menyimpan angka berurutan sebagai key "1","2",...
	local function n(i) return v[i] or v[tostring(i)] end
	if v.T == "v3" then return Vector3.new(n(1), n(2), n(3)) end
	if v.T == "cf" then
		local c = {}
		for i = 1, 12 do c[i] = n(i) end
		return CFrame.new(table.unpack(c))
	end
	if v.T == "c3" then return Color3.new(n(1), n(2), n(3)) end
	if v.T == "inst" then return resolve(v.p) end
	if v.T == "enum" then return Enum[v.e:gsub("^Enum%.", "")][v.n] end
	if v.T == "tbl" then
		local out = {}
		for _, kv in ipairs(v.list) do out[kv.k] = decode(kv.v) end
		return out
	end
	if v.T == "tower" then
		local m = towerModel(v.i)
		if not m then return nil end
		if v.kind == "inst" then
			local cur = m
			for _, name in ipairs(v.sub or {}) do cur = cur and cur:FindFirstChild(name) end
			return cur
		end
		return idKeys(m)[v.kind]
	end
end
-- tabel T="v3"/"cf" dengan key campuran tidak valid di JSON, jadi ubah ke key string
local function jsonSafe(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do
		if v.T then out[tostring(k)] = jsonSafe(x) else out[k] = jsonSafe(x) end
	end
	return out
end

local function packCall(remote, method, args, refs)
	local enc = {}
	for i = 1, args.n do enc[tostring(i)] = jsonSafe(encode(args[i], refs)) end
	return { path = pathOf(remote), method = method, n = args.n, args = enc }
end

local function fire(call)
	local remote = resolve(call.path)
	if not remote then return log("Remote tidak ditemukan: " .. table.concat(call.path, ".")) end
	local args = {}
	for i = 1, call.n do args[i] = decode(call.args[tostring(i)]) end
	task.spawn(function()
		local ok, err = pcall(function()
			if call.method == "InvokeServer" then
				remote:InvokeServer(table.unpack(args, 1, call.n))
			else
				remote:FireServer(table.unpack(args, 1, call.n))
			end
		end)
		if not ok then log("Error: " .. tostring(err)) end
	end)
end

--============ KLASIFIKASI AKSI ============
local COMMANDS = { "place", "spawn", "summon", "deploy", "upgrade", "sell", "remove", "start", "skip",
	"vote", "retry", "replay", "restart", "leave", "lobby", "teleport", "return" }
local function isCommand(s)
	s = s:lower()
	for _, w in ipairs(COMMANDS) do
		if s:find(w, 1, true) then return true end
	end
	return false
end

local function classify(path, args)
	local key = table.concat(path, "\0")
	for name, a in pairs(data.actions) do
		if table.concat(a.path, "\0") == key and a.n == args.n then
			local ok = true
			for i = 1, args.n do
				if typeof(args[i]) ~= a.types[i] then ok = false break end
				local s = a.cmds[tostring(i)]
				if s and args[i] ~= s then ok = false break end
			end
			if ok then return name end
		end
	end
end

--============ HOOK ============
local learning, noise, captured, onCaptured
local recording, playing, recStart = false, false, 0

local function noiseKey(remote, args)
	return remote:GetFullName() .. "|" .. (type(args[1]) == "string" and args[1] or "")
end

local function record(kind, remote, method, args)
	local m = data.macros[data.set.macro]
	local act = { kind = kind, t = os.clock() - recStart }
	local before = getMoney()
	if kind == "Place" then
		local pos = findPos({ table.unpack(args, 1, args.n) })
		if not pos then return end
		m.towerCount += 1
		act.tower, act.pos = m.towerCount, { pos.X, pos.Y, pos.Z }
		act.call = packCall(remote, method, args, false)
		act.ground = ground(pos)
		local wait = watchSpawn(pos, act.tower)
		table.insert(m.steps, act)
		task.spawn(function()
			local model = wait(6)
			if not model then
				local i = table.find(m.steps, act)
				if i then table.remove(m.steps, i) end
			else
				act.confirmed, act.unit = true, model.Name
				log(("PLACE #%d %s @ (%.1f, %.1f, %.1f)"):format(act.tower, act.unit, pos.X, pos.Y, pos.Z))
			end
			save()
		end)
	else
		act.call = packCall(remote, method, args, kind == "Upgrade" or kind == "Sell")
		table.insert(m.steps, act)
		if kind == "Upgrade" or kind == "Sell" then
			local function ref(v)
				if type(v) ~= "table" then return nil end
				if v.T == "tower" then return v.i end
				for _, x in pairs(v) do
					local r = ref(x)
					if r then return r end
				end
			end
			act.tower = ref(act.call.args)
			local t = act.tower and towers[act.tower]
			if t then
				log(("%s #%d @ (%.1f, %.1f, %.1f)"):format(kind:upper(), act.tower, t.pos.X, t.pos.Y, t.pos.Z))
			else
				log(kind:upper() .. ": unit tidak dikenali (mungkin ditaruh sebelum record)")
			end
		else
			log(kind:upper() .. " direkam")
		end
		save()
	end
	if before and (kind == "Place" or kind == "Upgrade") then
		task.delay(0.8, function()
			local after = getMoney()
			if after and before > after then act.cost = before - after; save() end
		end)
	end
end

local function autoDetect(remote, method, args)
	local list = { table.unpack(args, 1, args.n) }
	if findPos(list) then return record("Place", remote, method, args) end
	local function hasTower(v, depth)
		if findRef(v) then return true end
		if type(v) == "table" and depth < 4 then
			for _, x in pairs(v) do
				if hasTower(x, depth + 1) then return true end
			end
		end
		return false
	end
	for i = 1, args.n do
		if hasTower(args[i], 0) then
			local m = data.macros[data.set.macro]
			record("Upgrade", remote, method, args)
			local act = m.steps[#m.steps]
			task.delay(1.5, function()
				-- unit hilang setelah dipanggil berarti dijual
				if act.tower and not towerModel(act.tower) then
					act.kind = "Sell"
					log("SELL #" .. act.tower)
					save()
				end
			end)
			return
		end
	end
	-- start / skip wave
	local text = remote.Name:lower()
	for i = 1, args.n do
		if type(args[i]) == "string" then text = text .. " " .. args[i]:lower() end
	end
	if text:find("skip") or text:find("start") or text:find("ready") then
		record("Start", remote, method, args)
	end
end

-- tombol Skip / Retry / Leave dikenali sendiri saat kamu menekannya sekali
local function remember(remote, method, args)
	local text = remote.Name
	for i = 1, args.n do
		if type(args[i]) == "string" then text = text .. " " .. args[i] end
	end
	text = text:lower():gsub("[%s_%-]", "")
	local function has(...)
		for _, w in ipairs({ ... }) do
			if text:find(w, 1, true) then return true end
		end
	end
	local key = has("retry", "replay", "restart", "playagain") and "Restart"
		or has("leave", "tolobby", "returnlobby") and "Leave"
		or has("skip", "votestart", "startgame", "startmatch", "startwave") and "Start"
	if not key or data.actions[key] then return end
	local types, cmds = {}, {}
	for i = 1, args.n do
		types[i] = typeof(args[i])
		if type(args[i]) == "string" and isCommand(args[i]) then cmds[tostring(i)] = args[i] end
	end
	data.actions[key] = { path = pathOf(remote), n = args.n, types = types, cmds = cmds,
		call = packCall(remote, method, args, false) }
	save()
	log(key .. " sudah dikenali")
end

local function onCall(remote, method, args)
	if not alive then return end
	if noise then noise[noiseKey(remote, args)] = true; return end
	if learning then
		if not captured.ignore[noiseKey(remote, args)] then
			local raw = {}
			for i = 1, args.n do raw[i] = args[i] end
			raw.n = args.n
			table.insert(captured.list, { remote = remote, method = method, args = raw, t = os.clock() })
			log("Tertangkap: " .. remote.Name)
			if onCaptured then onCaptured() end
		end
		return
	end
	remember(remote, method, args)
	if recording then
		local kind = classify(pathOf(remote), args)
		if kind then
			record(kind, remote, method, args)
		else
			autoDetect(remote, method, args)
		end
	end
end

G.TDM_OnCall = onCall
if not G.TDM_Hooked then
	G.TDM_Hooked = true
	local old
	old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
		local method = getnamecallmethod()
		if (method == "FireServer" or method == "InvokeServer") and not checkcaller() and G.TDM_OnCall then
			task.defer(G.TDM_OnCall, self, method, table.pack(...))
		end
		return old(self, ...)
	end))
end

--============ TAB AJARI ============
tSetup:Label("Klik tombol, tunggu tulisan LAKUKAN, kerjakan aksinya di game, lalu klik tombol itu lagi.")
local learnButtons = {}

local function saveJoin(key)
	local seq, list = { placeId = game.PlaceId, steps = {} }, captured.list
	for i, c in ipairs(list) do
		local call = packCall(c.remote, c.method, c.args, false)
		call.delay = i == 1 and 0 or (c.t - list[i - 1].t)
		table.insert(seq.steps, call)
	end
	data.joins[key] = seq
	save()
end

local function learn(key, title, isJoin)
	if noise then return end
	local btn = learnButtons[key]
	if learning and learning ~= key then return log("Selesaikan dulu: " .. learning) end
	if not learning then
		if recording then return log("Stop record dulu") end
		noise = {}
		btn:Set("Tunggu... jangan klik apa pun")
		task.wait(2.5)
		captured = { ignore = noise, list = {} }
		noise, learning = nil, key
		onCaptured = isJoin and function() saveJoin(key) end or nil
		btn:Set("LAKUKAN " .. title .. ", lalu klik di sini")
		return
	end
	learning, onCaptured = nil, nil
	btn:Set("Ajari " .. title)
	local list = captured.list
	if #list == 0 then return log("Tidak ada remote tertangkap untuk " .. title) end
	if isJoin then
		log(title .. " disimpan (" .. #list .. " langkah)")
	else
		local pick = list[#list]
		if key == "Place" then
			pick = nil
			for _, c in ipairs(list) do
				if findPos({ table.unpack(c.args, 1, c.args.n) }) then pick = c end
			end
			if not pick then return log("Tidak ada remote berisi posisi") end
		end
		local types, cmds = {}, {}
		for i = 1, pick.args.n do
			types[i] = typeof(pick.args[i])
			if type(pick.args[i]) == "string" and isCommand(pick.args[i]) then cmds[tostring(i)] = pick.args[i] end
		end
		data.actions[key] = { path = pathOf(pick.remote), n = pick.args.n, types = types, cmds = cmds,
			call = packCall(pick.remote, pick.method, pick.args, false) }
		log(title .. " = " .. pick.remote:GetFullName())
	end
	save()
end

for _, d in ipairs({
	{ "Place", "Place" }, { "Upgrade", "Upgrade" }, { "Sell", "Sell" }, { "Start", "Start/Skip" },
	{ "Restart", "Restart" }, { "Leave", "Leave" },
	{ "Story", "Join Story", true }, { "Challenge", "Join Challenge", true }, { "Raid", "Join Raid", true },
}) do
	learnButtons[d[1]] = tSetup:Button("Ajari " .. d[2], function() learn(d[1], d[2], d[3]) end)
end

--============ MARKER posisi ============
local markers = {}
local function clearMarkers()
	for _, p in ipairs(markers) do p:Destroy() end
	markers = {}
end
local function showMarkers()
	clearMarkers()
	local m = data.macros[data.set.macro]
	if not m then return end
	for _, s in ipairs(m.steps) do
		if s.kind == "Place" then
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size, p.Shape, p.Material = Vector3.new(1, 1, 1), Enum.PartType.Ball, Enum.Material.Neon
			p.Color, p.Position = Color3.fromRGB(99, 132, 255), Vector3.new(s.pos[1], s.pos[2] + 1, s.pos[3])
			local bb = Instance.new("BillboardGui", p)
			bb.Size, bb.StudsOffset, bb.AlwaysOnTop = UDim2.fromOffset(90, 20), Vector3.new(0, 2, 0), true
			local tl = Instance.new("TextLabel", bb)
			tl.Size, tl.BackgroundTransparency, tl.TextColor3 = UDim2.fromScale(1, 1), 1, Color3.new(1, 1, 1)
			tl.TextStrokeTransparency, tl.Text = 0, "#" .. s.tower .. " " .. (s.unit or "")
			p.Parent = workspace.CurrentCamera
			table.insert(markers, p)
		end
	end
end

--============ PLAY ============
local playId = 0
local function stopPlay() playId += 1; playing = false end

local function play()
	local m = data.macros[data.set.macro]
	if not m or #m.steps == 0 then return log("Macro kosong") end
	if recording or playing then return end
	playId += 1
	local id = playId
	playing, towers = true, {}
	local t0 = os.clock()
	local function ok() return alive and id == playId end

	for i, s in ipairs(m.steps) do
		while ok() and os.clock() - t0 < s.t do task.wait(0.1) end
		if s.cost then
			local w = os.clock()
			while ok() and (getMoney() or math.huge) < s.cost and os.clock() - w < 300 do task.wait(0.25) end
		end
		if not ok() then break end
		status:Set(("Play %d/%d: %s %s"):format(i, #m.steps, s.kind, s.tower and ("#" .. s.tower) or ""))
		if s.kind == "Place" then
			local pos = Vector3.new(s.pos[1], s.pos[2], s.pos[3])
			local tries = 0
			repeat
				local wait = watchSpawn(pos, s.tower)
				fire(s.call)
				local model = wait(1.5)
				tries += 1
				if model then break end
				task.wait(1)
			until not ok() or not s.confirmed or tries >= 60
		elseif (s.kind == "Upgrade" or s.kind == "Sell") and s.tower then
			if towerModel(s.tower) then
				fire(s.call)
				if s.kind == "Sell" then task.wait(0.3); towers[s.tower] = nil end
			else
				log("Lewati " .. s.kind .. " #" .. s.tower .. " (unit tidak ada)")
			end
		elseif s.kind ~= "Upgrade" and s.kind ~= "Sell" then
			fire(s.call)
		end
		task.wait(0.25)
	end
	if id == playId then playing = false; status:Set("Status: macro selesai") end
end

--============ TAB MACRO ============
tMacro:Label("Tekan Record / Play tepat saat match mulai.")
local activeLabel = tMacro:Label("Macro aktif: " .. data.set.macro)
local function useMacro(name)
	data.set.macro = name
	activeLabel:Set("Macro aktif: " .. name)
	save()
end
local typedName = ""
tMacro:Input("Ketik nama macro di sini", "", function(v)
	typedName = v:match("^%s*(.-)%s*$")
end)
tMacro:Button("Save Macro", function()
	if typedName == "" then return log("Isi nama macro dulu") end
	if recording or playing then return log("Matikan Record / Play dulu") end
	local old = data.set.macro
	local m = data.macros[old]
	if not m or #m.steps == 0 then return log("Belum ada rekaman untuk disimpan") end
	data.macros[typedName] = m
	if old == "default" and typedName ~= old then data.macros[old] = nil end
	useMacro(typedName)
	log("Macro disimpan: " .. typedName)
end)
tMacro:Button("Load Macro (sesuai nama)", function()
	if recording or playing then return end
	if not data.macros[typedName] then return log("Macro tidak ada: " .. typedName) end
	useMacro(typedName)
	log("Macro dimuat: " .. typedName)
end)
local recToggle
recToggle = tMacro:Toggle("Record", false, function(v)
	if v then
		if playing or learning or noise then
			recToggle:Set(false, true)
			return log("Matikan Play / Ajari dulu")
		end
		towers, recStart, recording = {}, os.clock(), true
		useMacro("default")
		data.macros[data.set.macro] = { steps = {}, towerCount = 0, placeId = game.PlaceId }
		status:Set("Status: merekam " .. data.set.macro)
	elseif recording then
		recording = false
		save()
		status:Set("Status: tersimpan " .. #data.macros[data.set.macro].steps .. " langkah")
	end
end)
tMacro:Button("Play", play)
tMacro:Button("Stop", function() stopPlay(); status:Set("Status: stop") end)
tMacro:Button("Tampilkan posisi", showMarkers)
tMacro:Button("Sembunyikan posisi", clearMarkers)

tMacro:Button("Ganti macro (berikutnya)", function()
	if recording or playing then return end
	local names = {}
	for name in pairs(data.macros) do table.insert(names, name) end
	table.sort(names)
	if #names == 0 then return log("Belum ada macro") end
	local i = table.find(names, data.set.macro) or 0
	useMacro(names[i % #names + 1])
end)
tMacro:Button("Hapus macro aktif", function()
	if recording or playing then return end
	data.macros[data.set.macro] = nil
	clearMarkers()
	save()
	log("Macro " .. data.set.macro .. " dihapus")
end)
tMacro:Button("Export (salin ke clipboard)", function()
	local m = data.macros[data.set.macro]
	if not m or not setclipboard then return log("Tidak bisa export") end
	setclipboard(Http:JSONEncode(m))
	log("Macro disalin")
end)
tMacro:Input("Import: tempel link raw / JSON", "", function(v)
	if v == "" or recording or playing then return end
	local ok, m = pcall(function()
		if v:find("^https?://") then v = game:HttpGet(v) end
		return Http:JSONDecode(v)
	end)
	if not ok or type(m) ~= "table" or type(m.steps) ~= "table" then return log("Data import tidak valid") end
	data.macros[data.set.macro] = m
	save()
	log("Macro diimport ke " .. data.set.macro)
end)

--============ TAB AUTO ============
local joinToggles = {}
local function setting(tab, key, text, after)
	return tab:Toggle(text, data.set[key], function(v)
		data.set[key] = v
		if after then after(v) end
		save()
	end)
end
for _, mode in ipairs({ "Story", "Challenge", "Raid" }) do
	joinToggles[mode] = tAuto:Toggle("Auto Join " .. mode, data.set.join == mode, function(v)
		data.set.join = v and mode or nil
		if v then
			for other, t in pairs(joinToggles) do
				if other ~= mode then t:Set(false, true) end
			end
		end
		save()
	end)
end
setting(tAuto, "autoPlay", "Auto Play Macro")
setting(tAuto, "autoMap", "Auto Pilih Macro sesuai Map")
setting(tAuto, "autoSkip", "Auto Start / Skip Wave")
local tRestart, tLeave
tRestart = setting(tAuto, "restart", "Auto Restart", function(v)
	if v then data.set.leave = false; tLeave:Set(false, true) end
end)
tLeave = setting(tAuto, "leave", "Auto Leave", function(v)
	if v then data.set.restart = false; tRestart:Set(false, true) end
end)

--============ LOOP OTOMATIS ============
local function visible(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and o:IsA("LayerCollector") and o.Enabled
end
local function matchEnded()
	local pg = LP:FindFirstChild("PlayerGui")
	if not pg then return false end
	for _, o in ipairs(pg:GetDescendants()) do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.TextTransparency < 1 then
			local text = o.Text:lower()
			for _, w in ipairs(CONFIG.EndWords) do
				if text:find(w, 1, true) and visible(o) then return true end
			end
		end
	end
	return false
end

task.spawn(function()
	local loaded, lastJoin, lastEndFire = os.clock(), 0, 0
	local ran, ended, lastSkip = false, false, 0
	while alive do
		task.wait(1)
		local busy = recording or learning or noise
		local now = os.clock()
		local isEnd = matchEnded()
		if isEnd then
			if not ended then
				ended = true
				stopPlay()
				if recording then recToggle:Set(false) end
				log("Match selesai")
				lastEndFire = now - 15 + CONFIG.EndDelay
			end
			local key = data.set.restart and "Restart" or data.set.leave and "Leave"
			if key and data.actions[key] and now - lastEndFire >= 15 then
				lastEndFire = now
				fire(data.actions[key].call)
				log("Auto " .. key)
			end
		else
			if ended then ended, ran, loaded = false, false, now; towers = {} end
			local m = data.macros[data.set.macro]
			if not busy and data.set.autoPlay and not ran and now - loaded >= CONFIG.StartDelay then
				local name = data.set.macro
				if data.set.autoMap then name = pickMacro() end
				if name and data.macros[name] and data.macros[name].placeId == game.PlaceId then
					ran = true
					useMacro(name)
					task.spawn(play)
				end
			end
			if not busy and data.set.autoSkip and data.actions.Start and m and m.placeId == game.PlaceId
				and now - loaded >= CONFIG.StartDelay and now - lastSkip >= 5 then
				lastSkip = now
				fire(data.actions.Start.call)
			end
			local join = data.set.join and data.joins[data.set.join]
			if not busy and join and join.placeId == game.PlaceId and not playing
				and now - loaded >= CONFIG.StartDelay and now - lastJoin >= 45 then
				lastJoin = now
				log("Auto join " .. data.set.join)
				for _, call in ipairs(join.steps) do
					if not alive or not data.set.join then break end
					task.wait(math.max(call.delay, 0.5))
					fire(call)
				end
			end
		end
	end
end)

--============ TELEPORT & CLOSE ============
local queue = queue_on_teleport or (syn and syn.queue_on_teleport)
if queue and not G.TDM_Queued then
	G.TDM_Queued = true
	queue(('local u = %q if u ~= "" then loadstring(game:HttpGet(u))() elseif isfile and isfile("TDMacro/TDMacro.lua") then loadstring(readfile("TDMacro/TDMacro.lua"))() end'):format(SCRIPT_URL))
end

G.TDM_Kill = function()
	alive, recording, learning, noise = false, false, nil, nil
	stopPlay()
	clearMarkers()
	G.TDM_OnCall = nil
	spawnConn:Disconnect()
	win:Destroy()
end
win:OnClose(function()
	alive, recording = false, false
	stopPlay(); clearMarkers()
	G.TDM_OnCall, G.TDM_Kill = nil, nil
end)

log("Siap. PlaceId " .. game.PlaceId)
