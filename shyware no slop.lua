--L to toggle ui bruh. all other comments where made by claude or the original devs 
local cloneref = cloneref or function(o) return o end
local function svc(n) return cloneref(game:GetService(n)) end

local Players         = svc("Players")
local TweenService    = svc("TweenService")
local UIS             = svc("UserInputService")
local RunService      = svc("RunService")
local Lighting        = svc("Lighting")
local StarterGui      = svc("StarterGui")
local TextService     = svc("TextService")
local GuiService      = svc("GuiService")
local CoreGui         = svc("CoreGui")
local TextChatService = svc("TextChatService")
local LP              = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G
if genv.shyware and genv.shyware.Destroy then pcall(genv.shyware.Destroy) end

local Shy = { Conns = {}, Modules = {}, Keybind = Enum.KeyCode.F1 }
genv.shyware = Shy

local function conn(sig, fn)
	local c = sig:Connect(fn)
	table.insert(Shy.Conns, c)
	return c
end

local function create(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function corner(r) return create("UICorner", { CornerRadius = UDim.new(0, r) }) end

---------------------------------------------------------------- theme
local T = {
	Bg        = Color3.fromRGB(13, 13, 16),
	Panel     = Color3.fromRGB(21, 21, 25),
	Panel2    = Color3.fromRGB(31, 31, 37),
	Stroke    = Color3.fromRGB(62, 62, 72),
	Silver    = Color3.fromRGB(205, 205, 215),
	SilverDim = Color3.fromRGB(120, 120, 132),
	Text      = Color3.fromRGB(238, 238, 243),
	Sub       = Color3.fromRGB(135, 135, 146),
}
local FAMILY   = "rbxasset://fonts/families/GothamSSm.json"
local FONT_B   = Font.new(FAMILY, Enum.FontWeight.Bold)
local FONT_M   = Font.new(FAMILY, Enum.FontWeight.Medium)
local SHINE    = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(140, 140, 152)),
	ColorSequenceKeypoint.new(0.38, Color3.fromRGB(185, 185, 196)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.62, Color3.fromRGB(185, 185, 196)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(140, 140, 152)),
})

-- shining silver gradients (phase number, or "y" = wave by screen height)
local shiners = {}
local function shine(obj, phase)
	local g = create("UIGradient", { Color = SHINE, Rotation = 20, Parent = obj })
	shiners[g] = phase or 0
	return g
end
-- perf: 30 Hz is plenty for a slow sweep, disabled gradients are skipped, and gradients inside the
-- ClickGUI are only animated while it is visible (hundreds of them otherwise tick every frame)
local shinerMenu = {} -- gradient -> true when it lives inside the ClickGUI (cached)
local shineAcc = 0
conn(RunService.RenderStepped, function(dt)
	shineAcc += dt
	if shineAcc < 1 / 30 then return end
	shineAcc = 0
	local t = os.clock()
	local holder = Shy.Holder
	local menuOpen = holder ~= nil and holder.Visible
	for g, ph in pairs(shiners) do
		local parent = g.Parent
		if not parent then
			shiners[g] = nil
			shinerMenu[g] = nil
		elseif g.Enabled then
			local inMenu = shinerMenu[g]
			if inMenu == nil and holder then
				inMenu = g:IsDescendantOf(holder)
				shinerMenu[g] = inMenu
			end
			if menuOpen or not inMenu then
				if ph == "y" then ph = -(parent.AbsolutePosition.Y) / 420 end
				local p = ((t * 0.42 + ph) % 1.35) * 2 - 1 -- sweep, then short pause
				g.Offset = Vector2.new(p, 0)
			end
		end
	end
end)

---------------------------------------------------------------- root gui
local gui = create("ScreenGui", {
	Name = "shyware", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
if not pcall(function() gui.Parent = CoreGui end) then
	gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
end

---------------------------------------------------------------- topbar hide
local topbarConns = {}
local function setTopbar(visible)
	for _, c in ipairs(topbarConns) do c:Disconnect() end
	table.clear(topbarConns)
	-- TopBarApp can be a ScreenGui (older builds) or a Folder holding ScreenGuis (newer builds)
	local tb = CoreGui:FindFirstChild("TopBarApp")
	if tb then
		local guis = {}
		if tb:IsA("LayerCollector") then table.insert(guis, tb) end
		for _, c in ipairs(tb:GetChildren()) do
			if c:IsA("LayerCollector") then table.insert(guis, c) end
		end
		for _, g in ipairs(guis) do
			g.Enabled = visible
			if not visible then
				table.insert(topbarConns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
					if g.Enabled then g.Enabled = false end
				end))
			end
		end
	end
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", visible) then break end
			task.wait(0.3)
		end
	end)
end
setTopbar(false)

local TOP = math.max(GuiService:GetGuiInset().Y, 58) + 8 -- just under where the topbar sits

---------------------------------------------------------------- notifications
local notifHolder = create("Frame", {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14),
	Size = UDim2.new(0, 250, 1, -120), BackgroundTransparency = 1, Parent = gui,
}, { create("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local notifCount = 0
local function notify(title, text, dur)
	dur = dur or 3
	notifCount += 1
	local f = create("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = notifCount, Parent = notifHolder })
	local inner = create("Frame", { Size = UDim2.new(1, 0, 0, 54), Position = UDim2.new(1, 20, 0, 0), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.08, Parent = f }, { corner(8) })
	shine(create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.35, Parent = inner }), 0.3)
	local tl = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), FontFace = FONT_B, TextSize = 14, Text = title, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Parent = inner })
	shine(tl, 0)
	create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20), FontFace = FONT_M, TextSize = 12, Text = text, TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = inner })
	local bar = create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -3), Size = UDim2.new(1, -16, 0, 2), BackgroundColor3 = T.Silver, BorderSizePixel = 0, Parent = inner }, { corner(1) })
	tween(f, 0.3, { Size = UDim2.new(1, 0, 0, 54) })
	tween(inner, 0.45, { Position = UDim2.new(0, 0, 0, 0) })
	tween(bar, dur, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	task.delay(dur, function()
		tween(inner, 0.35, { Position = UDim2.new(1, 20, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.wait(0.3)
		tween(f, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
		task.wait(0.26)
		f:Destroy()
	end)
end
Shy.Notify = notify

---------------------------------------------------------------- top-left HUD
local hud = create("Frame", { Name = "HUD", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(200, 170), Parent = gui })
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 2), Size = UDim2.fromOffset(200, 40), FontFace = FONT_B, TextSize = 34, Text = "shyware", TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.55, TextXAlignment = Enum.TextXAlignment.Left, Parent = hud })
local title = create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 40), FontFace = FONT_B, TextSize = 34, Text = "shyware", TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Parent = hud })
shine(title, 0)

-- same icon font the Roblox topbar uses (glyphs are picked by name, e.g. "tilt")
local ICON_FONT = Font.new("rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json")
local BTN = 40

local btnRow = create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(200, BTN + 30), Parent = hud },
	{ create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

-- tooltip shown under the row on hover
local tip = create("TextLabel", { BackgroundColor3 = T.Bg, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46 + BTN + 6), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, FontFace = FONT_M, TextSize = 12, Text = "", TextColor3 = T.Silver, TextTransparency = 1, Parent = hud },
	{ corner(5), create("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
local tipOwner
local function showTip(owner, text)
	tipOwner = owner
	tip.Text = text
	tip.Position = UDim2.fromOffset(owner.AbsolutePosition.X - hud.AbsolutePosition.X, 46 + BTN + 2)
	tween(tip, 0.2, { TextTransparency = 0, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(owner.AbsolutePosition.X - hud.AbsolutePosition.X, 46 + BTN + 6) })
end
local function hideTip(owner)
	if tipOwner ~= owner then return end
	tween(tip, 0.15, { TextTransparency = 1, BackgroundTransparency = 1 })
end

local function iconButton(parent, icon, tipText, order, onClick, hasState)
	local b = create("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.05, Size = UDim2.fromOffset(BTN, BTN), LayoutOrder = order, Parent = parent }, { corner(10) })
	local bg = create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(52, 52, 60), Color3.fromRGB(20, 20, 25)), Parent = b })
	local st = create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	shine(st, order * 0.12)
	local sc = create("UIScale", { Parent = b })
	local ico = create("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), FontFace = ICON_FONT, TextSize = 22, Text = icon, TextColor3 = Color3.new(1, 1, 1), Parent = b })
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 165, 178)), Parent = ico })
	local dot
	if hasState then
		dot = create("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(4, 3), BackgroundColor3 = T.SilverDim, BackgroundTransparency = 1, Parent = b }, { corner(2) })
	end
	local tipNow = tipText
	b.MouseEnter:Connect(function() tween(sc, 0.2, { Scale = 1.08 }) tween(st, 0.2, { Transparency = 0 }) showTip(b, tipNow) end)
	b.MouseLeave:Connect(function() tween(sc, 0.2, { Scale = 1 }) tween(st, 0.2, { Transparency = 0.3 }) hideTip(b) end)
	b.MouseButton1Down:Connect(function() tween(sc, 0.08, { Scale = 0.9 }) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.3, { Scale = 1.08 }, Enum.EasingStyle.Back) end)
	b.MouseButton1Click:Connect(function()
		ico.Rotation = -8
		tween(ico, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
		task.spawn(onClick)
	end)
	local api = {}
	function api.SetState(on)
		if dot then tween(dot, 0.25, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = on and 0 or 1, Size = on and UDim2.fromOffset(14, 3) or UDim2.fromOffset(4, 3) }) end
		tween(bg, 0.25, { Offset = on and Vector2.new(0, -0.25) or Vector2.new() })
	end
	function api.SetIcon(name) ico.Text = name end
	function api.SetTip(text) tipNow = text if tipOwner == b then tip.Text = text end end
	return api
end

-- 1) Roblox menu
iconButton(btnRow, "tilt", "Roblox Menu", 1, function()
	local ok = pcall(function()
		local VIM = svc("VirtualInputManager")
		VIM:SendKeyEvent(true, Enum.KeyCode.Escape, false, game)
		task.wait()
		VIM:SendKeyEvent(false, Enum.KeyCode.Escape, false, game)
	end)
	if not ok and keypress then pcall(function() keypress(0x1B) task.wait() keyrelease(0x1B) end) ok = true end
	if not ok then notify("Roblox Menu", "Could not open the menu, press Esc.", 3) end
end)

-- 2) Chat (open + dock bottom-left)
local chatBtn
local chatOn = false
local function dockChat()
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local cw = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if cw then
			cw.HorizontalAlignment = Enum.HorizontalAlignment.Left
			cw.VerticalAlignment = Enum.VerticalAlignment.Bottom
		end
	else
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		local chat = pg and pg:FindFirstChild("Chat")
		local frame = chat and chat:FindFirstChild("Frame")
		if frame then
			frame.AnchorPoint = Vector2.new(0, 1)
			frame.Position = UDim2.new(0, 0, 1, -10)
		end
	end
end
local function setChat(on)
	chatOn = on
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Chat, true)
	dockChat()
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local cw = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		local ci = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if cw then cw.Enabled = on end
		if ci then ci.Enabled = on end
	end
	pcall(StarterGui.SetCore, StarterGui, "ChatActive", on)
	if chatBtn then chatBtn.SetState(on) chatBtn.SetTip(on and "Close Chat" or "Open Chat") end
end
chatBtn = iconButton(btnRow, "speech-bubble-align-center", "Open Chat", 2, function() setChat(not chatOn) end, true)
do -- initial: move chat out of the title's way, keep its current visibility
	local cw = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if cw then chatOn = cw.Enabled end
	dockChat()
	chatBtn.SetState(chatOn)
	chatBtn.SetTip(chatOn and "Close Chat" or "Open Chat")
end

-- 3) Voice chat
local voiceBtn
local voiceJoined, voiceMuted = false, true
voiceBtn = iconButton(btnRow, "headphones-arrow-up", "Join Voice", 3, function()
	local okS, vcs = pcall(svc, "VoiceChatService")
	local okI, vci = pcall(svc, "VoiceChatInternal")
	if okS then
		local okE, enabled = pcall(vcs.IsVoiceEnabledForUserIdAsync, vcs, LP.UserId)
		if okE and not enabled then notify("Voice Chat", "Voice isn't enabled for this account/game.", 3.5) return end
	end
	if not voiceJoined then
		local joined = okS and pcall(function() vcs:joinVoice() end)
		if not joined and okI then joined = pcall(function() vci:JoinByGroupIdToken("", false) end) end
		voiceJoined = joined and true or false
		if not voiceJoined then notify("Voice Chat", "Couldn't join voice chat.", 3) return end
		task.wait(0.5)
		if okI then pcall(function() vci:PublishPause(false) end) end
		voiceMuted = false
	else
		if okI then
			local okP, paused = pcall(function() return vci:IsPublishPaused() end)
			if okP then voiceMuted = paused end
			voiceMuted = not voiceMuted
			pcall(function() vci:PublishPause(voiceMuted) end)
		end
	end
	voiceBtn.SetState(voiceJoined and not voiceMuted)
	voiceBtn.SetIcon(voiceJoined and (voiceMuted and "microphone-slash" or "microphone") or "headphones-arrow-up")
	voiceBtn.SetTip(voiceJoined and (voiceMuted and "Unmute" or "Mute") or "Join Voice")
	notify("Voice Chat", voiceMuted and "Microphone muted." or "Voice chat enabled.", 2.5)
end, true)

---------------------------------------------------------------- silver chat + roblox menu skin
local skinSaved = {}   -- { obj, prop, oldValue } so Unload can put everything back
local skinAdded = {}   -- instances we inserted into Roblox's UI
local function setProp(obj, prop, value)
	local ok, old = pcall(function() return obj[prop] end)
	if not ok then return end
	if old ~= value then
		table.insert(skinSaved, { obj, prop, old })
		pcall(function() obj[prop] = value end)
	end
end
local function silverStroke(parent, name, thickness, transparency, phase)
	local st = parent:FindFirstChild(name)
	if st then return st end
	st = create("UIStroke", { Name = name, Color = Color3.new(1, 1, 1), Thickness = thickness, Transparency = transparency, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	shine(st, phase or 0)
	st.Parent = parent
	table.insert(skinAdded, st)
	return st
end

-- chat: TextChatService's own style settings + a shining border around the chat box
local function styleChat()
	local cw = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if cw then
		setProp(cw, "BackgroundColor3", Color3.fromRGB(14, 14, 18))
		setProp(cw, "BackgroundTransparency", 0.98) -- shyware draws the real background underneath
		setProp(cw, "TextColor3", Color3.fromRGB(232, 232, 240))
		setProp(cw, "TextStrokeColor3", Color3.new(0, 0, 0))
		setProp(cw, "TextStrokeTransparency", 0.75)
		setProp(cw, "FontFace", FONT_M)
	end
	local ci = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	if ci then
		setProp(ci, "BackgroundColor3", Color3.fromRGB(10, 10, 13))
		setProp(ci, "BackgroundTransparency", 0.45)
		setProp(ci, "TextColor3", Color3.fromRGB(238, 238, 243))
		setProp(ci, "PlaceholderColor3", Color3.fromRGB(130, 130, 142))
		setProp(ci, "FontFace", FONT_M)
	end
	local bc = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bc then
		setProp(bc, "BackgroundColor3", Color3.fromRGB(18, 18, 23))
		setProp(bc, "BackgroundTransparency", 0.1)
		setProp(bc, "TextColor3", Color3.fromRGB(235, 235, 242))
		setProp(bc, "FontFace", FONT_M)
	end
end
pcall(styleChat)

-- Roblox's own chat background is made (almost) invisible, and shyware draws the real
-- background panel in a gui layered just *under* the chat, with the same button style
-- (dark gradient + shining border). It covers the window, input bar and the rounded
-- top/bottom caps, so its edges are the chat's edges.
local backGui = create("ScreenGui", { Name = "shywareBack", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = -2, IgnoreGuiInset = false })
if not pcall(function() backGui.Parent = CoreGui end) then backGui.Parent = gui.Parent end
table.insert(skinAdded, backGui)
local chatPanel = create("Frame", { Name = "ChatPanel", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = backGui }, { corner(8) })
local chatGrad = create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(44, 44, 52), Color3.fromRGB(16, 16, 20)), Parent = chatPanel })
local chatStroke = create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.2, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = chatPanel })
shine(chatStroke, 0.2)
local CHAT_ACTIVE_T = 0.98 -- what we set the native window to; Roblox fades it to 1 when idle
local chatStrokes = setmetatable({}, { __mode = "k" }) -- strokes added inside the chat, faded with it
local chatAcc, chatL, chatT, chatR, chatB, chatA = 0
conn(RunService.RenderStepped, function(dt)
	chatAcc += dt
	if chatAcc < 1 / 30 then return end -- perf: 30 Hz is enough to follow the chat window and its fade
	chatAcc = 0
	local ec = CoreGui:FindFirstChild("ExperienceChat")
	local app = ec and ec:FindFirstChild("appLayout")
	local win = app and app:FindFirstChild("chatWindow")
	local cw = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if not (win and win.Visible and win.AbsoluteSize.Y > 0 and (not cw or cw.Enabled)) then
		if chatPanel.Visible then chatPanel.Visible = false end
		return
	end
	-- same coordinate space as the chat
	backGui.IgnoreGuiInset = ec.IgnoreGuiInset
	pcall(function() backGui.ScreenInsets = ec.ScreenInsets end)
	backGui.DisplayOrder = ec.DisplayOrder - 1
	local left, top = math.huge, math.huge
	local right, bottom = -math.huge, -math.huge
	for _, name in ipairs({ "topBorder", "chatWindow", "chatInputRow", "bottomBorder" }) do
		local f = app:FindFirstChild(name)
		if f and f.Visible and f.AbsoluteSize.Y > 0 then
			left = math.min(left, f.AbsolutePosition.X)
			top = math.min(top, f.AbsolutePosition.Y)
			right = math.max(right, f.AbsolutePosition.X + f.AbsoluteSize.X)
			bottom = math.max(bottom, f.AbsolutePosition.Y + f.AbsoluteSize.Y)
		end
	end
	if not chatPanel.Visible then chatPanel.Visible = true end
	-- perf: only write properties that actually changed
	if left ~= chatL or top ~= chatT or right ~= chatR or bottom ~= chatB then
		chatL, chatT, chatR, chatB = left, top, right, bottom
		chatPanel.Position = UDim2.fromOffset(left, top)
		chatPanel.Size = UDim2.fromOffset(right - left, bottom - top)
	end
	-- native bg goes CHAT_ACTIVE_T (active/hovered) -> 1 (idle): follow that fade
	local a = math.clamp((win.BackgroundTransparency - CHAT_ACTIVE_T) / (1 - CHAT_ACTIVE_T), 0, 1)
	a = math.floor(a * 50 + 0.5) / 50
	if a ~= chatA then
		chatA = a
		chatPanel.BackgroundTransparency = 0.12 + 0.88 * a
		chatStroke.Transparency = 0.3 + 0.7 * a
		for st in pairs(chatStrokes) do
			if st.Parent then st.Transparency = 0.15 + 0.85 * a end
		end
	end
end)
local function chatBorder() end

-- roblox (esc) menu: silver border, blue accents -> silver
local function isBlue(c) return c.B > c.R + 0.15 and c.B > c.G + 0.1 end
local function grey(c) local v = (c.R + c.G + c.B) / 3 return Color3.new(v, v, v) end
local function recolorBlue(root, strokeSet)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") then
			local bg = d.BackgroundColor3
			if d.BackgroundTransparency < 0.95 and isBlue(bg) then
				if bg.B - bg.R > 0.5 then
					-- primary button (e.g. Resume): shyware silver button
					local isText = d:IsA("TextButton") or d:IsA("TextLabel") -- a gradient would also tint their own text
					setProp(d, "BackgroundColor3", isText and Color3.fromRGB(46, 46, 54) or Color3.new(1, 1, 1))
					setProp(d, "BackgroundTransparency", 0)
					if not isText and not d:FindFirstChild("shywareGrad") then
						local g = create("UIGradient", { Name = "shywareGrad", Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(66, 66, 76), Color3.fromRGB(26, 26, 31)), Parent = d })
						table.insert(skinAdded, g)
					end
					local st = silverStroke(d, "shywareStroke", 1.2, 0.15, 0.3)
					if strokeSet then strokeSet[st] = true end
				else
					setProp(d, "BackgroundColor3", grey(bg))
				end
			end
			if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and isBlue(d.ImageColor3) then setProp(d, "ImageColor3", grey(d.ImageColor3)) end
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and isBlue(d.TextColor3) then setProp(d, "TextColor3", grey(d.TextColor3)) end
		end
	end
end
local function styleMenu()
	local rg = CoreGui:FindFirstChild("RobloxGui")
	local shieldRoot = rg and rg:FindFirstChild("SettingsClippingShield")
	local shield = shieldRoot and shieldRoot:FindFirstChild("SettingsShield")
	local mc = shield and shield:FindFirstChild("MenuContainer")
	if not (mc and shield.Visible) then return end
	-- same look as the HUD buttons: dark vertical gradient + shining silver border
	setProp(mc, "BackgroundColor3", Color3.new(1, 1, 1))
	setProp(mc, "BackgroundTransparency", 0.06)
	if not mc:FindFirstChild("shywareGrad") then
		local g = create("UIGradient", { Name = "shywareGrad", Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(40, 40, 48), Color3.fromRGB(12, 12, 15)), Parent = mc })
		table.insert(skinAdded, g)
	end
	silverStroke(mc, "shywareStroke", 1.4, 0.2, 0.5)
	recolorBlue(mc)
end

-- Roblox re-renders both UIs (hover states, reopening), so re-apply on a light timer
task.spawn(function()
	while gui.Parent do
		pcall(chatBorder)
		pcall(function()
			local app = CoreGui.ExperienceChat.appLayout
			if app.AbsoluteSize.Y > 0 then recolorBlue(app, chatStrokes) end
		end)
		pcall(styleMenu)
		task.wait(0.5)
	end
end)

function Shy.Unskin()
	for i = #skinSaved, 1, -1 do
		local s = skinSaved[i]
		pcall(function() s[1][s[2]] = s[3] end)
	end
	table.clear(skinSaved)
	for _, inst in ipairs(skinAdded) do pcall(function() inst:Destroy() end) end
	table.clear(skinAdded)
end

---------------------------------------------------------------- arraylist (top-right, under topbar level)
local arr = create("Frame", { Name = "ArrayList", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, TOP), Size = UDim2.fromOffset(320, 700), BackgroundTransparency = 1, Parent = gui },
	{ create("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }) })
local arrEntries = {}

local function arrAdd(m)
	if arrEntries[m] then return end
	local w = TextService:GetTextSize(m.Name, 15, Enum.Font.GothamBold, Vector2.new(1000, 100)).X + 22
	local entry = create("Frame", { Size = UDim2.fromOffset(w, 0), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = -w, Parent = arr })
	local inner = create("Frame", { Size = UDim2.fromOffset(w, 22), Position = UDim2.fromOffset(w + 10, 0), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = entry })
	local accent = create("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = inner })
	shine(accent, "y")
	local lbl = create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -13, 1, 0), FontFace = FONT_B, TextSize = 15, Text = m.Name, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Parent = inner })
	shine(lbl, "y")
	arrEntries[m] = { entry = entry, inner = inner, w = w }
	tween(entry, 0.25, { Size = UDim2.fromOffset(w, 22) })
	tween(inner, 0.45, { Position = UDim2.fromOffset(0, 0) })
end
local function arrRemove(m)
	local e = arrEntries[m]
	if not e then return end
	arrEntries[m] = nil
	tween(e.inner, 0.3, { Position = UDim2.fromOffset(e.w + 10, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	task.delay(0.25, function()
		tween(e.entry, 0.2, { Size = UDim2.fromOffset(e.w, 0) })
		task.wait(0.21)
		e.entry:Destroy()
	end)
end

---------------------------------------------------------------- module system
local Categories = {
	{ Name = "Combat",   Icon = "crosshairs" },      -- icon names read from the installed BuilderIcons build
	{ Name = "Movement", Icon = "person-running" },
	{ Name = "Visual",   Icon = "eye" },
	{ Name = "World",    Icon = "sun" },
	{ Name = "Utility",  Icon = "speedometer" },
	{ Name = "Settings", Icon = "gear" },
}
local cardUpdaters = {}

local function addModule(cat, name, desc, onEnable, onDisable)
	local m = { Name = name, Desc = desc, Cat = cat, Enabled = false, Conns = {}, Settings = {}, Values = {} }
	function m:Conn(sig, fn) local c = sig:Connect(fn) table.insert(self.Conns, c) return c end
	function m:Set(v)
		if v == self.Enabled then return end
		self.Enabled = v
		if v then
			task.spawn(onEnable, self)
			arrAdd(self)
		else
			for _, c in ipairs(self.Conns) do c:Disconnect() end
			table.clear(self.Conns)
			pcall(onDisable, self)
			arrRemove(self)
		end
		if cardUpdaters[self] then cardUpdaters[self]() end
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
	-- settings (callbacks run live while the module is enabled)
	function m:Slider(sname, min, max, default, step, cb)
		table.insert(self.Settings, { Kind = "Slider", Name = sname, Min = min, Max = max, Step = step or 1, Callback = cb })
		self.Values[sname] = default
		return self
	end
	function m:Mode(sname, options, default, cb)
		table.insert(self.Settings, { Kind = "Mode", Name = sname, Options = options, Callback = cb })
		self.Values[sname] = default
		return self
	end
	function m:Text(sname, default, placeholder, cb, clean)
		table.insert(self.Settings, { Kind = "Text", Name = sname, Placeholder = placeholder, Callback = cb, Clean = clean })
		self.Values[sname] = default
		return self
	end
	function m:Bool(sname, default, cb)
		table.insert(self.Settings, { Kind = "Bool", Name = sname, Callback = cb })
		self.Values[sname] = default
		return self
	end
	function m:SetValue(sname, v)
		for _, s in ipairs(self.Settings) do
			if s.Name == sname and s.Clean then v = s.Clean(v) end
		end
		self.Values[sname] = v
		if self.Refresh and self.Refresh[sname] then pcall(self.Refresh[sname]) end
		for _, s in ipairs(self.Settings) do
			if s.Name == sname and s.Callback and self.Enabled then pcall(s.Callback, v, self) end
		end
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
	table.insert(Shy.Modules, m)
	return m
end

---------- World: Reflective (on all map parts, not players, incl. future parts)
local origRefl = {} -- strong on purpose (weak Instance keys can be dropped while the part still exists)
local reflAmount = 0.5
local function isPlayerPart(p)
	local a = p.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then return true end
		a = a.Parent
	end
	return false
end
local function reflect(p)
	if p:IsA("BasePart") and not p:IsA("Terrain") and not isPlayerPart(p) then
		if origRefl[p] == nil then origRefl[p] = p.Reflectance end
		p.Reflectance = reflAmount
	end
end
local function unreflectModel(model)
	for _, d in ipairs(model:GetDescendants()) do
		if origRefl[d] ~= nil then d.Reflectance = origRefl[d] origRefl[d] = nil end
	end
end
local reflective = addModule("World", "Reflective", "Map parts & meshes reflect (players excluded)", function(m)
	reflAmount = m.Values.Reflectance
	m:Conn(workspace.DescendantAdded, function(d)
		-- perf: only anchored (map) parts; effects and projectiles spawn constantly in a match
		if d:IsA("BasePart") and d.Anchored then task.defer(function() if m.Enabled and d.Parent then reflect(d) end end) end
	end)
	local function hookPlayer(plr)
		m:Conn(plr.CharacterAdded, function(char) task.wait() unreflectModel(char) end)
		if plr.Character then unreflectModel(plr.Character) end
	end
	for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
	m:Conn(Players.PlayerAdded, hookPlayer)
	local all = workspace:GetDescendants()
	for i, d in ipairs(all) do
		if not m.Enabled then return end
		reflect(d)
		if i % 1500 == 0 then task.wait() end
	end
end, function()
	for p, r in pairs(origRefl) do
		if p.Parent then p.Reflectance = r end
	end
	table.clear(origRefl)
end)
reflective:Slider("Reflectance", 0, 1, 0.5, 0.05, function(v)
	reflAmount = v
	for p in pairs(origRefl) do if p.Parent then p.Reflectance = v end end
end)

---------- World: Silver Sky
local SKY_IDS = {
	SkyboxBk = 154185004, SkyboxDn = 154184960, SkyboxFt = 154185021,
	SkyboxLf = 154184943, SkyboxRt = 154184972, SkyboxUp = 154185031,
}
local skyStash, mySky = {}, nil
local silverSky = addModule("World", "Silver Sky", "Custom skybox, replaces the game's sky", function(m)
	local function stashSky(s)
		if s ~= mySky and s:IsA("Sky") and not table.find(skyStash, s) then
			table.insert(skyStash, s)
		end
		if s ~= mySky then pcall(function() s.Parent = nil end) end
	end
	for _, s in ipairs(Lighting:GetChildren()) do
		if s:IsA("Sky") then stashSky(s) end
	end
	local function makeSky()
		if mySky then pcall(function() mySky:Destroy() end) end
		local sky = Instance.new("Sky")
		sky.Name = "shywareSky"
		for prop, id in pairs(SKY_IDS) do sky[prop] = "rbxassetid://" .. id end
		sky.CelestialBodiesShown = m.Values["Sun & Moon"]
		sky.StarCount = m.Values.Stars
		sky.Parent = Lighting
		mySky = sky
		-- if the game edits our sky's textures, put them back
		for prop, id in pairs(SKY_IDS) do
			m:Conn(sky:GetPropertyChangedSignal(prop), function()
				local want = "rbxassetid://" .. id
				if sky[prop] ~= want then sky[prop] = want end
			end)
		end
	end
	makeSky()
	-- any sky the game adds later gets removed
	m:Conn(Lighting.ChildAdded, function(c)
		if c:IsA("Sky") and c ~= mySky then task.defer(stashSky, c) end
	end)
	-- if our sky gets removed/destroyed/reparented, or another sky sneaks in, fix it
	local acc = 0
	m:Conn(RunService.Heartbeat, function(dt)
		if not mySky or mySky.Parent ~= Lighting then makeSky() end
		acc += dt -- perf: the full sweep for stray skies only twice a second (ChildAdded already catches new ones)
		if acc < 0.5 then return end
		acc = 0
		for _, c in ipairs(Lighting:GetChildren()) do
			if c:IsA("Sky") and c ~= mySky then stashSky(c) end
		end
	end)
end, function()
	if mySky then mySky:Destroy() mySky = nil end
	for _, s in ipairs(skyStash) do pcall(function() s.Parent = Lighting end) end
	table.clear(skyStash)
end)
silverSky:Bool("Sun & Moon", true, function(v) if mySky then mySky.CelestialBodiesShown = v end end)
silverSky:Slider("Stars", 0, 5000, 3000, 100, function(v) if mySky then mySky.StarCount = v end end)

---------- World: No Fog
local fogSave, atmoStash = nil, {}
local function restoreAtmo()
	for _, a in ipairs(atmoStash) do pcall(function() a.Parent = Lighting end) end
	table.clear(atmoStash)
end
local function stashAtmo()
	for _, a in ipairs(Lighting:GetChildren()) do
		if a:IsA("Atmosphere") and a.Name ~= "shywareWeatherAtmo" then table.insert(atmoStash, a) a.Parent = nil end
	end
end
local noFog = addModule("World", "No Fog", "Removes fog and atmosphere haze", function(m)
	fogSave = { Lighting.FogStart, Lighting.FogEnd }
	if m.Values["Remove Atmosphere"] then stashAtmo() end
	m:Conn(RunService.Heartbeat, function()
		if Shy.WeatherFog then return end -- Rain / Snow own the fog while they run
		if Lighting.FogEnd < 1e8 then Lighting.FogEnd = 1e9 end
	end)
end, function()
	if fogSave then Lighting.FogStart, Lighting.FogEnd = fogSave[1], fogSave[2] end
	restoreAtmo()
end)
noFog:Bool("Remove Atmosphere", true, function(v) if v then stashAtmo() else restoreAtmo() end end)

---------- Visual: Fullbright
local fbSave
local fullbright = addModule("Visual", "Fullbright", "Bright, shadowless lighting", function(m)
	fbSave = { Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.OutdoorAmbient, Lighting.Ambient }
	local outdoor, ambient = Color3.fromRGB(140, 140, 140), Color3.fromRGB(110, 110, 110)
	m:Conn(RunService.Heartbeat, function()
		-- perf: only write properties the game actually changed back
		local v = m.Values
		if Lighting.Brightness ~= v.Brightness then Lighting.Brightness = v.Brightness end
		if Lighting.ClockTime ~= v.Time then Lighting.ClockTime = v.Time end
		local shadows = not v["No Shadows"]
		if Lighting.GlobalShadows ~= shadows then Lighting.GlobalShadows = shadows end
		if Lighting.OutdoorAmbient ~= outdoor then Lighting.OutdoorAmbient = outdoor end
		if Lighting.Ambient ~= ambient then Lighting.Ambient = ambient end
	end)
end, function()
	if fbSave then
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.OutdoorAmbient, Lighting.Ambient = table.unpack(fbSave)
	end
end)
fullbright:Slider("Brightness", 0, 5, 2, 0.1)
fullbright:Slider("Time", 0, 24, 14, 0.5)
fullbright:Bool("No Shadows", true)

---------- Visual: Silver Tone
local toneFx
local silverTone = addModule("Visual", "Silver Tone", "Cool desaturated color grade", function(m)
	toneFx = create("ColorCorrectionEffect", { Name = "shywareTone", Saturation = m.Values.Saturation, Contrast = m.Values.Contrast, Brightness = 0.02, TintColor = Color3.fromRGB(236, 240, 248), Parent = Lighting })
end, function() if toneFx then toneFx:Destroy() toneFx = nil end end)
silverTone:Slider("Saturation", -1, 0, -0.3, 0.05, function(v) if toneFx then toneFx.Saturation = v end end)
silverTone:Slider("Contrast", 0, 0.5, 0.12, 0.02, function(v) if toneFx then toneFx.Contrast = v end end)

---------- Visual: Bloom
local bloomFx
local bloom = addModule("Visual", "Bloom", "Soft glow on bright surfaces", function(m)
	bloomFx = create("BloomEffect", { Name = "shywareBloom", Intensity = m.Values.Intensity, Size = m.Values.Size, Threshold = 0.92, Parent = Lighting })
end, function() if bloomFx then bloomFx:Destroy() bloomFx = nil end end)
bloom:Slider("Intensity", 0, 2, 0.7, 0.05, function(v) if bloomFx then bloomFx.Intensity = v end end)
bloom:Slider("Size", 8, 56, 28, 2, function(v) if bloomFx then bloomFx.Size = v end end)

---------- Visual: Dark Texture (big anchored map parts -> dark smooth plastic, reversible)
local darkSaved = {} -- part -> { Color, Material }
local function isMapPart(p)
	if not p:IsA("BasePart") or p:IsA("Terrain") or not p.Anchored then return false end
	if p:FindFirstAncestorOfClass("Tool") then return false end
	local model = p:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return false end
	if p:FindFirstChildWhichIsA("SpecialMesh") then return false end
	if p.Size.Magnitude < 5 then return false end
	if p.Material == Enum.Material.Grass or p.Name:lower():find("tree") then return false end
	return true
end
local darkTexture = addModule("Visual", "Dark Texture", "Flat dark map surfaces", function(m)
	local function darken(p)
		if not m.Enabled or not isMapPart(p) then return end
		if darkSaved[p] == nil then darkSaved[p] = { p.Color, p.Material } end
		local v = m.Values.Shade
		p.Color = Color3.fromRGB(v, v, v)
		p.Material = Enum.Material.SmoothPlastic
	end
	m.Darken = darken
	m:Conn(workspace.DescendantAdded, function(d)
		if d:IsA("BasePart") then task.delay(0.1, darken, d) end
	end)
	for i, d in ipairs(workspace:GetDescendants()) do
		if not m.Enabled then return end
		darken(d)
		if i % 4000 == 0 then task.wait() end
	end
end, function(m)
	m.Darken = nil
	for p, s in pairs(darkSaved) do
		if p.Parent then p.Color, p.Material = s[1], s[2] end
	end
	table.clear(darkSaved)
end)
darkTexture:Slider("Shade", 20, 120, 50, 5, function(v)
	for p in pairs(darkSaved) do if p.Parent then p.Color = Color3.fromRGB(v, v, v) end end
end)

---------- Visual: Rain / Snow (fog + falling particles around the camera; Rain also loops a sound)
-- While one runs it owns the fog: No Fog yields (Shy.WeatherFog) and the game's own atmosphere is set aside, so the weather wins over No Fog.
-- Rain and Snow replace each other. Particles stay off while there is a roof within 60 studs above the camera.
-- [asset 5911952995 | "Rain-Seamless Loop" by F_ergy, audio | checked in the Rivals client 2026-11-25: loaded, TimeLength 29.8 s | confirmed live]
do -- own scope: the main chunk is close to Lua's 200 local limit
local RAIN_SOUND_ID = "5911952995"
local FOG_NEAR, FOG_FAR = 90, 900 -- FogEnd at Fog = 1 and at Fog = 0
local WEATHER_ATMO = "shywareWeatherAtmo"

local WEATHER = {
	Rain = {
		Desc = "Heavy foggy rain with rain sound, particles and boosted saturation (overrides No Fog)", Other = "Snow", Sound = true, FogDefault = 0.9, VolumeDefault = 0.7, Saturation = 0.18,
		FogColor = Color3.fromRGB(150, 158, 170), Height = 28, Area = 80, Rate = 1500,
		Atmo = { Color = Color3.fromRGB(165, 172, 184), Decay = Color3.fromRGB(105, 112, 125), Density = 0.28, DensityFog = 0.4, Haze = 2.6 },
		Emitter = {
			Texture = "rbxasset://textures/particles/smoke_main.dds", Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.4, 0.5), Speed = NumberRange.new(90, 115), Acceleration = Vector3.new(-8, 0, 0), SpreadAngle = Vector2.new(3, 3),
			Size = NumberSequence.new(0.16), Squash = NumberSequence.new(-6), Transparency = NumberSequence.new(0.35),
			Color = ColorSequence.new(Color3.fromRGB(200, 215, 235)), LightEmission = 0.3, LightInfluence = 0, Rotation = NumberRange.new(0),
		},
	},
	Snow = {
		Desc = "Light fog and falling snow, no sound (overrides No Fog)", Other = "Rain", Sound = false, FogDefault = 0.4,
		FogColor = Color3.fromRGB(205, 214, 228), Height = 30, Area = 100, Rate = 300,
		Atmo = { Color = Color3.fromRGB(210, 218, 232), Decay = Color3.fromRGB(170, 180, 196), Density = 0.1, DensityFog = 0.3, Haze = 1 },
		Emitter = {
			Texture = "rbxasset://textures/particles/smoke_main.dds", Orientation = Enum.ParticleOrientation.FacingCamera,
			Lifetime = NumberRange.new(3.8, 4.4), Speed = NumberRange.new(7, 9.5), Acceleration = Vector3.new(2.5, 0, 1), SpreadAngle = Vector2.new(12, 12),
			Size = NumberSequence.new(0.3), Transparency = NumberSequence.new(0.1),
			Color = ColorSequence.new(Color3.new(1, 1, 1)), LightEmission = 0.5, LightInfluence = 0, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		},
	},
}

local function makeWeather(kind)
	local cfg = WEATHER[kind]
	local st = {}

	local function applyAtmo(m)
		local a, d = st.atmo, m.Values.Fog
		if not a then return end
		a.Color, a.Decay, a.Glare, a.Offset = cfg.Atmo.Color, cfg.Atmo.Decay, 0, 0.2
		a.Density = cfg.Atmo.Density + cfg.Atmo.DensityFog * d
		a.Haze = cfg.Atmo.Haze * d
	end
	local function makeAtmo(m)
		if st.atmo then pcall(function() st.atmo:Destroy() end) end
		st.atmo = create("Atmosphere", { Name = WEATHER_ATMO, Parent = Lighting })
		applyAtmo(m)
	end
	local function stash(a)
		if a:IsA("Atmosphere") and a.Name ~= WEATHER_ATMO and not table.find(st.stash, a) then
			table.insert(st.stash, a)
			pcall(function() a.Parent = nil end)
		end
	end
	local function makeHost(m, cam)
		if st.host then pcall(function() st.host:Destroy() end) end
		local host = create("Part", {
			Name = "shywareWeatherHost", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Transparency = 1, Size = Vector3.new(cfg.Area, 1, cfg.Area), Parent = cam,
		})
		local e = Instance.new("ParticleEmitter")
		e.Name = "shywareWeatherEmitter"
		for prop, v in pairs(cfg.Emitter) do pcall(function() e[prop] = v end) end -- a property this client lacks is skipped, not fatal
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = cfg.Rate * m.Values.Intensity
		e.Parent = host
		st.host, st.emitter = host, e
	end

	local m = addModule("Visual", kind, cfg.Desc, function(m)
		for _, o in ipairs(Shy.Modules) do
			if o.Name == cfg.Other and o.Enabled then o:Set(false) end -- the other weather lets go of the fog first
		end
		-- what the game (or No Fog) had before us; No Fog's own saved copy is the real original while it runs
		if noFog.Enabled and fogSave then
			st.fog = { fogSave[1], fogSave[2], Lighting.FogColor }
		else
			st.fog = { Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor }
		end
		Shy.WeatherFog = true
		st.stash = {}
		for _, a in ipairs(Lighting:GetChildren()) do stash(a) end
		makeAtmo(m)
		if cfg.Saturation then
			st.tone = create("ColorCorrectionEffect", { Name = "shywareWeatherTone", Saturation = m.Values.Saturation, Parent = Lighting })
		end
		if cfg.Sound then
			local id = m.Values["Sound ID"]
			if id == "" then id = RAIN_SOUND_ID end
			local snd = create("Sound", { Name = "shywareRain", SoundId = "rbxassetid://" .. id, Looped = true, Volume = m.Values.Volume, Parent = svc("SoundService") })
			st.snd = snd
			snd:Play()
			task.delay(6, function()
				if m.Enabled and st.snd == snd and not snd.IsLoaded then notify(kind, "The rain sound could not load (check the Sound ID).", 3.5) end
			end)
		end

		local sheltered, acc, acc2 = false, 1, 0
		m:Conn(RunService.RenderStepped, function(dt)
			local cam = workspace.CurrentCamera
			if not cam then return end
			if not st.host or st.host.Parent ~= cam then makeHost(m, cam) end
			local pos = cam.CFrame.Position
			st.host.CFrame = CFrame.new(pos + Vector3.new(0, cfg.Height, 0))
			-- the weather keeps the fog even if the game or No Fog writes it back
			local fe = FOG_FAR * (FOG_NEAR / FOG_FAR) ^ m.Values.Fog
			if Lighting.FogEnd ~= fe then Lighting.FogEnd = fe end
			if Lighting.FogStart ~= fe * 0.05 then Lighting.FogStart = fe * 0.05 end
			if Lighting.FogColor ~= cfg.FogColor then Lighting.FogColor = cfg.FogColor end
			if not st.atmo or st.atmo.Parent ~= Lighting then makeAtmo(m) end

			acc += dt
			if acc >= 0.25 then
				acc = 0
				local ignore = { cam }
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr.Character then table.insert(ignore, plr.Character) end
				end
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = ignore
				params.IgnoreWater = true
				local hit = workspace:Raycast(pos, Vector3.new(0, 60, 0), params)
				local covered = hit ~= nil and hit.Instance.Transparency < 0.9
				if covered ~= sheltered then
					sheltered = covered
					if st.emitter then st.emitter.Enabled = not covered end
					if st.snd then tween(st.snd, 0.5, { Volume = covered and m.Values.Volume * 0.3 or m.Values.Volume }) end
				end
			end
			acc2 += dt
			if acc2 >= 0.5 then -- an atmosphere the game adds later (or No Fog hands back) is set aside again
				acc2 = 0
				for _, a in ipairs(Lighting:GetChildren()) do stash(a) end
			end
		end)
	end, function(m)
		Shy.WeatherFog = false
		if st.host then pcall(function() st.host:Destroy() end) end
		if st.snd then pcall(function() st.snd:Destroy() end) end
		if st.atmo then pcall(function() st.atmo:Destroy() end) end
		if st.tone then pcall(function() st.tone:Destroy() end) end
		st.host, st.emitter, st.snd, st.atmo, st.tone = nil, nil, nil, nil, nil
		if st.fog then Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = st.fog[1], st.fog[2], st.fog[3] end
		for _, a in ipairs(st.stash or {}) do
			if noFog.Enabled and noFog.Values["Remove Atmosphere"] then
				table.insert(atmoStash, a) -- No Fog is running and wants it gone: hand it over
			else
				pcall(function() a.Parent = Lighting end)
			end
		end
		st.stash, st.fog = nil, nil
	end)
	m:Slider("Intensity", 0.2, 2, 1, 0.1, function(v) if st.emitter then st.emitter.Rate = cfg.Rate * v end end)
	m:Slider("Fog", 0, 1, cfg.FogDefault, 0.05, function(_, mod) applyAtmo(mod) end)
	if cfg.Saturation then
		m:Slider("Saturation", 0, 0.5, cfg.Saturation, 0.02, function(v) if st.tone then st.tone.Saturation = v end end)
	end
	if cfg.Sound then
		m:Slider("Volume", 0, 1, cfg.VolumeDefault, 0.05, function(v) if st.snd then st.snd.Volume = v end end)
		m:Text("Sound ID", "", "sound ID (empty = default rain)", function(v, mod)
			if st.snd then
				st.snd.SoundId = "rbxassetid://" .. (v ~= "" and v or RAIN_SOUND_ID)
				st.snd:Play()
			end
		end, function(v) return (tostring(v):gsub("%D", ""):sub(1, 20)) end)
	end
	return m
end
makeWeather("Rain")
makeWeather("Snow")
end

---------- Visual: FOV
local fovSave
local wideFov = addModule("Visual", "Wide FOV", "Changes the camera field of view", function(m)
	fovSave = workspace.CurrentCamera.FieldOfView
	m:Conn(RunService.RenderStepped, function()
		local cam = workspace.CurrentCamera
		if cam and cam.FieldOfView ~= m.Values.FOV then cam.FieldOfView = m.Values.FOV end
	end)
end, function()
	if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = fovSave or 70 end
end)
wideFov:Slider("FOV", 70, 120, 95, 1)

---------- Utility: FPS Unlocker
local function applyCap(v)
	if not setfpscap then return end
	setfpscap(v == "Unlimited" and 999 or tonumber(v))
end
local fpsUnlock = addModule("Utility", "FPS Unlocker", "Removes the 60 FPS cap", function(m)
	if setfpscap then applyCap(m.Values.Cap) else notify("FPS Unlocker", "setfpscap isn't supported here.", 3) end
end, function() if setfpscap then setfpscap(60) end end)
fpsUnlock:Mode("Cap", { "60", "144", "240", "360", "Unlimited" }, "Unlimited", applyCap)

---------- Utility: Streamer Mode (client-side only: hides your name + avatar on your own screen)
-- NOTE: plain (strong) tables on purpose. Weak-keyed tables lose Instance entries when
-- Roblox collects the Lua handle, which made the module forget originals (badge vanishing).
local smText = {}   -- label -> { orig, fake }
local smImg = {}    -- image -> original Image
local smHum = {}    -- humanoid -> original DisplayName
local smWatched = {} -- label/image -> true once we hooked its change signal
local function escPat(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end
local VERIFIED = utf8.char(0xE000) -- Roblox's verified badge glyph (renders in Roblox's UI fonts)
-- returns (username to show, display name to show)
-- (empty box = keep your real one)
local function smNames(m)
	local user = m.Values["Handle"]
	local disp = m.Values["Display Name"]
	if user == "" then user = LP.Name end
	if disp == "" then disp = LP.DisplayName end
	if m.Values["Verified Badge"] then disp = disp .. VERIFIED end -- glyph has its own small gap, like real verified names
	return user, disp
end
local function smAvatarId(m)
	local v = m.Values["Avatar User ID"]
	return (v ~= "" and v) or "1"
end
local function smRestoreText()
	for d, rec in pairs(smText) do
		if d.Parent and d.Text == rec.fake then d.Text = rec.orig end
	end
	table.clear(smText)
	for h, name in pairs(smHum) do
		if h.Parent then pcall(function() h.DisplayName = name end) end
	end
	table.clear(smHum)
end
local function smRestoreImg()
	for d, rec in pairs(smImg) do
		if d.Parent and d.Image == rec.fake then d.Image = rec.orig end
	end
	table.clear(smImg)
end
local function smClearAvatarVisuals(char)
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("Accessory") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("BodyColors") then d:Destroy() end
	end
	local head = char:FindFirstChild("Head")
	if head then
		for _, d in ipairs(head:GetChildren()) do
			if d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then d:Destroy() end
		end
	end
end
local function smAttachAccessory(char, accessory)
	local sourceWeld
	for _, d in ipairs(accessory:GetDescendants()) do
		if d:IsA("Weld") and d.Name == "AccessoryWeld" then sourceWeld = d break end
	end
	local clone = accessory:Clone()
	local handle = clone:FindFirstChild("Handle")
	local handleAttachment = handle and handle:FindFirstChildWhichIsA("Attachment")
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("Weld") then d:Destroy() end
	end
	local weld
	if handle and handleAttachment then
		local targetAttachment = char:FindFirstChild(handleAttachment.Name, true)
		if targetAttachment then
			weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = targetAttachment.Parent, handle
			weld.C0, weld.C1 = targetAttachment.CFrame, handleAttachment.CFrame
		end
	end
	if not weld and sourceWeld and sourceWeld.Part0 then
		local target = char:FindFirstChild(sourceWeld.Part0.Name)
		if target and handle then
			weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = target, handle
			weld.C0, weld.C1 = sourceWeld.C0, sourceWeld.C1
		end
	end
	if weld then weld.Name = "shywareAccessoryWeld" weld.Parent = handle end
	clone.Parent = char
end
local function smApplyAvatarVisuals(char, model)
	smClearAvatarVisuals(char)
	local srcHead, dstHead = model:FindFirstChild("Head"), char:FindFirstChild("Head")
	if srcHead and dstHead and srcHead:IsA("MeshPart") and dstHead:IsA("MeshPart") then
		dstHead.MeshId = srcHead.MeshId
		dstHead.TextureID = srcHead.TextureID
	end
	if srcHead and dstHead then
		for _, d in ipairs(srcHead:GetChildren()) do
			if d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then d:Clone().Parent = dstHead end
		end
	end
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("BodyColors") then d:Clone().Parent = char end
	end
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("Accessory") then smAttachAccessory(char, d) end
	end
end
local function smBuildAvatarModel(desc)
	return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
end
local function smRestoreAvatar(m)
	if not m.AvatarHum and not m.AvatarOriginal then return end
	m.AvatarToken = (m.AvatarToken or 0) + 1
	local token = m.AvatarToken
	local hum, original = m.AvatarHum, m.AvatarOriginal
	m.AvatarHum, m.AvatarOriginal, m.AvatarDescription, m.AvatarId = nil, nil, nil, nil
	if hum and hum.Parent and original then
		task.spawn(function()
			local ok, model = pcall(smBuildAvatarModel, original)
			if not ok or not model then return end
			if m.AvatarToken == token and hum.Parent then pcall(smApplyAvatarVisuals, hum.Parent, model) end
			model:Destroy()
		end)
	end
end
-- m: any table holding the avatar state (the module itself for your own avatar, a small proxy per other player); char: whose avatar (default yours);
-- idOverride: whose look to copy (default: the module's Avatar User ID setting, false = none)
local function smApplyAvatar(m, char, idOverride)
	if not m.Enabled or not m.Values["Swap Avatar"] then smRestoreAvatar(m) return end
	char = char or LP.Character
	local id
	if idOverride ~= nil then id = idOverride or nil else id = tonumber(smAvatarId(m)) end -- false = explicitly no avatar to copy
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if m.AvatarHum ~= hum then
		m.AvatarToken = (m.AvatarToken or 0) + 1
		m.AvatarHum, m.AvatarOriginal, m.AvatarDescription, m.AvatarId = hum, nil, nil, nil
		local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
		if ok then m.AvatarOriginal = desc end
	end
	if not id or id <= 0 then smRestoreAvatar(m) return end
	if m.AvatarId == id then return end
	m.AvatarId = id
	m.AvatarToken = (m.AvatarToken or 0) + 1
	local token = m.AvatarToken
	task.spawn(function()
		local okDesc, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
		if not okDesc or not desc then
			if m.AvatarToken == token then m.AvatarId = nil end
			return
		end
		local okModel, model = pcall(smBuildAvatarModel, desc)
		if not okModel or not model then
			if m.AvatarToken == token then m.AvatarId = nil end
			return
		end
		if m.AvatarToken ~= token or not m.Enabled or not m.Values["Swap Avatar"] or m.AvatarHum ~= hum or not hum.Parent then
			model:Destroy()
			return
		end
		m.AvatarDescription = desc
		local applied = pcall(smApplyAvatarVisuals, hum.Parent, model)
		model:Destroy()
		if not applied and m.AvatarToken == token then m.AvatarDescription, m.AvatarId = nil, nil end
	end)
end
local streamer = addModule("Utility", "Streamer Mode", "Hides your name and swaps your UI and 3D avatar (on your screen only)", function(m)
	local id = tostring(LP.UserId)
	-- whole-word match so short names don't eat parts of other words
	local function word(n) return "%f[%w_]" .. escPat(n) .. "%f[^%w_]" end
	local HANDLE_MARK = "\1shyhandle\1"
	local function lit(s) return (s:gsub("%%", "%%%%")) end -- custom names may contain %

	-- identities: you first, then every other player who shares an alias (filled from the registry)
	local others = {} -- userId string -> { id, name, disp, fakeUser, fakeDisp, avatarId, state }
	local idList = {}
	local function myIdent()
		local fakeUser, fake = smNames(m)
		return { id = id, name = LP.Name, disp = LP.DisplayName, fakeUser = fakeUser, fakeDisp = fake, avatarId = m.Values["Swap Avatar"] and tonumber(smAvatarId(m)) or nil }
	end
	local function rebuildList()
		local list = { myIdent() }
		for _, ident in pairs(others) do table.insert(list, ident) end
		idList = list
	end
	rebuildList()
	-- display name gets the badge, the @handle / plain username never does
	local function renameWith(ident, t)
		if not (t:find(ident.name, 1, true) or t:find(ident.disp, 1, true)) then return t end
		local new = t:gsub("@" .. escPat(ident.name) .. "%f[^%w_]", HANDLE_MARK)
		new = new:gsub(word(ident.disp), lit(ident.fakeDisp))
		if ident.name ~= ident.disp then new = new:gsub(word(ident.name), lit(ident.fakeUser)) end
		return (new:gsub(HANDLE_MARK, lit("@" .. ident.fakeUser)))
	end
	local function renameAll(t)
		for _, ident in ipairs(idList) do t = renameWith(ident, t) end
		return t
	end
	local processText, processImg
	-- once a label/image has shown a name, re-apply the instant Roblox rewrites it
	-- (no more real name flashing between passes)
	local function watch(d, prop, fn)
		if smWatched[d] then return end
		smWatched[d] = true
		m:Conn(d:GetPropertyChangedSignal(prop), function()
			if m.Enabled then fn(d) end
		end)
	end
	function processText(d)
		local t = d.Text
		local rec = smText[d]
		-- Roblox/the game changed the text since our edit: that's the new original
		if rec and t ~= rec.fake then smText[d] = nil rec = nil end
		-- always rebuild from the original, so setting changes never stack edits
		local base = rec and rec.orig or t
		if base == "" then return end
		local new = renameAll(base)
		if new ~= base then
			smText[d] = { orig = base, fake = new }
			watch(d, "Text", processText)
		end
		if new ~= t then d.Text = new end
	end
	function processImg(d)
		if not m.Values["Swap Avatar"] and next(others) == nil then return end
		local img = d.Image
		local rec = smImg[d]
		if rec and img ~= rec.fake then smImg[d] = nil rec = nil end
		-- rebuild from the original so changing the avatar ID takes effect
		local base = rec and rec.orig or img
		local new = base
		for _, ident in ipairs(idList) do
			if ident.avatarId and new:find(ident.id, 1, true) then
				-- whole number match, so the ID inside a longer number isn't touched; same thumbnail type/size, other user's avatar
				new = (new:gsub("%f[%d]" .. ident.id .. "%f[%D]", tostring(ident.avatarId)))
			end
		end
		if new == base then return end
		smImg[d] = { orig = base, fake = new }
		watch(d, "Image", processImg)
		if new ~= img then d.Image = new end
	end
	local function process(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then processText(d)
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then processImg(d) end
	end
	local function scrub(root)
		for i, d in ipairs(root:GetDescendants()) do
			if not m.Enabled then return end
			process(d)
			if i % 3000 == 0 then task.wait() end
		end
	end
	-- new UI gets handled the moment it appears (and once more after Roblox fills it in)
	local function hookRoot(root)
		m:Conn(root.DescendantAdded, function(d)
			if not m.Enabled then return end
			if d:IsA("GuiObject") then
				pcall(process, d)
				task.defer(function() if m.Enabled and d.Parent then pcall(process, d) end end)
			end
		end)
	end
	hookRoot(CoreGui)
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if pg then hookRoot(pg) end
	local function hookChar(char)
		hookRoot(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum and m.Enabled then
			local function fixHum()
				local _, fake = smNames(m)
				if hum.DisplayName ~= fake then
					if smHum[hum] == nil then smHum[hum] = hum.DisplayName end
					pcall(function() hum.DisplayName = fake end)
				end
			end
			fixHum()
			m:Conn(hum:GetPropertyChangedSignal("DisplayName"), function() if m.Enabled then fixHum() end end)
			m.FixHum = fixHum
		end
		task.delay(1, function() smApplyAvatar(m) end)
	end
	if LP.Character then task.spawn(hookChar, LP.Character) end
	m:Conn(LP.CharacterAdded, hookChar)
	m.RefreshAvatar = function()
		pcall(scrub, CoreGui)
		pg = LP:FindFirstChildOfClass("PlayerGui")
		if pg then pcall(scrub, pg) end
		if LP.Character then pcall(scrub, LP.Character) end
	end

	---------- other players' aliases (from the registry)
	-- the avatar state of one other player; it reads Enabled / Values through the module so the shared avatar code works unchanged
	local seeValues = { ["Swap Avatar"] = true }
	local function newState()
		return setmetatable({}, { __index = function(_, k)
			if k == "Enabled" then return m.Enabled and m.Values["See Others"] and true or false end
			if k == "Values" then return seeValues end
		end })
	end
	local hookedChars, hookedPlayers = {}, {}
	local function otherPlayer(uid) return Players:GetPlayerByUserId(tonumber(uid) or 0) end
	-- the game's own nametag copies the humanoid display name when it changes and does not follow it back, so labels on their character that
	-- still show the old alias are set back by hand (labels we renamed ourselves go back to their recorded original)
	local function unfake(char, ident)
		if not (char and ident.fakeDisp and ident.disp and ident.name) then return end
		local back = { [ident.fakeDisp] = ident.disp, ["@" .. tostring(ident.fakeUser)] = "@" .. ident.name }
		if ident.fakeUser then back[ident.fakeUser] = ident.name end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local rec = smText[d]
				if rec then
					-- a label we renamed ourselves: back to the text it had before (the next pass renames it again if a name in it is still aliased)
					if d.Text == rec.fake then pcall(function() d.Text = rec.orig end) end
					smText[d] = nil
				else
					local text = back[d.Text]
					if text then pcall(function() d.Text = text end) end
				end
			end
		end
	end
	local function dropOther(uid, quiet)
		local ident = others[uid]
		if not ident then return end
		others[uid] = nil
		rebuildList() -- before the labels are set back: their change signals run processText, which must no longer know this alias
		smRestoreAvatar(ident.state)
		local plr = otherPlayer(uid)
		if plr then unfake(plr.Character, ident) end
		local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum and smHum[hum] ~= nil then
			pcall(function() hum.DisplayName = smHum[hum] end)
			smHum[hum] = nil
		end
		if not quiet then rebuildList() end
	end
	local function applyOthers()
		for uid, ident in pairs(others) do
			local plr = otherPlayer(uid)
			local char = plr and plr.Character
			if plr and not hookedPlayers[plr] then
				hookedPlayers[plr] = true
				m:Conn(plr.CharacterAdded, function() task.delay(1, function() if m.Enabled and m.ApplyOthers then pcall(m.ApplyOthers) end end) end)
			end
			if char then
				if not hookedChars[char] then
					hookedChars[char] = true
					hookRoot(char)
					pcall(scrub, char)
				end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.DisplayName ~= ident.fakeDisp then
					if smHum[hum] == nil then smHum[hum] = hum.DisplayName end
					pcall(function() hum.DisplayName = ident.fakeDisp end)
				end
				smApplyAvatar(ident.state, char, ident.avatarId or false)
			end
		end
	end
	m.ApplyOthers = applyOthers
	local function dropAllOthers()
		for uid in pairs(others) do dropOther(uid, true) end
		rebuildList()
	end
	m.DropOthers = dropAllOthers
	m:Conn(Players.PlayerRemoving, function(plr)
		if others[tostring(plr.UserId)] then dropOther(tostring(plr.UserId)) end
	end)

	-- alias sharing removed: it uploaded your device id (RbxAnalyticsService client id), user id and alias to an outside server

	-- slow full pass: catches anything the signals missed, applies setting changes, prunes dead entries
	local pass = 0
	while m.Enabled do
		rebuildList() -- picks up changed names / badge / avatar settings
		pcall(scrub, CoreGui)
		pg = LP:FindFirstChildOfClass("PlayerGui")
		if pg then pcall(scrub, pg) end
		if LP.Character then pcall(scrub, LP.Character) end
		for _, ident in pairs(others) do
			local plr = otherPlayer(ident.id)
			if plr and plr.Character then pcall(scrub, plr.Character) end
		end
		if m.FixHum then pcall(m.FixHum) end
		smApplyAvatar(m)
		pcall(applyOthers)
		for d in pairs(smText) do if not d.Parent then smText[d] = nil smWatched[d] = nil end end
		for d in pairs(smImg) do if not d.Parent then smImg[d] = nil smWatched[d] = nil end end
		pass += 1
		task.wait(3) -- perf: new UI and text changes are caught by signals, this full sweep is only a safety net
	end
end, function(m)
	m.FixHum = nil
	m.RefreshAvatar = nil
	if m.ClearMine then task.spawn(m.ClearMine) end
	if m.DropOthers then pcall(m.DropOthers) end
	m.ApplyOthers, m.DropOthers, m.FetchOthers, m.Publish, m.ClearMine = nil, nil, nil, nil, nil
	smRestoreAvatar(m)
	table.clear(smWatched) -- their connections were in m.Conns, already disconnected
	smRestoreText()
	smRestoreImg()
end)
-- name/badge changes are picked up by the next pass (it rebuilds from the original text)
local function oneLine(v) return (tostring(v):gsub("[\r\n]", ""):sub(1, 40)) end
streamer:Text("Display Name", "shyware", "empty = your real name", nil, oneLine)
streamer:Text("Handle", "shyware", "empty = your real @handle", nil, function(v)
	return (oneLine(v):gsub("^@", ""):gsub("%s", "")) -- no @ or spaces, Roblox adds the @
end)
streamer:Bool("Verified Badge", false)
streamer:Text("Avatar User ID", "1", "any Roblox user ID (1 = Roblox)", function(_, m)
	smApplyAvatar(m)
end, function(v)
	return (tostring(v):gsub("%D", ""):sub(1, 20)) -- digits only
end)
streamer:Bool("Swap Avatar", true, function(v, m)
	if v then
		smApplyAvatar(m)
		if m.RefreshAvatar then m.RefreshAvatar() end
	else
		smRestoreImg()
		smRestoreAvatar(m)
	end
end)

---------- Utility: FPS Boost (turns effects off instead of deleting them, so it's reversible)
local fpsSaved = {} -- instance -> { property, old value }
local FX_CLASSES = { "ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles", "PointLight", "SpotLight", "SurfaceLight" }
local function fpsOff(v)
	if v.Name:find("^shyware") then return end -- our own effects (Rain / Snow particles) stay on
	local prop, off
	for _, c in ipairs(FX_CLASSES) do
		if v:IsA(c) then prop, off = "Enabled", false break end
	end
	if not prop and (v:IsA("Decal") or v:IsA("Texture")) then prop, off = "Transparency", 1 end
	if not prop and v:IsA("PostEffect") and v.Parent == Lighting and not v.Name:find("^shyware") then prop, off = "Enabled", false end
	if not prop then return end
	if fpsSaved[v] == nil then fpsSaved[v] = { prop, v[prop] } end
	v[prop] = off
end
addModule("Utility", "FPS Boost", "Turns off particles, lights, decals and shadows", function(m)
	if fpsSaved[Lighting] == nil then fpsSaved[Lighting] = { "GlobalShadows", Lighting.GlobalShadows } end
	Lighting.GlobalShadows = false
	for _, v in ipairs(Lighting:GetChildren()) do pcall(fpsOff, v) end
	m:Conn(workspace.DescendantAdded, function(d) task.defer(function() if m.Enabled then pcall(fpsOff, d) end end) end)
	for i, d in ipairs(workspace:GetDescendants()) do
		if not m.Enabled then return end
		pcall(fpsOff, d)
		if i % 4000 == 0 then task.wait() end
	end
end, function()
	for v, s in pairs(fpsSaved) do
		if v.Parent or v == Lighting then pcall(function() v[s[1]] = s[2] end) end
	end
	table.clear(fpsSaved)
end)

---------- Utility: Kill Sound (only you hear it; Rivals-style games)
local KILL_PRESETS = { Snowgrave = "rbxassetid://87769213130421", Default = "rbxassetid://16537449730" }
local function killSoundId(m)
	local custom = m.Values["Custom ID"]
	if custom ~= "" then return "rbxassetid://" .. custom end
	return KILL_PRESETS[m.Values.Sound]
end
local killSound = addModule("Utility", "Kill Sound", "Replaces your kill sound effect", function(m)
	local ps = LP:WaitForChild("PlayerScripts", 10)
	local cur = ps
	for _, n in ipairs({ "Modules", "ClientReplicatedClasses", "ClientFighter", "ClientItem", "ClientViewModel" }) do
		cur = cur and cur:FindFirstChild(n)
	end
	if not cur then
		notify("Kill Sound", "This game doesn't have Rivals-style kill sounds.", 3.5)
		task.defer(function() m:Set(false) end)
		return
	end
	m:Conn(cur.ChildAdded, function(v)
		if v:IsA("Sound") then
			local id = killSoundId(m)
			if v.SoundId ~= id then
				v.SoundId = id
				v.PlaybackSpeed = 1
				v.Volume = 1
			end
		end
	end)
end, function() end)
killSound:Mode("Sound", { "Snowgrave", "Default" }, "Snowgrave")
killSound:Text("Custom ID", "", "sound ID (overrides the preset)", nil, function(v)
	return (tostring(v):gsub("%D", ""):sub(1, 20))
end)

---------- Utility: Anti AFK
addModule("Utility", "Anti AFK", "Prevents the 20 minute idle kick", function(m)
	local VU = svc("VirtualUser")
	m:Conn(LP.Idled, function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
end, function() end)

---------------------------------------------------------------- kbau hub modules (Combat / Movement / ESP / Utility)
do
	local ReplicatedStorage = svc("ReplicatedStorage")

	-- game-specific lookups carried over from the kbau hub Rivals script
	-- [names, paths, arg slots | build unknown | source kbau hub script | not verified live]
	-- Silent Aim entry: [ClientFighter:GetCameraData(), reached through FighterController:GetFighter(LP) and the
	--   class behind its metatable | live Rivals build, observed in-game 2026-11-23 | confirmed]. Every gun shot
	--   (ItemTypes.Gun StartShooting, and _LocalTracers for the visuals) calls it. It builds the camera data from
	--   workspace.CurrentCamera and returns (cameraData, rayResult); the data goes to the server in
	--   Remotes.Replication.Fighter.UseItem. Aiming the camera for the duration of that one call aims the shot,
	--   and the camera is put back before the call returns, so nothing moves on screen.
	local RIVALS = {
		ShotCaller = "ItemTypes.Gun", -- only aim when the call comes from the gun code (not knife, jump pad, ...)
		SetControls = { "Remotes", "Replication", "Fighter", "SetControls" },
	}

	local function isAlive(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end
	local function rootOf(char) return char and char:FindFirstChild("HumanoidRootPart") end
	local function myHum() return LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") end

	-- valid target = in my match and not on my team (the alive check stays with the caller)
	-- [Player attributes TeamID (same value = teammates) and EnvironmentID (same value = same match) | live Rivals build,
	--  probed via Potassium 2026-11-24 | confirmed live; Player.Team is nil for everyone]
	-- Players in other matches carry a different EnvironmentID, players in the lobby carry none.
	-- One local on purpose: the main chunk is at Luau's 200-local limit.
	local function isEnemy(plr)
		if plr == LP then return false end
		local env = LP:GetAttribute("EnvironmentID")
		if env ~= nil and plr:GetAttribute("EnvironmentID") ~= env then return false end
		if LP.Team ~= nil and plr.Team == LP.Team then return false end
		local team = LP:GetAttribute("TeamID")
		if team ~= nil and plr:GetAttribute("TeamID") == team then return false end
		return true
	end

	-- perf: candidate heads are cached and refreshed 4x a second, so the per-frame work is one
	-- projection per player; raycast params are built once and the raycast only runs inside the FOV
	local aimCache, aimCacheAt = {}, 0
	local aimParams, aimParamsFor = RaycastParams.new(), nil
	aimParams.FilterType = Enum.RaycastFilterType.Exclude
	local function refreshAimCache()
		table.clear(aimCache)
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr ~= LP and plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local head = char and char:FindFirstChild("Head")
			if hum and head then aimCache[#aimCache + 1] = { plr = plr, char = char, hum = hum, head = head } end
		end
	end

	local function ensureAimCache()
		local now = os.clock()
		if now - aimCacheAt > 0.25 then aimCacheAt = now refreshAimCache() end
	end

	-- NoMiss target: the closest living player by distance; no FOV and no visibility check; returns plr, head
	local function closestHead()
		local cam = workspace.CurrentCamera
		if not cam then return nil end
		ensureAimCache()
		local camPos = cam.CFrame.Position
		local bestDist, bestPlr, bestHead = math.huge, nil, nil
		for _, e in ipairs(aimCache) do
			local head = e.head
			if head.Parent and e.hum.Health > 0 and isEnemy(e.plr) and not (Shy.NoKatanaOn and Shy.IsDeflecting(e.plr)) then
				local d = (head.Position - camPos).Magnitude
				if d < bestDist then bestDist, bestPlr, bestHead = d, e.plr, head end
			end
		end
		return bestPlr, bestHead
	end

	-- closest visible head to the screen centre inside a pixel-diameter FOV; returns plr, head
	local function aimCandidate(fovPx)
		local cam = workspace.CurrentCamera
		if not cam then return nil end
		ensureAimCache()
		if aimParamsFor ~= LP.Character then
			aimParamsFor = LP.Character
			aimParams.FilterDescendantsInstances = { LP.Character }
		end
		local vp = cam.ViewportSize
		local cx, cy = vp.X / 2, vp.Y / 2
		local camPos = cam.CFrame.Position
		local bestDist, bestPlr, bestHead = fovPx / 2, nil, nil
		for _, e in ipairs(aimCache) do
			local head = e.head
			if head.Parent and e.hum.Health > 0 and not (Shy.NoKatanaOn and Shy.IsDeflecting(e.plr)) then
				local sp, onScreen = cam:WorldToViewportPoint(head.Position)
				if onScreen then
					local dx, dy = sp.X - cx, sp.Y - cy
					local d = math.sqrt(dx * dx + dy * dy)
					if d <= bestDist then
						local hit = workspace:Raycast(camPos, head.Position - camPos, aimParams)
						if not hit or hit.Instance:IsDescendantOf(e.char) then bestDist, bestPlr, bestHead = d, e.plr, head end
					end
				end
			end
		end
		return bestPlr, bestHead
	end

	local flyMod, followMod

	---------- Combat: Aim Snap
	local aimSnap = addModule("Combat", "Aim Snap", "Snaps the camera onto the head nearest the crosshair", function(m)
		RunService:BindToRenderStep("shywareAimSnap", Enum.RenderPriority.Camera.Value + 1, function()
			if (followMod and followMod.Enabled) or (rageBotMod and rageBotMod.Enabled) or (Shy.KnifeRage and Shy.KnifeRage.Enabled) then return end
			local cam = workspace.CurrentCamera
			if not (cam and LP.Character) then return end
			local _, head = aimCandidate(m.Values.FOV)
			if head then cam.CFrame = CFrame.new(cam.CFrame.Position, head.Position) end
		end)
	end, function()
		pcall(function() RunService:UnbindFromRenderStep("shywareAimSnap") end)
	end)
	aimSnap:Slider("FOV", 50, 1500, 120, 10)

	---------- Shot hook shared by Silent Aim, NoMiss, and RageBot (wraps ClientFighter:GetCameraData, restored when unused)
	local silentMod, noMissMod, rageBotMod
	local shot = { cls = nil, original = nil, hook = nil, users = 0 }
	-- RageBot and NoMiss use the closest player; Silent Aim uses the nearest visible head inside its FOV.
	local function pickShotTarget()
		if rageBotMod and rageBotMod.AimHead and rageBotMod.AimHead.Parent then
			return rageBotMod.AimHead, "RageRedirects"
		end
		if noMissMod and noMissMod.Enabled then
			local _, head = closestHead()
			if head then return head, "NoMissRedirects" end
		end
		if silentMod and silentMod.Enabled then
			local _, head = aimCandidate(silentMod.Values.FOV)
			if head then return head, "SilentRedirects" end
		end
		return nil
	end
	-- NoMiss/RageBot through walls: the server blocks a shot whose line from the shot origin to the target crosses
	-- geometry, so the origin is moved along the line to just past each blocking surface (at most maxShift
	-- studs from where you stand). Returns the new origin, or nil when the line is already clear or the walls
	-- are further than maxShift. [Whether the server accepts a moved origin is the open question, see Max Shift.]
	-- [GameplayUtility:GetRaycastWhitelist(EnvironmentID) | live Rivals build, read from the decompiled module and
	--   run in-game 2026-11-23 (lobby only: env nil -> tag "RaycastWhitelist") | confirmed in lobby, match env unverified]
	-- The game's own shot raycast (GameplayUtility:GetEntitiesFromRaycast) is an Include ray against the parts tagged
	-- "RaycastWhitelist"..EnvironmentID plus enemy hitboxes, so only those tagged parts are walls. Casting an Exclude
	-- ray against everything but your character counted props, glass and other players as walls and ran out of steps.
	local wallParams = RaycastParams.new()
	local wallUtil
	local function wallWhitelist(fighter)
		if not wallUtil then
			local ok, mod = pcall(function() return require(ReplicatedStorage.Modules.GameplayUtility) end)
			if ok and type(mod) == "table" then wallUtil = mod end
		end
		if not (wallUtil and fighter) then return nil end
		local okE, env = pcall(fighter.Get, fighter, "EnvironmentID")
		local okW, list = pcall(wallUtil.GetRaycastWhitelist, wallUtil, okE and env or nil)
		if okW and type(list) == "table" and #list > 0 then return list end
		return nil
	end
	local function throughWallOrigin(from, head, maxShift, fighter)
		local target = head.Position
		local dist = (target - from).Magnitude
		if dist < 1 then return nil end
		local unit = (target - from) / dist
		local list = wallWhitelist(fighter)
		if list then
			wallParams.FilterType = Enum.RaycastFilterType.Include
			wallParams.FilterDescendantsInstances = list
		else
			wallParams.FilterType = Enum.RaycastFilterType.Exclude
			wallParams.FilterDescendantsInstances = { LP.Character }
		end
		local pos = from
		for _ = 1, 16 do
			local hit = workspace:Raycast(pos, target - pos, wallParams)
			if not hit or hit.Instance:IsDescendantOf(head.Parent) then
				if pos == from then return nil end
				return pos
			end
			pos = hit.Position + unit * 1
			if (pos - from).Magnitude >= dist then return pos end
			if (pos - from).Magnitude > maxShift then
				Shy.RageTooFar = (Shy.RageTooFar or 0) + 1
				return nil
			end
		end
		return nil
	end
	local function acquireShotHook()
		if shot.users == 0 then
			local cls
			local okC, FC = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
			if okC and type(FC) == "table" then
				local okF, fighter = pcall(FC.GetFighter, FC, LP)
				local mt = okF and fighter and getmetatable(fighter)
				cls = mt and mt.__index
			end
			if not (type(cls) == "table" and type(cls.GetCameraData) == "function") then return false end
			local original = cls.GetCameraData
			local function hook(self, ...)
				if shot.users > 0 and self.IsLocalPlayer then
					Shy.HK = Shy.HK or { entry = 0, pick = 0, trace = 0 } -- why a hooked shot was or was not redirected
					Shy.HK.entry += 1
					local cam = workspace.CurrentCamera
					local head, counter = pickShotTarget()
					if head then Shy.HK.pick += 1 end
					-- the traceback is only built when a target exists
					if cam and head and debug.traceback("", 2):find(RIVALS.ShotCaller, 1, true) then
						Shy.HK.trace += 1
						local saved = cam.CFrame
						local origin = saved.Position
						if counter == "RageRedirects" and rageBotMod and typeof(rageBotMod.ShotOrigin) == "Vector3" then origin = rageBotMod.ShotOrigin end
						if counter == "RageRedirects" or counter == "NoMissRedirects" then
							local mod = counter == "RageRedirects" and rageBotMod or noMissMod
							local maxShift = mod.Values["Max Shift"]
							local moved
							if maxShift > 0 then
								local okM, res = pcall(throughWallOrigin, origin, head, maxShift, self)
								if okM then moved = res else Shy.RageHookErr = "wall: " .. tostring(res) end
							end
							if moved then
								Shy.RageShifted = (Shy.RageShifted or 0) + 1
								Shy.RageLastShift = (moved - origin).Magnitude
								origin = moved
							end
						end
						cam.CFrame = CFrame.new(origin, head.Position)
						Shy.HK.stage = "shift-done"
						local aimed = cam.CFrame
						-- [CameraController:GetCameraCFrame | live Rivals build, seen as a constant of the original GetCameraData 2026-11-24 |
						--  the payload carries two camera CFrames, one from workspace.CurrentCamera and one from this controller; a redirected shot
						--  that only moves the first one sends two cameras that disagree. Not yet confirmed to be what the server checks]
						-- off by default: handing the game an executor closure to call taints the thread and its next require fails (live error: "Cannot require a non-RobloxScript module from a RobloxScript")
						local ctl = Shy.CamPatch and Shy.CamCtl or nil
						if Shy.CamPatch and ctl == nil then
							local okC, c = pcall(function() return require(LP.PlayerScripts.Controllers.CameraController) end)
							Shy.CamCtl = (okC and type(c) == "table") and c or false
							ctl = Shy.CamCtl
						end
						local hadGet
						if ctl then
							hadGet = rawget(ctl, "GetCameraCFrame")
							ctl.GetCameraCFrame = function() return aimed end
						end
						Shy.HK.stage = "calling-original"
						local r = table.pack(pcall(original, self, ...))
						Shy.HK.stage = "original-returned ok=" .. tostring(r[1]) .. " ctl=" .. tostring(ctl ~= nil and ctl ~= false) .. (r[1] and "" or (" err=" .. tostring(r[2])))
						if ctl then ctl.GetCameraCFrame = hadGet end -- nil removes the shadow and the class method shows through again
						if not r[1] and ctl then -- the patched camera broke the original: keep the error, then shoot again unpatched so the shot still goes out
							Shy.RageHookErr = tostring(r[2])
							r = table.pack(pcall(original, self, ...))
						end
						cam.CFrame = saved
						if not r[1] then error(r[2], 0) end
						Shy[counter] = (Shy[counter] or 0) + 1
						if counter == "RageRedirects" then
							Shy.RageLastShot = r -- pcall pack: [1]=ok, [2]=camera data, [3]=the game's own ray result
							-- the two camera CFrames inside the payload (keys "\0" and "\1") must agree: your own shots show them matching
							local c0, c1 = type(r[2]) == "table" and r[2]["\0"], type(r[2]) == "table" and r[2]["\1"]
							if typeof(c0) == "CFrame" and typeof(c1) == "CFrame" then Shy.RageCamDot = c0.LookVector:Dot(c1.LookVector) end
						end
						return table.unpack(r, 2, r.n)
					end
				end
				-- passive shot log (Shy.ShotLog(true)): records the camera data and the game's ray for your own shots, changes nothing
				if Shy.ShotLogHeld and self.IsLocalPlayer and debug.traceback("", 2):find(RIVALS.ShotCaller, 1, true) then
					local r = table.pack(pcall(original, self, ...))
					if not r[1] then error(r[2], 0) end
					Shy.ShotLogData = Shy.ShotLogData or {}
					local ray = r[3]
					local inst = type(ray) == "table" and ray.Instance or nil
					local model = inst and inst:FindFirstAncestorOfClass("Model")
					table.insert(Shy.ShotLogData, { t = os.clock(), cam = r[2], ray = ray, hit = inst and inst:GetFullName() or "nothing", hitPlayer = model and Players:GetPlayerFromCharacter(model) and Players:GetPlayerFromCharacter(model).Name or nil, pack = r })
					if #Shy.ShotLogData > 12 then table.remove(Shy.ShotLogData, 1) end
					return table.unpack(r, 2, r.n)
				end
				return original(self, ...)
			end
			cls.GetCameraData = hook
			shot.cls, shot.original, shot.hook = cls, original, hook
		end
		shot.users += 1
		return true
	end
	local function releaseShotHook()
		shot.users = math.max(0, shot.users - 1)
		if shot.users == 0 and shot.cls then
			-- if something else wrapped it meanwhile, the hook stays but passes straight through
			if shot.cls.GetCameraData == shot.hook then shot.cls.GetCameraData = shot.original end
			shot.cls, shot.original, shot.hook = nil, nil, nil
		end
	end
	function Shy.ShotLog(on) -- holds the shot hook open just for logging; false releases it
		if on and not Shy.ShotLogHeld then Shy.ShotLogHeld = acquireShotHook() and true or false
		elseif not on and Shy.ShotLogHeld then Shy.ShotLogHeld = false releaseShotHook() end
		return Shy.ShotLogHeld
	end

	---------- Combat: Silent Aim
	silentMod = addModule("Combat", "Silent Aim", "Redirects your shots to the head nearest the crosshair", function(m)
		if not acquireShotHook() then
			notify("Silent Aim", "Shot code not found, join a match and try again.", 3.5)
			task.defer(function() m:Set(false) end)
			return
		end
		m.HasShotHook = true
	end, function(m)
		if m.HasShotHook then m.HasShotHook = false releaseShotHook() end
	end)
	silentMod:Slider("FOV", 50, 1500, 120, 10) -- target radius around the crosshair in pixels; no circle is drawn

	---------- Combat: NoMiss (every shot goes to the closest player: through walls, no FOV limit)
	noMissMod = addModule("Combat", "NoMiss", "Aims every shot at the closest player, through walls, no FOV limit", function(m)
		if not acquireShotHook() then
			notify("NoMiss", "Shot code not found, join a match and try again.", 3.5)
			task.defer(function() m:Set(false) end)
			return
		end
		m.HasShotHook = true
	end, function(m)
		if m.HasShotHook then m.HasShotHook = false releaseShotHook() end
	end)
	noMissMod:Slider("Max Shift", 0, 80, 20, 1) -- studs the shot origin may move to get past walls; 0 = off

	---------- Combat: Rapid Fire (shortens the gun's own shot cooldown, on your side only)
	-- [ItemTypes.Gun StartShooting sets _shoot_cooldown = tick() + Info.ShootCooldown (BurstCooldown / QuickShotCooldown for bursts and quick shots) and then
	--  fires item.Shot; it refuses to shoot while tick() < _shoot_cooldown | live Rivals build, ItemTypes.Gun decompiled 2026-11-25 | confirmed in the source]
	-- [fighter.EquippedItem is the held item (same lookup RageBot uses) | live Rivals build, confirmed live 2026-11-24]
	-- [UNVERIFIED: whether the server accepts shots faster than the item's own ShootCooldown. The shot goes out through Fighter:Input -> UseItem and the
	--  server's cooldown check was not read. Test on a range dummy: the damage numbers per second must rise with the multiplier. If they do not, the
	--  server drops the extra shots and this module only changes what you see on your screen.]
	do
		local FC
		local function heldItem()
			if not FC then
				local ok, c = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
				if not ok or type(c) ~= "table" then return nil end
				FC = c
			end
			local okF, fighter = pcall(FC.GetFighter, FC, LP)
			if not okF or not fighter then return nil end
			local okI, item = pcall(function() return fighter.EquippedItem end)
			return okI and item or nil
		end
		local hooks = {} -- item -> its Shot connection
		local rapid = addModule("Combat", "Rapid Fire", "Shoots faster than the gun's normal fire rate (the server may still limit it)", function(m)
			local acc = 0.25
			m:Conn(RunService.Heartbeat, function(dt)
				acc += dt
				if acc < 0.25 then return end -- the held item changes rarely
				acc = 0
				local item = heldItem()
				if not item or hooks[item] then return end -- a non-gun item is skipped without a message
				local okS, sig = pcall(function() return item.Shot end)
				if not (okS and type(sig) == "table" and type(sig.Connect) == "function" and type(item._shoot_cooldown) == "number") then return end
				local okC, c = pcall(sig.Connect, sig, function()
					if not m.Enabled then return end
					local left = item._shoot_cooldown - tick()
					if left > 0 and left < 5 then item._shoot_cooldown = tick() + left / m.Values.Multiplier end
				end)
				if okC and c then hooks[item] = c end
			end)
		end, function()
			for item, c in pairs(hooks) do
				pcall(function() c:Disconnect() end)
				hooks[item] = nil
			end
		end)
		rapid:Slider("Multiplier", 1, 10, 2, 0.5)
		-- RageBot reads this: its own Fire Rate is multiplied while Rapid Fire is on (the gun's shortened cooldown is what lets those shots through)
		Shy.RapidFireMult = function() return (rapid.Enabled and rapid.Values.Multiplier) or 1 end
	end

	---------- Combat: NoKatana (Silent Aim, NoMiss, Aim Snap and Triggerbot skip a player whose katana is deflecting)
	-- [Katana.StartAiming sets _deflect_cooldown = tick() + Info.DeflectDuration + Info.DeflectCooldown and _StartDeflecting plays the viewmodel animation
	--  "DeflectIdle" for DeflectDuration; ItemLibrary.Items.Katana: DeflectDuration 1, DeflectCooldown 4, no other item has a deflect | live Rivals build,
	--  Items.Katana decompiled and ItemLibrary read 2026-11-25 | confirmed in the source and the data]
	-- [UNVERIFIED for other players: that their client-side Katana item runs StartAiming / _StartDeflecting when the server replicates their deflect. Two tells
	--  read exactly that: the item's own deflect window, and the deflect animation playing on their viewmodel / character. Check in a match against a katana:
	--  turn the module on, let them deflect, and look at shyware.NoKatanaSeen (counts the frames a deflect was seen).]
	do
		local FC, deflectIds
		local lastSeen = setmetatable({}, { __mode = "k" })
		local vmOf = setmetatable({}, { __mode = "k" })
		local function fighterOf(plr)
			if not FC then
				local ok, c = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
				if not ok or type(c) ~= "table" then return nil end
				FC = c
			end
			local ok, fighter = pcall(FC.GetFighter, FC, plr)
			return ok and fighter or nil
		end
		-- 1) the item's own deflect window (the last StartAiming made _deflect_cooldown = start + DeflectDuration + DeflectCooldown)
		local function windowDeflecting(plr, tail)
			local fighter = fighterOf(plr)
			local item = fighter and fighter.EquippedItem
			if type(item) ~= "table" then return false end
			local cd, info = item._deflect_cooldown, item.Info
			if type(cd) ~= "number" or type(info) ~= "table" or type(info.DeflectDuration) ~= "number" then return false end
			return tick() < cd - (info.DeflectCooldown or 0) + tail
		end
		-- 2) the deflect animations (AnimationLibrary entries whose key contains "deflect") playing on their viewmodel or character
		local function animationIds()
			if deflectIds then return deflectIds end
			local ok, lib = pcall(function() return require(ReplicatedStorage.Modules.AnimationLibrary) end)
			if not ok or type(lib) ~= "table" or type(lib.Info) ~= "table" then return nil end
			deflectIds = {}
			for key, entry in pairs(lib.Info) do
				if type(key) == "string" and key:lower():find("deflect", 1, true) and type(entry) == "table" then
					local id = type(entry.AnimationID) == "string" and entry.AnimationID:match("%d+")
					if id then deflectIds[id] = true end
				end
			end
			return deflectIds
		end
		local function viewmodelOf(plr)
			local cached = vmOf[plr]
			if cached and cached.Parent then return cached end
			local folder = workspace:FindFirstChild("ViewModels")
			local first = folder and folder:FindFirstChild("FirstPerson")
			if not first then return nil end
			local prefix = plr.Name .. " - "
			for _, d in ipairs(first:GetChildren()) do
				if d:IsA("Model") and d.Name:sub(1, #prefix) == prefix then vmOf[plr] = d return d end
			end
			return nil
		end
		local function playing(holder, controllerName)
			local controller = holder and holder:FindFirstChild(controllerName)
			local animator = controller and controller:FindFirstChildOfClass("Animator")
			local ids = animationIds()
			if not (animator and ids) then return false end
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				local id = track.Animation and track.Animation.AnimationId:match("%d+")
				if id and ids[id] then return true end
			end
			return false
		end
		local noKatana
		local function deflecting(plr)
			local tail = noKatana and noKatana.Values.Tail or 0.2
			local now = os.clock()
			if windowDeflecting(plr, tail) or playing(viewmodelOf(plr), "AnimationController") or playing(plr.Character, "Humanoid") then
				lastSeen[plr] = now
				Shy.NoKatanaSeen = (Shy.NoKatanaSeen or 0) + 1
				return true
			end
			local seen = lastSeen[plr]
			return seen ~= nil and now - seen < tail -- the last frames of a deflect are not shot at either
		end
		noKatana = addModule("Combat", "NoKatana", "Aim modules and Triggerbot skip players whose katana is deflecting", function()
			Shy.IsDeflecting = deflecting
			Shy.NoKatanaOn = true
		end, function()
			Shy.NoKatanaOn = false
			table.clear(lastSeen)
		end)
		noKatana:Slider("Tail", 0, 0.5, 0.2, 0.05)
		Shy.IsDeflecting = deflecting -- present from the start, only read while NoKatanaOn
	end

	---------- Visual: AntiFlash (no flashbang blinding; the burst at the grenade can go too)
	-- [FighterInterface.Flashed (a class): AttemptToFlash -> Flash builds a FlashbangGui in PlayerGui, a ColorCorrectionEffect "Flashbang" in Lighting and a neon
	--  Part in front of the camera, and sends BlindedEffect to the server; Modules.Functions.FlashbangEffect spawns the burst Part (PointLight + Glow) in
	--  workspace and calls Flashed:AttemptToFlash | live Rivals build, both decompiled 2026-11-25 | confirmed in the source]
	do
		local FLASHED = { "Modules", "ClientReplicatedClasses", "ClientFighter", "FighterInterface", "Flashed" }
		local cls, origAttempt, origFlash, ourAttempt, ourFlash
		local function clean()
			local fx = Lighting:FindFirstChild("Flashbang")
			if fx then fx:Destroy() end
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			local gui = pg and pg:FindFirstChild("FlashbangGui")
			if gui then gui:Destroy() end
		end
		local antiFlash = addModule("Visual", "AntiFlash", "Flashbangs no longer blind you", function(m)
			local node = LP:WaitForChild("PlayerScripts", 10)
			for _, n in ipairs(FLASHED) do node = node and node:FindFirstChild(n) end
			local ok, class = false, nil
			if node then ok, class = pcall(function() return require(node) end) end
			if not (ok and type(class) == "table" and type(class.AttemptToFlash) == "function" and type(class.Flash) == "function") then
				notify("AntiFlash", "Flashbang code not found, join a match and try again.", 3.5)
				task.defer(function() m:Set(false) end)
				return
			end
			cls, origAttempt, origFlash = class, class.AttemptToFlash, class.Flash
			ourAttempt, ourFlash = function() end, function() end
			class.AttemptToFlash, class.Flash = ourAttempt, ourFlash
			clean() -- a flash that is already running
			-- belt and braces if a flash gets through some other way
			m:Conn(Lighting.ChildAdded, function(c) if c.Name == "Flashbang" then task.defer(function() c:Destroy() end) end end)
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			if pg then m:Conn(pg.ChildAdded, function(c) if c.Name == "FlashbangGui" then task.defer(function() c:Destroy() end) end end) end
			m:Conn(workspace.DescendantAdded, function(d)
				if m.Values["Hide Burst"] and d.Name == "FlashbangEffect" and d:IsA("BasePart") then
					task.defer(function() d.Transparency = 1 for _, x in ipairs(d:GetDescendants()) do if x:IsA("PointLight") then x.Enabled = false elseif x:IsA("ParticleEmitter") then x.Enabled = false end end end)
				end
			end)
		end, function()
			if cls then
				if cls.AttemptToFlash == ourAttempt then cls.AttemptToFlash = origAttempt end
				if cls.Flash == ourFlash then cls.Flash = origFlash end
			end
			cls, origAttempt, origFlash, ourAttempt, ourFlash = nil, nil, nil, nil, nil
		end)
		antiFlash:Bool("Hide Burst", true)
	end

	---------- Movement: Fly
	local flyBV, flyBG
	local function flyClean()
		if flyBV then flyBV:Destroy() flyBV = nil end
		if flyBG then flyBG:Destroy() flyBG = nil end
	end
	flyMod = addModule("Movement", "Fly", "Fly in the direction you move", function(m)
		local function setup(char)
			flyClean()
			local root = char:WaitForChild("HumanoidRootPart", 5)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (root and hum and m.Enabled) then return end
			flyBV = create("BodyVelocity", { MaxForce = Vector3.new(1e6, 1e6, 1e6), Velocity = Vector3.zero, Parent = root })
			flyBG = create("BodyGyro", { MaxTorque = Vector3.new(1e6, 1e6, 1e6), P = 10000, Parent = root })
			hum:ChangeState(Enum.HumanoidStateType.Swimming)
		end
		if LP.Character then task.spawn(setup, LP.Character) end
		m:Conn(LP.CharacterAdded, function(char) task.wait(0.5) setup(char) end)
		m:Conn(RunService.Heartbeat, function()
			local hum = myHum()
			local cam = workspace.CurrentCamera
			if not (flyBV and flyBG and hum and cam) then return end
			local dir = hum.MoveDirection
			flyBV.Velocity = dir.Magnitude > 0 and dir * m.Values.Speed or Vector3.zero
			flyBG.CFrame = cam.CFrame
			if hum:GetState() ~= Enum.HumanoidStateType.Swimming then hum:ChangeState(Enum.HumanoidStateType.Swimming) end
		end)
	end, function()
		flyClean()
		local hum = myHum()
		if hum and hum:GetState() == Enum.HumanoidStateType.Swimming then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end)
	flyMod:Slider("Speed", 20, 200, 70, 1)

	---------- Movement: Noclip (only parts it switched off get switched back on)
	local noclipSaved = {}
	addModule("Movement", "Noclip", "Walk through walls", function(m)
		-- perf: the character's part list is built once per character instead of every physics step
		local parts, listFor = {}, nil
		m:Conn(RunService.Stepped, function()
			local char = LP.Character
			if not char then return end
			if listFor ~= char then
				listFor = char
				table.clear(parts)
				for _, d in ipairs(char:GetDescendants()) do
					if d:IsA("BasePart") then table.insert(parts, d) end
				end
				m:Conn(char.DescendantAdded, function(d)
					if d:IsA("BasePart") then table.insert(parts, d) end
				end)
			end
			for _, p in ipairs(parts) do
				if p.CanCollide then
					noclipSaved[p] = true
					p.CanCollide = false
				end
			end
		end)
	end, function()
		for p in pairs(noclipSaved) do if p.Parent then p.CanCollide = true end end
		table.clear(noclipSaved)
	end)

	---------- Movement: Infinite Jump
	addModule("Movement", "Infinite Jump", "Jump again in mid-air", function(m)
		m:Conn(UIS.JumpRequest, function()
			if flyMod and flyMod.Enabled then return end
			local hum = myHum()
			if hum and hum:GetState() ~= Enum.HumanoidStateType.Jumping then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end)
	end, function() end)

	---------- Movement: MultiJump
	local multiJump = addModule("Movement", "MultiJump", "Unlimited air jumps after the held item's normal double jumps", function(m)
		local fighterController, itemLibrary
		m.JumpCount, m.ItemName = 0, nil
		local function heldJumpItem()
			if not fighterController then
				local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
				if not ok or type(controller) ~= "table" then return nil end
				fighterController = controller
			end
			if not itemLibrary then
				local ok, library = pcall(function() return require(ReplicatedStorage.Modules.ItemLibrary) end)
				if not ok or type(library) ~= "table" then return nil end
				itemLibrary = library
			end
			local okFighter, fighter = pcall(fighterController.GetFighter, fighterController, LP)
			if not okFighter or not fighter then return nil end
			local okItem, item = pcall(fighter.GetItem, fighter)
			local name
			if okItem and item then
				local okName, value = pcall(function() return item.Name end)
				if okName and type(value) == "string" then
					name = value
				else
					local okData, data = pcall(function() return item.Data end)
					if okData and type(data) == "table" and type(data.Name) == "string" then name = data.Name end
				end
			end
			if not name then
				local data = fighter.Data
				local id = data and data.LocalEquippedItemID
				if type(id) == "number" then name = itemLibrary.ItemOrder[id] end
			end
			local itemData = name and itemLibrary.Items[name]
			if itemData and (itemData.MaxDoubleJumps or 0) > 0 then return name, itemData end
			return nil
		end
		m:Conn(UIS.JumpRequest, function()
			if flyMod and flyMod.Enabled then return end
			local hum = myHum()
			if not (hum and hum.Health > 0) then return end
			local name, itemData = heldJumpItem()
			if not name then
				m.JumpCount, m.ItemName = 0, nil
				return
			end
			local grounded = hum.FloorMaterial ~= Enum.Material.Air
			if m.ItemName ~= name then
				m.ItemName = name
				m.JumpCount = grounded and 0 or math.huge
			elseif grounded then
				m.JumpCount = 0
			end
			m.JumpCount += 1
			if m.JumpCount <= (itemData.MaxDoubleJumps or 0) + 1 then return end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end, function() end)

	---------- Movement: Follow (floats above the nearest enemy, restores collisions on disable)
	local followSaved = {}
	local function nearestEnemyHead()
		local root = rootOf(LP.Character)
		if not root then return nil end
		local bestDist, bestHead, bestPlr = math.huge, nil, nil
		for _, plr in ipairs(Players:GetPlayers()) do
			local head = plr ~= LP and isAlive(plr) and isEnemy(plr) and plr.Character:FindFirstChild("Head")
			if head then
				local d = (root.Position - head.Position).Magnitude
				if d < bestDist then bestDist, bestHead, bestPlr = d, head, plr end
			end
		end
		return bestHead, bestPlr
	end
	followMod = addModule("Movement", "Follow", "Floats above the nearest enemy's head", function(m)
		if rageBotMod and rageBotMod.Enabled then rageBotMod:Set(false) end
		if Shy.KnifeRage and Shy.KnifeRage.Enabled then Shy.KnifeRage:Set(false) end
		local _, target = nearestEnemyHead()
		if not target then
			notify("Follow", "No enemy found!", 2)
			task.defer(function() m:Set(false) end)
			return
		end
		if LP.Character then
			for _, d in ipairs(LP.Character:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide then followSaved[d] = true d.CanCollide = false end
			end
		end
		m:Conn(RunService.RenderStepped, function()
			local head = target and isAlive(target) and target.Character:FindFirstChild("Head")
			if not head then
				local nh, np = nearestEnemyHead()
				if not nh then m:Set(false) return end
				head, target = nh, np
			end
			local root, cam, hum = rootOf(LP.Character), workspace.CurrentCamera, myHum()
			if root and cam then
				local keep = cam.CFrame
				root.CFrame = CFrame.new(head.Position + Vector3.new(0, m.Values.Height, 0))
				cam.CFrame = keep
				if hum then hum.AutoRotate = false hum.PlatformStand = true end
			end
		end)
	end, function()
		local hum = myHum()
		if hum then hum.AutoRotate = true hum.PlatformStand = false end
		for p in pairs(followSaved) do if p.Parent then p.CanCollide = true end end
		table.clear(followSaved)
	end)
	followMod:Slider("Height", 1, 30, 18, 1)

	---------- Combat: RageBot (kills every enemy in your match on its own, round after round)
	-- Position "Behind" / "Above": teleports next to the nearest enemy, to a spot that passed the safety checks below, holds it while
	-- firing, and goes back to where the round found you once nobody is left (it stays armed and waits for the next round).
	-- Position "Stay": no teleport, only shoots enemies in the open from where you stand.
	-- Shots are aimed through the shared shot hook from the spot's eye position; the trigger is the game's own mobile auto-shoot input.
	-- One engine, two modules: RageBot shoots, KnifeRage (m.Kind == "knife") stabs. The functions live in Shy fields because the main
	-- chunk is at Luau's local limit.
	function Shy.RageInit(m)
		m.AimHead, m.Target, m.Spot, m.ShotOrigin, m.ReturnCF, m.ReturnChar = nil, nil, nil, nil, nil, nil
		m.FireAcc, m.ScanAcc, m.HookTry, m.Firing, m.HookWarned, m.Engaged, m.AnyEnemy = 0, 0, 1, false, false, false, true
		m.RestUntil, m.LastHP, m.LastHurt = 0, nil, 0 -- retreat state: when it may engage again, last seen health, time of the last hit
		m.RoamOffset, m.RoamTarget, m.RoamNext = Vector3.zero, Vector3.zero, 0 -- constant movement around the spot
		Shy.Dbg = { nofighter = 0, hookfail = 0, hookwait = 0, scans = 0, noitem = 0, notarget = 0, nospot = 0, fired = 0 } -- why a tick did not shoot
		local fighterController, mechController
		local function localFighter()
			if not fighterController then
				local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
				if not ok or type(controller) ~= "table" then return nil end
				fighterController = controller
			end
			local ok, fighter = pcall(fighterController.GetFighter, fighterController, LP)
			return ok and fighter or nil
		end
		function m.Mech()
			if not mechController then
				local ok, c = pcall(function() return require(LP.PlayerScripts.Controllers.MechanicsController) end)
				if ok and type(c) == "table" then mechController = c end
			end
			return mechController
		end

		-- KnifeRage: needs the Knife in your loadout (it is not turned on otherwise), and only one of the two engines runs at a time.
		-- [Fighter.Items = the loadout, each entry with a Name | live Rivals match, place 17625359962, 2026-11-24 | confirmed: Assault
		--  Rifle, Daggers, Knife, War Horn]
		-- [ItemLibrary.Items.Knife: HeavyAttackReach 7, HeavyAttackCooldown 1.25, HeavyAttackDamage 40, CriticalDamage 150 | live Rivals
		--  ItemLibrary, 2026-11-24 | confirmed; the right click is item StartAiming, run as fighter:Input("StartAiming"), confirmed live:
		--  it advanced the item's _attack_cooldown by exactly 1.25 s]
		local knife = m.Kind == "knife"
		local knifeInfo = {}
		-- explosive launchers: where a stab victim could blow you up after you have hit. [ItemLibrary.Items.RPG ShootExplosionRadius 16,
		-- ProjectileSpeed 100; Items["Grenade Launcher"] ShootExplosionRadius 14 | live Rivals ItemLibrary, 2026-11-24 | confirmed]
		local blastRadius = {}
		do
			local okIL, IL = pcall(function() return require(ReplicatedStorage.Modules.ItemLibrary) end)
			if okIL and type(IL) == "table" and type(IL.Items) == "table" then
				if type(IL.Items.Knife) == "table" then knifeInfo = IL.Items.Knife end
				for _, launcher in ipairs({ "RPG", "Grenade Launcher" }) do
					local data = IL.Items[launcher]
					if type(data) == "table" and type(data.ShootExplosionRadius) == "number" then blastRadius[launcher] = data.ShootExplosionRadius end
				end
			end
		end
		local STAB_REACH = knifeInfo.HeavyAttackReach or 7
		local STAB_COOLDOWN = knifeInfo.HeavyAttackCooldown or 1.25
		if knife then
			local owns = false
			local fighterNow, waited = localFighter(), 0
			-- right after a reload the fighter may not exist yet; give it a moment before saying the Knife is missing
			while not (fighterNow and type(fighterNow.Items) == "table" and next(fighterNow.Items) ~= nil) and waited < 3 do
				task.wait(0.25)
				waited += 0.25
				fighterNow = localFighter()
			end
			if fighterNow and type(fighterNow.Items) == "table" then
				for _, entry in pairs(fighterNow.Items) do
					if type(entry) == "table" and (entry.Name or (entry.Info and entry.Info.Name)) == "Knife" then owns = true break end
				end
			end
			if not owns then
				notify("KnifeRage", "You don't have the Knife in your loadout, so it can't be turned on.", 4)
				task.defer(function() m:Set(false) end)
				return
			end
			if rageBotMod and rageBotMod.Enabled then rageBotMod:Set(false) end
		elseif Shy.KnifeRage and Shy.KnifeRage.Enabled then
			Shy.KnifeRage:Set(false)
		end

		-- the game's shot code requires modules, which fails on an executor-identity thread (live error: "Cannot require a non-RobloxScript
		-- module from a RobloxScript"), so every game call below runs at LocalScript identity 2 and puts the old identity back
		local function asGame(fn, ...)
			local old = getthreadidentity and getthreadidentity() or nil
			if setthreadidentity then pcall(setthreadidentity, 2) end
			local r = table.pack(pcall(fn, ...))
			if old and setthreadidentity then pcall(setthreadidentity, old) end
			return table.unpack(r, 1, r.n)
		end

		local cosmeticParams = RaycastParams.new()
		cosmeticParams.FilterType = Enum.RaycastFilterType.Exclude
		pcall(function() cosmeticParams.RespectCanCollide = true end)
		local function cosmeticMouseFree()
			return (Shy.IsMenuOpen and Shy.IsMenuOpen()) or UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)
		end

		-- Animate children the avatar plays: pose -> { folder, Animation name }
		-- [Animate script children | live Rivals lobby, place 17625359962, R15 character read 2026-11-24 | ids are read from the
		--  character at runtime, never copied; a pose whose name is missing falls back to idle]
		local COSMETIC_ANIMS = {
			idle = { "idle", "Animation1" },
			run = { "run", "RunAnim" },
			runBack = { "runBack", "RunBackAnim" },
			runLeft = { "runLeft", "RunLeftAnim" },
			runRight = { "runRight", "RunRightAnim" },
			runFL = { "runForwardLeft", "RunForwardLeftAnim" },
			runFR = { "runForwardRight", "RunForwardRightAnim" },
			runBL = { "runBackwardLeft", "RunBackwardLeftAnim" },
			runBR = { "runBackwardRight", "RunBackwardRightAnim" },
			jump = { "jump", "JumpAnim" },
			fall = { "fall", "FallAnim" },
		}
		-- [root height above ground 3.0 = HipHeight 2.001 + half the root part, live R15 2026-11-24 | the body box is 0.3 below the root]
		local COSMETIC_ROOT_HEIGHT = 3
		local COSMETIC_BOX = Vector3.new(1.8, 4.2, 1.8)
		-- [run animation speed scale 16 = the default Roblox Animate script's run scale | not checked against Rivals' own Animate logic]
		local COSMETIC_RUN_SCALE = 16

		local function cosmeticSetAnim(name, speedScale)
			local tracks = m.CosmeticTracks
			if not tracks then return end
			local track = tracks[name] or tracks.idle
			if not track then return end
			if m.CosmeticAnim ~= track then
				if m.CosmeticAnim then m.CosmeticAnim:Stop(0.18) end
				track:Play(0.18)
				m.CosmeticAnim = track
			end
			track:AdjustSpeed(speedScale or 1)
		end

		-- horizontal move that slides along walls instead of passing through them (two passes: hit, then slide)
		local function cosmeticSlide(pos, delta)
			for _ = 1, 2 do
				if delta.Magnitude < 1e-3 then break end
				local hit = workspace:Blockcast(CFrame.new(pos - Vector3.new(0, 0.3, 0)), COSMETIC_BOX, delta, cosmeticParams)
				if not hit then return pos + delta end
				local dir = delta.Unit
				local travel = math.max(hit.Distance - 0.05, 0)
				pos += dir * travel
				local rest = delta - dir * travel
				delta = rest - hit.Normal * rest:Dot(hit.Normal)
			end
			return pos
		end

		-- pose from the real movement: air first, then idle, then the 8 run directions relative to where the avatar faces
		local function cosmeticPose(vel, grounded, flat, right)
			if not grounded then return (m.CosmeticVY or 0) > 0 and "jump" or "fall", 1 end
			local speed = vel.Magnitude
			if speed < 0.5 then return "idle", 1 end
			local angle = math.deg(math.atan2(vel:Dot(right), vel:Dot(flat))) -- 0 forward, +90 right, 180 back
			local a = math.abs(angle)
			local side = angle >= 0
			local pose
			if a <= 22.5 then pose = "run"
			elseif a <= 67.5 then pose = side and "runFR" or "runFL"
			elseif a <= 112.5 then pose = side and "runRight" or "runLeft"
			elseif a <= 157.5 then pose = side and "runBR" or "runBL"
			else pose = "runBack" end
			return pose, math.clamp(speed / COSMETIC_RUN_SCALE, 0.5, 1.8)
		end
		function m.ShowCosmeticReal()
			if m.CosmeticHidden then
				for instance, transparency in pairs(m.CosmeticHidden) do
					if instance.Parent then instance.Transparency = transparency end
				end
				table.clear(m.CosmeticHidden)
			end
		end
		function m.HideCosmeticReal()
			local char = LP.Character
			if not char then return end
			m.CosmeticHidden = m.CosmeticHidden or {}
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					if m.CosmeticHidden[d] == nil then m.CosmeticHidden[d] = d.Transparency end
					d.Transparency = 1
				end
			end
		end
		-- whether another shyware module (by name) is switched on
		function m.ModuleOn(name)
			for _, other in ipairs(Shy.Modules) do
				if other.Name == name then return other.Enabled end
			end
			return false
		end

		-- While the avatar is driven, your keys must not also move the real body (it was walking and jumping on the server too).
		-- Two layers: the movement keys are sunk at high priority so the default controls never see them (the avatar reads the raw
		-- key state, which a sink does not touch), and the game's own jump / slide / move-vector functions do nothing.
		-- [MechanicsController.Jump / JumpRequest / DoubleJumpRequest / Slide, fighter:GetMoveVector | method names read from the live
		--  Rivals MechanicsController decompile and fighter method list, 2026-11-24 | UNTESTED that they stop the real body: if it still
		--  walks, send me what the real avatar does]
		local CAS = svc("ContextActionService")
		local MECH_BLOCKED = { "Jump", "JumpRequest", "DoubleJumpRequest", "Slide" }
		function m.BlockRealControls(on)
			if on == (m.ControlsBlocked == true) then return end
			m.ControlsBlocked = on
			local mech = m.Mech()
			if on then
				pcall(function()
					CAS:BindActionAtPriority("shywareRageSink", function() return Enum.ContextActionResult.Sink end, false, 9000,
						Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down,
						Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
				end)
				m.MechSaved = {}
				if mech then
					for _, name in ipairs(MECH_BLOCKED) do
						local original = mech[name]
						if type(original) == "function" then
							m.MechSaved[name] = { own = rawget(mech, name), original = original }
							mech[name] = function(self, ...)
								if m.ControlsBlocked then return end
								return original(self, ...)
							end
						end
					end
				end
				local fighter = localFighter()
				local class = fighter and getmetatable(fighter)
				class = class and class.__index
				if type(class) == "table" and type(class.GetMoveVector) == "function" then
					local original = class.GetMoveVector
					m.MoveSaved = { class = class, original = original }
					class.GetMoveVector = function(self, ...)
						if m.ControlsBlocked and rawget(self, "IsLocalPlayer") then return Vector3.zero end
						return original(self, ...)
					end
				end
			else
				pcall(function() CAS:UnbindAction("shywareRageSink") end)
				if mech and m.MechSaved then
					for name, saved in pairs(m.MechSaved) do mech[name] = saved.own end -- nil again when the method lives on the class
				end
				m.MechSaved = nil
				if m.MoveSaved then
					m.MoveSaved.class.GetMoveVector = m.MoveSaved.original
					m.MoveSaved = nil
				end
			end
		end

		-- the avatar camera's last frame fades into the game's own camera over "Return Blend" seconds after the body is put back, so
		-- the view does not cut between the two
		-- The game keeps its own look direction and does not read the camera back, so after the body returns it would turn the view to
		-- whatever it had stored while the avatar was driven. Its look is set to the avatar's.
		-- [CameraController.Rotation = Vector2(pitch, yaw) in radians | live Rivals match, place 17625359962, read 2026-11-24 | confirmed
		--  against the camera: pitch -0.349 / yaw 0.0363 matched CFrame orientation -20.4 / 2.0 degrees; WRITING it is untested]
		local cameraController
		function m.SyncGameCamera()
			if not m.CosmeticYaw then return end
			if not cameraController then
				local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.CameraController) end)
				if ok and type(controller) == "table" then cameraController = controller end
			end
			if cameraController and typeof(cameraController.Rotation) == "Vector2" then
				cameraController.Rotation = Vector2.new(m.CosmeticPitch, m.CosmeticYaw)
			end
		end

		function m.StartReturnBlend()
			local seconds = m.Values["Return Blend"]
			local from = m.LastCamCF
			if seconds <= 0 or not from then return end
			local started = os.clock()
			pcall(function() RunService:UnbindFromRenderStep("shywareRageBlend") end)
			RunService:BindToRenderStep("shywareRageBlend", Enum.RenderPriority.Last.Value + 5, function()
				local cam = workspace.CurrentCamera
				local a = (os.clock() - started) / seconds
				if not cam or a >= 1 then
					pcall(function() RunService:UnbindFromRenderStep("shywareRageBlend") end)
					return
				end
				cam.CFrame = from:Lerp(cam.CFrame, a * a * (3 - 2 * a))
			end)
		end

		function m.StopCosmetic()
			m.BlockRealControls(false)
			pcall(function() RunService:UnbindFromRenderStep("shywareRageCosmetic") end)
			if m.CosmeticInputConn then m.CosmeticInputConn:Disconnect() m.CosmeticInputConn = nil end
			if m.CosmeticModel then m.CosmeticModel:Destroy() m.CosmeticModel = nil end
			m.ShowCosmeticReal()
			m.CosmeticRoot, m.CosmeticPosition, m.CosmeticYaw, m.CosmeticPitch = nil, nil, nil, nil
			m.CosmeticTracks, m.CosmeticAnim, m.CosmeticVel, m.CosmeticVY, m.CosmeticGrounded = nil, nil, nil, nil, nil
			m.CosmeticFaceYaw, m.CosmeticStartY, m.CosmeticAirTime, m.CosmeticReturnPosition = nil, nil, nil, nil
			m.CosmeticBodyVisible = nil
			m.CosmeticGun, m.CosmeticGunFor, m.CosmeticGunSeen = nil, nil, nil
			if m.CosmeticSavedBehavior then
				UIS.MouseBehavior = m.CosmeticSavedBehavior
				UIS.MouseIconEnabled = m.CosmeticSavedIcon
				m.CosmeticSavedBehavior, m.CosmeticSavedIcon = nil, nil
			end
		end
		function m.UpdateCosmetic(dt)
			if not m.CosmeticModel or not m.Enabled or not m.Engaged or m.Values.Position == "Stay" or not m.Values["Cosmetic Avatar"] then
				m.StopCosmetic()
				return
			end
			local char = LP.Character
			if not char or m.ReturnChar ~= char or not m.CosmeticRoot.Parent then
				m.StopCosmetic()
				return
			end
			m.HideCosmeticReal()
			local freeMouse = cosmeticMouseFree()
			if freeMouse then
				UIS.MouseBehavior = Enum.MouseBehavior.Default
				UIS.MouseIconEnabled = true
			else
				UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
				UIS.MouseIconEnabled = false
			end
			-- body turns toward the look direction instead of snapping to it
			local turn = (m.CosmeticYaw - m.CosmeticFaceYaw + math.pi) % (2 * math.pi) - math.pi
			m.CosmeticFaceYaw += turn * (1 - math.exp(-dt * 16))
			local flat = CFrame.Angles(0, m.CosmeticFaceYaw, 0).LookVector
			flat = Vector3.new(flat.X, 0, flat.Z)
			if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
			local right = flat:Cross(Vector3.yAxis)
			local move, jumpHeld = Vector3.zero, false
			if not freeMouse then
				local aim = CFrame.Angles(0, m.CosmeticYaw, 0).LookVector
				local aimFlat = Vector3.new(aim.X, 0, aim.Z)
				aimFlat = aimFlat.Magnitude < 0.01 and Vector3.new(0, 0, -1) or aimFlat.Unit
				local aimRight = aimFlat:Cross(Vector3.yAxis)
				if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then move += aimFlat end
				if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then move -= aimFlat end
				if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then move += aimRight end
				if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then move -= aimRight end
				jumpHeld = UIS:IsKeyDown(Enum.KeyCode.Space)
			end
			local hum = myHum()
			local walkSpeed = hum and hum.WalkSpeed or 16
			-- Jump: the game's own jump is JumpPower 20 (its BASE_JUMPPOWER) at full gravity, about 1.2 studs, which feels dead on the
			-- avatar. "Jump Height" (studs) sets the avatar's jump instead, never lower than the game's own.
			-- [Humanoid JumpPower 20, workspace.Gravity 196.2, MechanicsController sets JumpPower = BASE_JUMPPOWER | live Rivals match,
			--  place 17625359962, read 2026-11-24 | the 1.064 JumpPower-to-velocity factor comes from Roblox's own JumpHeight 7.2 at
			--  JumpPower 50.145, not from Rivals]
			local gameJump = 21
			if hum then
				gameJump = hum.UseJumpPower and hum.JumpPower * 1.064 or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
			end
			local jumpSpeed = math.max(gameJump, math.sqrt(2 * workspace.Gravity * m.Values["Jump Height"]))
			local now = os.clock()
			local jumpEdge = jumpHeld and not m.CosmeticJumpWas
			m.CosmeticJumpWas = jumpHeld
			if jumpEdge then m.CosmeticJumpBuffer = now end
			local noclip = m.ModuleOn("Noclip")
			local airJumps = m.ModuleOn("Infinite Jump") or m.ModuleOn("MultiJump")

			-- speed eases in and out (slower control in the air), gravity and jumping, walls slide, ground follows the terrain
			local wish = move.Magnitude > 0 and move.Unit * walkSpeed or Vector3.zero
			local grounded = m.CosmeticGrounded
			m.CosmeticVel = m.CosmeticVel:Lerp(wish, 1 - math.exp(-dt * (grounded and 14 or 4)))
			if grounded then m.CosmeticGroundedAt = now end
			-- a jump pressed just before landing still fires, a jump just after walking off an edge still works (0.12 s / 0.1 s),
			-- and Infinite Jump / MultiJump give a fresh jump on each key press in the air
			local coyote = grounded or now - m.CosmeticGroundedAt < 0.1
			local doJump = false
			if coyote then
				doJump = jumpHeld or now - m.CosmeticJumpBuffer < 0.12
			elseif airJumps and jumpEdge then
				doJump = true
			end
			if doJump then
				m.CosmeticVY, grounded, m.CosmeticGroundedAt = jumpSpeed, false, -math.huge
			end
			if not grounded then m.CosmeticVY = math.max(m.CosmeticVY - workspace.Gravity * dt, -150) end
			-- Noclip: the avatar walks through walls (the floor still holds it up, like the real character's raycast floor)
			local pos = noclip and (m.CosmeticPosition + m.CosmeticVel * dt) or cosmeticSlide(m.CosmeticPosition, m.CosmeticVel * dt)
			local dy = m.CosmeticVY * dt
			if dy > 0 then
				local ceil = workspace:Raycast(pos, Vector3.new(0, dy + 1.2, 0), cosmeticParams)
				if ceil and not noclip then m.CosmeticVY, dy = 0, math.max(ceil.Distance - 1.2, 0) end
				pos += Vector3.new(0, dy, 0)
				grounded = false
			else
				local down = workspace:Raycast(pos, Vector3.new(0, -(COSMETIC_ROOT_HEIGHT + 0.6 - dy), 0), cosmeticParams)
				if down and down.Position.Y + COSMETIC_ROOT_HEIGHT >= pos.Y + dy then
					pos = Vector3.new(pos.X, down.Position.Y + COSMETIC_ROOT_HEIGHT, pos.Z)
					m.CosmeticVY, grounded = 0, true
				else
					pos += Vector3.new(0, dy, 0)
					grounded = false
				end
			end
			if pos.Y < m.CosmeticStartY - 400 then pos, m.CosmeticVY = m.CosmeticReturnPosition, 0 end -- fell out of the map
			m.CosmeticPosition, m.CosmeticGrounded = pos, grounded

			-- a ground miss of a few frames (small step, ledge) keeps the run pose instead of flashing the fall pose
			m.CosmeticAirTime = grounded and 0 or m.CosmeticAirTime + dt
			local pose, scale = cosmeticPose(m.CosmeticVel, grounded or (m.CosmeticAirTime < 0.12 and m.CosmeticVY <= 0), flat, right)
			cosmeticSetAnim(pose, scale)
			m.CosmeticRoot.CFrame = CFrame.new(m.CosmeticPosition) * CFrame.Angles(0, m.CosmeticFaceYaw, 0)
			local cam = workspace.CurrentCamera
			if not cam then return end
			local realCF = cam.CFrame -- the game's own camera this frame, before this code replaces it
			-- `look` is the direction the avatar faces and aims; the third person camera sits BEHIND it (the old code put it in
			-- front, which is what made the horizontal mouse axis feel inverted)
			local look = (CFrame.Angles(0, m.CosmeticYaw, 0) * CFrame.Angles(m.CosmeticPitch, 0, 0)).LookVector
			local target = m.CosmeticPosition + Vector3.new(0, 1.5, 0)
			cosmeticParams.FilterDescendantsInstances = { char, m.CosmeticModel }
			cam.CameraType = Enum.CameraType.Custom
			local first = m.Values.View == "First"
			m.SetCosmeticBodyVisible(not first)
			if first then
				cam.CFrame = CFrame.lookAt(target, target + look)
				m.ShiftViewmodel(cam, realCF)
			else
				local hit = workspace:Raycast(target, -look * 12, cosmeticParams)
				local distance = hit and math.max(0.5, hit.Distance - 0.4) or 12
				cam.CFrame = CFrame.lookAt(target - look * distance, target)
			end
			m.LastCamCF = cam.CFrame
			m.SyncCosmeticGun(first)
		end

		-- first person: the avatar body is hidden locally (LocalTransparencyModifier only affects this client's render)
		function m.SetCosmeticBodyVisible(visible)
			if m.CosmeticBodyVisible == visible or not m.CosmeticModel then return end
			m.CosmeticBodyVisible = visible
			for _, d in ipairs(m.CosmeticModel:GetDescendants()) do
				if d:IsA("BasePart") then d.LocalTransparencyModifier = visible and 0 or 1 end
			end
		end

		-- your own viewmodel (arms + gun) is the model named "<your name> - <item> - <item>" inside workspace.ViewModels.FirstPerson;
		-- other players' viewmodels live in the same folder and are never touched
		-- [workspace.ViewModels.FirstPerson children "shyopsec - Assault Rifle - Assault Rifle" | live Rivals match, place 17625359962,
		--  probed 2026-11-24 | confirmed live; its Camera part sat ~0.1 stud from the camera, so the game places it at the camera]
		function m.MyViewmodel()
			local folder = workspace:FindFirstChild("ViewModels")
			local first = folder and folder:FindFirstChild("FirstPerson")
			if not first then return nil end
			local prefix = LP.Name .. " - "
			for _, d in ipairs(first:GetChildren()) do
				if d:IsA("Model") and string.sub(d.Name, 1, #prefix) == prefix then return d end
			end
			return nil
		end

		-- first person hands + gun: the game puts the viewmodel at the real camera, which is out at the real body, so the viewmodel is
		-- moved by the offset between the real camera and this one (the game re-places it every frame; this runs after it)
		function m.ShiftViewmodel(cam, realCF)
			local vm = m.MyViewmodel()
			if not vm then
				if not m.ViewmodelWarned then
					m.ViewmodelWarned = true
					notify("RageBot", "Your viewmodel was not found (no weapon equipped?), hands and gun will not show in First view.", 5)
				end
				return
			end
			vm:PivotTo((cam.CFrame * realCF:Inverse()) * vm:GetPivot())
		end

		-- third view: the clone has no gun of its own, so the visible gun meshes of your viewmodel are copied onto it and follow its
		-- right hand, at the same offset they have from the viewmodel's right arm.
		-- [grip = viewmodel RightArm -> gun mesh offset applied to the R15 RightHand | UNCALIBRATED: the two arm parts are not the
		--  same shape or axis, so the gun can sit rotated in the hand; check it in a match]
		function m.SyncCosmeticGun(first)
			local clone = m.CosmeticModel
			if not clone then return end
			local vm = (not first) and m.MyViewmodel() or nil
			if vm ~= m.CosmeticGunFor then
				if m.CosmeticGun then
					for _, g in ipairs(m.CosmeticGun) do g.part:Destroy() end
				end
				m.CosmeticGun, m.CosmeticGunFor, m.CosmeticGunSeen = nil, vm, os.clock()
			end
			if not vm then return end
			if not m.CosmeticGun then
				if os.clock() - m.CosmeticGunSeen < 1 then return end -- let the draw animation settle before reading the grip pose
				m.CosmeticGun = {}
				local arm, visual = vm:FindFirstChild("RightArm"), vm:FindFirstChild("ItemVisual")
				if not (arm and visual) then return end
				for _, group in ipairs(visual:GetChildren()) do
					if group.Name ~= "ReloadMagazine" then
						for _, part in ipairs(group:GetDescendants()) do
							if part:IsA("MeshPart") then
								local copy = part:Clone()
								copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
								copy.Parent = clone
								m.CosmeticGun[#m.CosmeticGun + 1] = { part = copy, rel = arm.CFrame:Inverse() * part.CFrame }
							end
						end
					end
				end
			end
			local hand = clone:FindFirstChild("RightHand")
			if not hand then return end
			local base = hand.CFrame
			for _, g in ipairs(m.CosmeticGun) do g.part.CFrame = base * g.rel end
		end
		function m.StartCosmetic(cf)
			if not m.Values["Cosmetic Avatar"] or m.CosmeticModel or not LP.Character then return end
			local char = LP.Character
			local archivable = char.Archivable
			char.Archivable = true
			local clone = char:Clone()
			char.Archivable = archivable
			if not clone then return end
			clone.Name = "shywareRageCosmetic"
			for _, d in ipairs(clone:GetDescendants()) do
				if d:IsA("Humanoid") or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.Massless = true
					d.CastShadow = false
				end
			end
			clone.Parent = workspace
			local root = clone:FindFirstChild("HumanoidRootPart")
			if not root then clone:Destroy() return end
			root.Anchored = true
			root.CFrame = cf
			clone.PrimaryPart = root
			m.CosmeticModel, m.CosmeticRoot, m.CosmeticPosition = clone, root, cf.Position
			-- start looking where the game's camera looks, not where the body faces (which centred the view every time it toggled)
			local camNow = workspace.CurrentCamera
			local look = camNow and camNow.CFrame.LookVector or cf.LookVector
			m.CosmeticYaw = math.atan2(-look.X, -look.Z)
			m.CosmeticPitch = math.asin(math.clamp(look.Y, -1, 1))
			m.CosmeticFaceYaw = m.CosmeticYaw
			m.CosmeticVel, m.CosmeticVY, m.CosmeticGrounded, m.CosmeticAirTime = Vector3.zero, 0, true, 0
			m.CosmeticJumpWas, m.CosmeticJumpBuffer, m.CosmeticGroundedAt = false, -math.huge, os.clock()
			m.CosmeticStartY, m.CosmeticReturnPosition = cf.Position.Y, cf.Position

			-- animations: the clone has no Humanoid, so an AnimationController + Animator plays the poses the real character uses
			local animate = char:FindFirstChild("Animate")
			local controller = Instance.new("AnimationController")
			controller.Parent = clone
			local animator = Instance.new("Animator")
			animator.Parent = controller
			m.CosmeticTracks, m.CosmeticAnim = {}, nil
			local loaded = 0
			for pose, ref in pairs(COSMETIC_ANIMS) do
				local folder = animate and animate:FindFirstChild(ref[1])
				local anim = folder and folder:FindFirstChild(ref[2])
				if anim and anim:IsA("Animation") and anim.AnimationId ~= "" then
					local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
					if ok and track then
						track.Looped = pose ~= "jump"
						track.Priority = pose == "idle" and Enum.AnimationPriority.Idle
							or ((pose == "jump" or pose == "fall") and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement)
						m.CosmeticTracks[pose] = track
						loaded += 1
					end
				end
			end
			if loaded == 0 then notify("RageBot", "Avatar animations not found, the avatar will glide stiff.", 4) end
			cosmeticSetAnim("idle", 1)
			m.BlockRealControls(true)
			m.CosmeticSavedBehavior, m.CosmeticSavedIcon = UIS.MouseBehavior, UIS.MouseIconEnabled
			m.CosmeticHidden = {}
			m.CosmeticInputConn = UIS.InputChanged:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseMovement or cosmeticMouseFree() then return end
				local sens = 0.0025 * m.Values["Look Sens"]
				m.CosmeticYaw -= input.Delta.X * sens
				m.CosmeticPitch = math.clamp(m.CosmeticPitch - input.Delta.Y * sens, -1.35, 1.35)
			end)
			RunService:BindToRenderStep("shywareRageCosmetic", Enum.RenderPriority.Last.Value + 4, function(dt) m.UpdateCosmetic(dt) end)
		end

		-- Stay mode: clear line from the camera to the head; props, glass and other players count as walls
		local params, paramsFor = RaycastParams.new(), nil
		params.FilterType = Enum.RaycastFilterType.Exclude
		local function visible(from, head)
			if paramsFor ~= LP.Character then
				paramsFor = LP.Character
				params.FilterDescendantsInstances = { LP.Character }
			end
			local hit = workspace:Raycast(from, head.Position - from, params)
			return hit == nil or hit.Instance:IsDescendantOf(head.Parent)
		end

		-- Behind / Above: a spot is only used when all of this holds, so a corner or a wall can't end up around you
		--   1. solid ground within 8 studs of the enemy's height under it (never over the void), you stand 3 studs above it
		--   2. no collidable part inside a 2.4 stud radius of the spot
		--   3. a clear line from the enemy's head to your eye AND from the enemy's body to your body (nothing between you)
		-- Immunity (spawn protection): shots are held back while the target has one.
		-- [ForceField instance inside the character | UNCONFIRMED for Rivals: no protected enemy was probed yet; if the game marks
		--  protection another way (an attribute, a shield part) this returns false and shots are NOT held back]
		-- Also a truthy attribute whose name contains immun / invinc / protect / forcefield on the character, its Humanoid or the player.
		-- [attribute-name words | GUESS, not read from Rivals: 26 players probed 2026-11-24 showed only Humanoid Shield/MaxShield
		--  (a damage shield, not immunity) and no ForceField; nobody was protected at that moment]
		local IMMUNE_WORDS = { "immun", "invinc", "protect", "forcefield" }
		local function immuneAttr(inst)
			if not inst then return false end
			for name, value in pairs(inst:GetAttributes()) do
				if value and value ~= 0 and value ~= "" then
					local lower = string.lower(name)
					for _, word in ipairs(IMMUNE_WORDS) do
						if string.find(lower, word, 1, true) then return true end
					end
				end
			end
			return false
		end
		-- [FighterController:GetFighter(plr).Entity:Get("IsInvincible") | live Rivals match, place 17625359962, 2026-11-24 | confirmed
		--  live: read true on protected players (the same flag the game's "Invincible" immune-hit indicator uses, whose handler
		--  _ImmuneDamageEffect received the reason string "Invincible"). fighter:Get("IsInvincible") does NOT carry it, it reads nil]
		local lastInvincible = setmetatable({}, { __mode = "k" })
		local function isInvincible(plr)
			if not fighterController then return false end
			local okF, fighter = pcall(fighterController.GetFighter, fighterController, plr)
			local entity = okF and type(fighter) == "table" and fighter.Entity or nil
			if type(entity) ~= "table" or type(entity.Get) ~= "function" then return false end
			local okG, value = pcall(entity.Get, entity, "IsInvincible")
			if okG and value ~= nil and value ~= false and value ~= 0 then
				lastInvincible[plr] = os.clock()
				return true
			end
			-- the flag was seen dropping for ~30 ms and coming straight back (live trap 2026-11-24, e.g. off 1.63 s / ON 1.66 s on three
			-- players), so a drop only counts once it has stayed down for "Immune Hold" seconds
			local seen = lastInvincible[plr]
			return seen ~= nil and os.clock() - seen < m.Values["Immune Hold"]
		end
		-- Protection starts on the server a moment before the flag reaches this client, so a shot sent in that window still lands
		-- on an immune target. A freshly seen character is therefore held back for "Spawn Grace" seconds.
		-- [time a character was first seen by this scan | MEASURED NOTHING: the 0.5 s default is a guess sized to ping, not game data]
		local firstSeen = setmetatable({}, { __mode = "k" })
		local function justSpawned(plr)
			local ch = plr.Character
			if not ch then return false end
			local grace = m.Values["Spawn Grace"]
			local t = firstSeen[ch]
			if not t then
				firstSeen[ch] = os.clock()
				return grace > 0
			end
			return os.clock() - t < grace
		end
		local function isImmune(plr)
			if isInvincible(plr) or justSpawned(plr) then return true end
			local ch = plr.Character
			if not ch then return false end
			if ch:FindFirstChildOfClass("ForceField") then return true end
			return immuneAttr(ch) or immuneAttr(ch:FindFirstChildOfClass("Humanoid")) or immuneAttr(plr)
		end

		---------- katana deflect and fire hazards
		-- Every player keeps a viewmodel in workspace.ViewModels.FirstPerson named "<player> - <item> - <variant>", with an
		-- AnimationController > Animator, so another player's held item and what it is playing can be read.
		-- [workspace.ViewModels.FirstPerson["<name> - <item> - <variant>"] | live Rivals match, place 17625359962, 2026-11-24 | confirmed
		--  for the local player ("shyopsec - Assault Rifle - Assault Rifle") and for another player's "Fists" viewmodel]
		local vmCache = setmetatable({}, { __mode = "k" })
		local function viewmodelOf(plr)
			local cached = vmCache[plr]
			if cached and cached.Parent then return cached end
			local folder = workspace:FindFirstChild("ViewModels")
			local first = folder and folder:FindFirstChild("FirstPerson")
			if not first then return nil end
			local prefix = plr.Name .. " - "
			for _, d in ipairs(first:GetChildren()) do
				if d:IsA("Model") and string.sub(d.Name, 1, #prefix) == prefix then
					vmCache[plr] = d
					return d
				end
			end
			vmCache[plr] = nil
			return nil
		end
		local function heldItemName(plr)
			local vm = viewmodelOf(plr)
			if not vm then return nil end
			return string.match(string.sub(vm.Name, #plr.Name + 4), "^(.-) %- ") -- the item segment after "<name> - "
		end

		-- A katana that is deflecting sends shots back. Its deflect animations are the tell.
		-- [AnimationLibrary.Info[<key containing "deflect">].AnimationID | live Rivals match, 2026-11-24 | confirmed: ~38 keys across the
		--  katana family (katana_deflect_idle / _loop / 1-5 and the arch, crystal, cutlass, keytana, riptide, saber, pixel, linked and
		--  lightning variants). UNCONFIRMED that another player's viewmodel or character plays them while they deflect]
		local deflectIds
		local function getDeflectIds()
			if deflectIds then return deflectIds end
			local ok, lib = pcall(function() return require(ReplicatedStorage.Modules.AnimationLibrary) end)
			if not ok or type(lib) ~= "table" or type(lib.Info) ~= "table" then return nil end
			deflectIds = {}
			for key, entry in pairs(lib.Info) do
				if type(key) == "string" and string.find(string.lower(key), "deflect", 1, true) and type(entry) == "table" then
					local id = type(entry.AnimationID) == "string" and string.match(entry.AnimationID, "%d+")
					if id then deflectIds[id] = true end
				end
			end
			return deflectIds
		end
		local lastDeflect = setmetatable({}, { __mode = "k" })
		local function playingDeflect(holder, controllerName)
			local controller = holder and holder:FindFirstChild(controllerName)
			local animator = controller and controller:FindFirstChildOfClass("Animator")
			if not animator then return false end
			local ids = getDeflectIds()
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				local anim = track.Animation
				local id = anim and string.match(anim.AnimationId, "%d+")
				if id and ids[id] then return true end
			end
			return false
		end
		local function isDeflecting(plr)
			if not getDeflectIds() then return false end
			local now = os.clock()
			if playingDeflect(viewmodelOf(plr), "AnimationController") or playingDeflect(plr.Character, "Humanoid") then
				lastDeflect[plr] = now
				return true
			end
			local seen = lastDeflect[plr]
			return seen ~= nil and now - seen < 0.2 -- a short tail so the last frames of a deflect are not shot at
		end
		-- a target that must not be shot right now: protected or deflecting
		local function unshootable(plr)
			return isImmune(plr) or isDeflecting(plr)
		end

		-- Fire. Molotov: FireRadius 16, Lifetime 10 s. Flamethrower: Reach 26.
		-- [Items.Molotov FireRadius=16, Lifetime=10; Items.Flamethrower Reach=26, DamagePerSecond=85; Assets.Misc.FireHitboxes models
		--  (Default, Vexed Candle, Hot Coals, Lava Lamp, Coffee, Arch Molotov) | live Rivals ItemLibrary / assets, 2026-11-24 | numbers and
		--  names confirmed; that a Molotov zone shows up in workspace as a Model with one of those names is UNCONFIRMED, so only models
		--  that appear while this runs, under 80 studs wide and without a Humanoid, are tracked]
		local FIRE_RADIUS, FIRE_LIFETIME, FLAME_REACH = 16, 10, 26
		local fireNames
		local function getFireNames()
			if fireNames then return fireNames end
			fireNames = {}
			local ok, folder = pcall(function() return LP.PlayerScripts.Assets.Misc.FireHitboxes end)
			if ok and folder then
				for _, c in ipairs(folder:GetChildren()) do fireNames[c.Name] = true end
			end
			return fireNames
		end
		m.FireZones = {}
		local function trackFire(inst)
			if not inst.Parent or not inst:IsA("Model") or not getFireNames()[inst.Name] then return end
			if inst:FindFirstChildOfClass("Humanoid") or inst:IsDescendantOf(workspace.CurrentCamera) then return end
			local ok, size = pcall(function() return inst:GetExtentsSize() end)
			if not ok or size.Magnitude > 80 then return end
			m.FireZones[inst] = os.clock()
		end
		local function fireAt(pos, pad)
			local now = os.clock()
			for zone, born in pairs(m.FireZones) do
				if not zone.Parent or now - born > FIRE_LIFETIME then
					m.FireZones[zone] = nil
				elseif (zone:GetPivot().Position - pos).Magnitude < FIRE_RADIUS + pad then
					return true
				end
			end
			return false
		end
		-- how many enemies holding a Flamethrower could reach a spot
		local function flameHazard(spot, list)
			local count = 0
			for _, o in ipairs(list) do
				if o[3].Parent and heldItemName(o[2]) == "Flamethrower" and (o[3].Position - spot).Magnitude < FLAME_REACH + 3 then
					count += 1
				end
			end
			return count
		end

		-- KnifeRage distance behind the victim. Each stab is followed by a backoff beyond blast range, and the body only comes back up
		-- close "Approach Lead" seconds before the next stab is ready, so it is near for a fraction of every 1.25 s cycle. A victim holding
		-- an RPG (blast 16) or Grenade Launcher (14) gets the larger of "Backoff Distance" and blast radius + 4.
		local function knifeDistance(plr)
			local ready = os.clock() >= (m.NextStab or 0) - m.Values["Approach Lead"]
			m.PhaseClose = ready
			if ready then return math.min(m.Values.Distance, STAB_REACH - 1) end
			local away = m.Values["Backoff Distance"]
			local radius = blastRadius[heldItemName(plr)]
			if radius then away = math.max(away, radius + 4) end
			return away
		end

		-- how many OTHER enemies have a clear line to a spot; the spot chooser prefers the least exposed one
		local exposeParams = RaycastParams.new()
		exposeParams.FilterType = Enum.RaycastFilterType.Exclude
		local function exposure(spot, list, skip)
			local count = 0
			local eye = spot + Vector3.new(0, 1.5, 0)
			for _, o in ipairs(list) do
				local plr, oh = o[2], o[3]
				if plr ~= skip and oh.Parent and (oh.Position - eye).Magnitude < 250 then
					exposeParams.FilterDescendantsInstances = { LP.Character, plr.Character }
					if not workspace:Raycast(oh.Position, eye - oh.Position, exposeParams) then count += 1 end
				end
			end
			return count
		end

		local spotParams, overlap = RaycastParams.new(), OverlapParams.new()
		spotParams.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		local function groundAt(pos, rootY)
			local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), spotParams)
			if not hit then return nil end
			local y = hit.Position.Y + 3
			if math.abs(y - rootY) > 8 then return nil end
			return Vector3.new(pos.X, y, pos.Z)
		end
		local function blockedAt(point)
			for _, part in ipairs(workspace:GetPartBoundsInRadius(point, 1.3, overlap)) do
				if part.CanCollide then return true end
			end
			return false
		end
		local function spotOk(spot, head, enemyRoot)
			for _, part in ipairs(workspace:GetPartBoundsInRadius(spot, 2.4, overlap)) do
				if part.CanCollide then return false end
			end
			local eye = spot + Vector3.new(0, 1.5, 0)
			if workspace:Raycast(head.Position, eye - head.Position, spotParams) then return false end
			if workspace:Raycast(enemyRoot.Position, spot - enemyRoot.Position, spotParams) then return false end
			return true
		end
		local function chooseSpot(plr, head, list)
			local ch = plr.Character
			local enemyRoot = ch and ch:FindFirstChild("HumanoidRootPart")
			if not (enemyRoot and LP.Character) then return nil end
			spotParams.FilterDescendantsInstances = { LP.Character, ch }
			overlap.FilterDescendantsInstances = { LP.Character, ch }
			local pos, mode = enemyRoot.Position, m.Values.Position
			local cands = {}
			if mode == "Above" then
				cands[1] = pos + Vector3.new(0, m.Values.Height, 0)
			else
				local flat = Vector3.new(enemyRoot.CFrame.LookVector.X, 0, enemyRoot.CFrame.LookVector.Z)
				local look = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
				local right = look:Cross(Vector3.yAxis)
				local d = m.Values.Distance
				-- behind a Flamethrower holder, stand outside its reach (26) instead of inside it
				if knife then d = knifeDistance(plr) -- close for the stab, far right after it
				elseif heldItemName(plr) == "Flamethrower" then d = math.max(d, FLAME_REACH + 4) end
				-- behind first, then behind-left / behind-right, then closer behind, then beside
				for _, o in ipairs({ { 1, 0 }, { 1, 0.6 }, { 1, -0.6 }, { 0.6, 0 }, { 0, 1 }, { 0, -1 } }) do
					cands[#cands + 1] = pos - look * (d * o[1]) + right * (d * o[2])
				end
			end
			-- first valid spot that no other enemy can see wins; otherwise the valid spot the fewest others can see
			local best, bestScore
			for order, c in ipairs(cands) do
				local spot = (mode == "Above") and c or groundAt(c, pos.Y)
				if spot and not fireAt(spot, 2) and spotOk(spot, head, enemyRoot) then
					local score = (exposure(spot, list, plr) + flameHazard(spot, list)) * 10 + order
					if not bestScore or score < bestScore then best, bestScore = spot, score end
					if bestScore < 10 then break end
				end
			end
			return best
		end

		-- leave the fight: back to where the round found you (goHome), humanoid restored
		function m.Stand(goHome)
			if not m.Engaged then return end
			m.Engaged, m.ShotOrigin, m.AimHead, m.Target, m.Spot = false, nil, nil, nil, nil
			local root, hum = rootOf(LP.Character), myHum()
			if goHome and m.ReturnCF and m.ReturnChar == LP.Character and root and root.Parent and hum and hum.Health > 0 then
				-- back to exactly where the avatar stands, facing the way it faces and keeping its speed, so there is no jump to the spot
				-- the round found you at; without an avatar it falls back to that spot
				local homeCF, homeVel = m.ReturnCF, Vector3.zero
				if m.CosmeticModel and m.CosmeticPosition and m.CosmeticFaceYaw then
					homeCF = CFrame.new(m.CosmeticPosition) * CFrame.Angles(0, m.CosmeticFaceYaw, 0)
					homeVel = (m.CosmeticVel or Vector3.zero) + Vector3.new(0, m.CosmeticVY or 0, 0)
					m.SyncGameCamera()
					m.StartReturnBlend()
				end
				root.AssemblyAngularVelocity = Vector3.zero
				root.CFrame = homeCF
				root.AssemblyLinearVelocity = homeVel
			end
			m.ReturnCF, m.ReturnChar = nil, nil
			if hum then hum.AutoRotate = true hum.PlatformStand = false end
			if m.StopCosmetic then m.StopCosmetic() end
		end

		-- shot hook off, no target, and a held trigger (Flamethrower) released
		function m.Release()
			m.AimHead, m.ShotOrigin = nil, nil
			if m.Firing then
				m.Firing = false
				local mech = m.Mech()
				if mech and type(mech.EquippedItemInput) == "function" then asGame(mech.EquippedItemInput, mech, "FinishShooting") end
			end
			if m.HasShotHook then m.HasShotHook = false m.HookTry = 1 releaseShotHook() end
		end

		-- fire zones are only known from models that appear while the bot runs
		m:Conn(workspace.DescendantAdded, function(inst) task.defer(trackFire, inst) end)

		m:Conn(RunService.RenderStepped, function(dt)
			local cam = workspace.CurrentCamera
			local inMatch = LP:GetAttribute("EnvironmentID") ~= nil -- [confirmed live 2026-11-24: nil in the lobby]
			local fighter
			if inMatch and cam and isAlive(LP) then fighter = localFighter() end
			-- match over, died or respawned: the game already moved us, so just drop the state (no teleport home)
			if m.Engaged and (not fighter or m.ReturnChar ~= LP.Character) then m.Stand(false) end
			if not fighter then
				Shy.Dbg.nofighter += 1
				if m.HasShotHook or m.AimHead then m.Release() end
				return
			end
			if not m.HasShotHook and not knife then
				m.HookTry += dt
				if m.HookTry < 0.25 then Shy.Dbg.hookwait += 1 return end -- retry the hook four times a second (a fresh attempt is immediate)
				m.HookTry = 0
				if not acquireShotHook() then
					Shy.Dbg.hookfail += 1
					if not m.HookWarned then m.HookWarned = true notify("RageBot", "Shot code not found, retrying.", 3) end
					return
				end
				m.HasShotHook = true
			end

			-- KnifeRage only does anything while the knife is in your hands; an avatar that is out comes back to you
			if knife then
				local held = fighter.EquippedItem
				if not (held and held.Name == "Knife") then
					if m.Engaged then m.Stand(true) end
					m.AimHead, m.Target, m.Spot, m.ShotOrigin = nil, nil, nil, nil
					return
				end
			end

			local mode = m.Values.Position
			local root = rootOf(LP.Character)
			if not root then return end

			-- target scan 20x a second (KnifeRage: every frame, so the body never lags behind the victim)
			m.ScanAcc += dt
			if m.ScanAcc >= (knife and 0 or 0.05) then
				m.ScanAcc = 0
				local resting = os.clock() < m.RestUntil -- backing off after a retreat: no target, no spot
				m.AimHead, m.Target = nil, nil
				Shy.Dbg.scans += 1
				local item = fighter.EquippedItem
				if not item then Shy.Dbg.noitem += 1 end
				if item and (knife or type(item.StartShooting) == "function") and not resting then
					if mode == "Stay" then
						m.AnyEnemy = true
						-- [GetAutoShootReach | live Rivals build, read from the decompiled MechanicsController 2026-11-24 | the
						--  game's own mobile auto-shoot range; the 1000 fallback for a nil reach is a guess, not game data]
						local okR, reach = pcall(function() return item:GetAutoShootReach() end)
						local best = (okR and type(reach) == "number") and reach or 1000
						local from = cam.CFrame.Position
						for _, plr in ipairs(Players:GetPlayers()) do
							if isEnemy(plr) and isAlive(plr) then
								local head = plr.Character:FindFirstChild("Head")
								if head then
									local d = (head.Position - from).Magnitude
									if d < best and not unshootable(plr) and visible(from, head) then best, m.AimHead, m.Target = d, head, plr end
								end
							end
						end
					else
						local list = {}
						for _, plr in ipairs(Players:GetPlayers()) do
							if isEnemy(plr) and isAlive(plr) then
								local head = plr.Character:FindFirstChild("Head")
								if head then list[#list + 1] = { (head.Position - root.Position).Magnitude, plr, head } end
							end
						end
						m.AnyEnemy = #list > 0
						-- protected enemies stay in the list (the round is not clear while they live) but sort last and are never targeted
						table.sort(list, function(a, b)
							local ia, ib = unshootable(a[2]), unshootable(b[2])
							if ia ~= ib then return ib end
							return a[1] < b[1]
						end)
						-- KnifeRage stays on its victim until the victim dies, instead of hopping to whoever is nearest this frame
							if knife and m.StickPlr then
								for idx, entry in ipairs(list) do
									if entry[2] == m.StickPlr then
										table.remove(list, idx)
										table.insert(list, 1, entry)
										break
									end
								end
							end
							for n = 1, math.min(3, #list) do
							-- a protected enemy still gets a spot, so the body is already in place when its protection ends (the shot gate below holds
							-- fire until then); immune ones sort last, so a hittable enemy is still preferred
							local spot = chooseSpot(list[n][2], list[n][3], list)
							if spot then m.Target, m.AimHead, m.Spot, m.StickPlr = list[n][2], list[n][3], spot, list[n][2] break end
						end
						if m.AnyEnemy and not m.AimHead then Shy.Dbg.nospot += 1 end
					end
				end
			end

			-- damage bookkeeping, and the retreat: a fresh hit while under "Retreat HP" sends the body home and holds fire for "Rest Time"
			local hurtHum = myHum()
			if hurtHum then
				if m.LastHP and hurtHum.Health < m.LastHP then
					m.LastHurt = os.clock()
					if m.Engaged then Shy.RageDamage = (Shy.RageDamage or 0) + (m.LastHP - hurtHum.Health) end
				end
				m.LastHP = hurtHum.Health
				local pct = m.Values["Retreat HP"]
				if m.Engaged and pct > 0 and hurtHum.MaxHealth > 0 and hurtHum.Health / hurtHum.MaxHealth * 100 < pct and os.clock() - m.LastHurt < 1.5 then
					m.Stand(true)
					m.RestUntil = os.clock() + m.Values["Rest Time"]
					m.AimHead, m.Target, m.Spot = nil, nil, nil
					notify("RageBot", "Low health, backing off.", 2)
				end
			end

			if mode ~= "Stay" then
				if m.AimHead and m.AimHead.Parent and m.Spot then
					if not m.Engaged then
						m.Engaged, m.ReturnCF, m.ReturnChar = true, root.CFrame, LP.Character -- taken before the first teleport of this round
					end
					if m.ReturnCF and not m.CosmeticModel then m.StartCosmetic(m.ReturnCF) end
					local hum = myHum()
					if hum then hum.AutoRotate = false hum.PlatformStand = true end
					root.AssemblyLinearVelocity = Vector3.zero
					-- "Evade": the body jitters inside the spot's 2.4 stud clear radius every frame, so a held-still hitscan mostly misses
					-- Constant movement: "Roam" drifts the body to a new nearby point every 0.25-0.6 s (eased into; a point inside geometry or a
					-- fire zone is skipped), "Evade" adds per-frame jitter on top; the total stays under 2.2 studs, inside the spot's clear radius
					local roam, now = m.Values.Roam, os.clock()
					if roam > 0 and now >= m.RoamNext then
						m.RoamNext = now + 0.25 + math.random() * 0.35
						local a = math.random() * math.pi * 2
						local candidate = Vector3.new(math.cos(a), 0, math.sin(a)) * (roam * (0.4 + 0.6 * math.random()))
						if fireAt(m.Spot + candidate, 0) or blockedAt(m.Spot + candidate) then candidate = Vector3.zero end
						m.RoamTarget = candidate
					end
					m.RoamOffset = m.RoamOffset:Lerp(roam > 0 and m.RoamTarget or Vector3.zero, 1 - math.exp(-dt * 9))
					local pos = m.Spot + m.RoamOffset
					local evade = m.Values.Evade
					if evade > 0 then
						local a = math.random() * math.pi * 2
						pos = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (evade * math.random())
					end
					local total = pos - m.Spot
					if total.Magnitude > 2.2 then pos = m.Spot + total.Unit * 2.2 end
					root.CFrame = CFrame.new(pos)
					m.ShotOrigin = pos + Vector3.new(0, 1.5, 0) -- the shot hook fires from here, not from the lagging camera
				else
					m.ShotOrigin = nil
					if m.Engaged and not m.AnyEnemy then m.Stand(true) end -- round cleared: home, then wait for the next one
				end
			else
				m.ShotOrigin = nil
				if m.Engaged then m.Stand(false) end -- switched to Stay while out there
			end

			if not (m.AimHead and m.AimHead.Parent) then Shy.Dbg.notarget += 1 m.FireAcc = 0 return end
			if m.Target and unshootable(m.Target) then -- protection or a deflect started after the scan: hold fire
				Shy.Dbg.immune = (Shy.Dbg.immune or 0) + 1
				m.FireAcc = 0
				return
			end
			if (Shy.IsMenuOpen and Shy.IsMenuOpen()) or UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt) then
				m.FireAcc = 0
				return
			end
			if knife then
				-- The stab is the knife's right click, StartAiming (the heavy attack, reach 7, one every 1.25 s), sent through the game's own
				-- input path fighter:Input("StartAiming"). The camera is put at the body and aimed at the victim's head for the length of the
				-- call, the way the gun hook does it, because the slash is traced from the camera data.
				local now = os.clock()
				local cam = workspace.CurrentCamera
				-- a stab goes out only after the body has been up close for "Approach Lead" s, so the server has seen it there first
				if m.PhaseClose then m.CloseSince = m.CloseSince or now else m.CloseSince = nil end
				if now < (m.NextStab or 0) or not cam or not m.ShotOrigin then return end
				if not m.CloseSince or now - m.CloseSince < m.Values["Approach Lead"] then return end
				m.NextStab = now + STAB_COOLDOWN + 0.03
				m.CloseSince = nil
				local saved = cam.CFrame
				cam.CFrame = CFrame.new(m.ShotOrigin, m.AimHead.Position)
				local okStab, errStab = asGame(fighter.Input, fighter, "StartAiming")
				cam.CFrame = saved
				Shy.Dbg.fired += 1
				Shy.RageFires = (Shy.RageFires or 0) + 1
				Shy.RageFireErr = (not okStab) and tostring(errStab) or nil
				return
			end
			m.FireAcc += dt
			if m.FireAcc < 1 / (m.Values["Fire Rate"] * (Shy.RapidFireMult and Shy.RapidFireMult() or 1)) then return end -- one shot per frame at most
			m.FireAcc = 0
			-- [MechanicsController:EquippedItemInput("StartShooting") then "FinishShooting" 0.03 s later (not for Flamethrower,
			--  it holds) | live Rivals build, read from the decompiled MechanicsController auto-shoot 2026-11-24 | confirmed live:
			--  shots land and damage enemies when run at identity 2]
			local mech = m.Mech()
			local ok, err
			if mech and type(mech.EquippedItemInput) == "function" then
				ok, err = asGame(mech.EquippedItemInput, mech, "StartShooting")
				local item = fighter.EquippedItem
				if ok and not (item and item.Name == "Flamethrower") then
					task.delay(0.03, asGame, mech.EquippedItemInput, mech, "FinishShooting")
				else
					m.Firing = ok and true or false
				end
			else
				ok, err = asGame(fighter.Input, fighter, "StartShooting")
			end
			Shy.Dbg.fired += 1
			Shy.RageFires = (Shy.RageFires or 0) + 1
			Shy.RageFireErr = (not ok) and tostring(err) or nil
		end)
	end

	function Shy.RageOff(m)
		if m.Stand then m.Stand(true) end
		if m.Release then m.Release() end
		if m.StopCosmetic then m.StopCosmetic() end
		pcall(function() RunService:UnbindFromRenderStep("shywareRageBlend") end)
	end

	rageBotMod = addModule("Combat", "RageBot", "Kills every enemy on its own: teleports behind/above the nearest one (or stays put), goes home when the round is clear", Shy.RageInit, Shy.RageOff)
	Shy.KnifeRage = addModule("Combat", "KnifeRage", "Needs the Knife: while you hold it, keeps teleporting behind the nearest enemy and stabs with the right click until they die", Shy.RageInit, Shy.RageOff)
	Shy.KnifeRage.Kind = "knife"
	-- values the shared engine reads that KnifeRage has no setting for
	Shy.KnifeRage.Values.Position, Shy.KnifeRage.Values.Height = "Behind", 18
	Shy.KnifeRage.Values["Fire Rate"], Shy.KnifeRage.Values["Max Shift"] = 10, 0
	Shy.KnifeRage:Bool("Cosmetic Avatar", true)
	Shy.KnifeRage:Mode("View", { "First", "Third" }, "First")
	Shy.KnifeRage:Slider("Return Blend", 0, 1, 0.25, 0.05)
	Shy.KnifeRage:Slider("Jump Height", 1, 12, 5, 0.5)
	Shy.KnifeRage:Slider("Look Sens", 0.2, 3, 1, 0.1)
	Shy.KnifeRage:Slider("Distance", 1.5, 6, 3, 0.5) -- studs behind the victim while stabbing; a stab reaches 7, so this is capped at 6
	Shy.KnifeRage:Slider("Backoff Distance", 8, 30, 14, 1) -- studs it retreats to right after a stab (an RPG or Grenade Launcher victim pushes this past its blast radius)
	Shy.KnifeRage:Slider("Approach Lead", 0, 0.5, 0.2, 0.05) -- seconds the body is up close before the stab goes out, so the server has seen it there
	Shy.KnifeRage:Slider("Immune Hold", 0, 1, 0.4, 0.05)
	Shy.KnifeRage:Slider("Spawn Grace", 0, 1.5, 0.5, 0.05)
	Shy.KnifeRage:Slider("Roam", 0, 2, 0.8, 0.1)
	Shy.KnifeRage:Slider("Evade", 0, 2, 0.6, 0.1)
	Shy.KnifeRage:Slider("Retreat HP", 0, 90, 40, 5)
	Shy.KnifeRage:Slider("Rest Time", 1, 15, 4, 1)

	rageBotMod:Mode("Position", { "Behind", "Above", "Stay" }, "Behind")
	rageBotMod:Bool("Cosmetic Avatar", true)
	rageBotMod:Mode("View", { "First", "Third" }, "First") -- avatar camera: first person (hands + gun) or behind the avatar
	rageBotMod:Slider("Return Blend", 0, 1, 0.25, 0.05) -- seconds the view fades from the avatar camera to the game's after going back; 0 = cut
	rageBotMod:Slider("Jump Height", 1, 12, 5, 0.5) -- studs the avatar jumps; the game's own jump is only ~1.2, this never goes below it
	rageBotMod:Slider("Look Sens", 0.2, 3, 1, 0.1) -- avatar camera speed; 1 = the old fixed 0.0025 rad per pixel
	rageBotMod:Slider("Distance", 4, 14, 8, 1) -- how far behind (or beside) the enemy you stand
	rageBotMod:Slider("Height", 5, 30, 18, 1) -- how far above the enemy in Above mode
	rageBotMod:Slider("Fire Rate", 1, 20, 10, 1)
	rageBotMod:Slider("Immune Hold", 0, 1, 0.4, 0.05) -- seconds the invincible flag must stay off before a target counts as hittable again
	rageBotMod:Slider("Spawn Grace", 0, 1.5, 0.5, 0.05) -- seconds a freshly spawned enemy is held back before it can be shot, covers the delay before the invincible flag arrives
	rageBotMod:Slider("Roam", 0, 2, 1.2, 0.1) -- studs the body keeps drifting around its spot, never standing still; 0 = off
	rageBotMod:Slider("Evade", 0, 2, 1, 0.1) -- studs of per-frame jitter around the spot; 0 = off. [unverified: whether the server still accepts shots from a jittering origin]
	rageBotMod:Slider("Retreat HP", 0, 90, 40, 5) -- % health under which a fresh hit sends the body home; 0 = off
	rageBotMod:Slider("Rest Time", 1, 15, 4, 1) -- seconds it holds back at home after a retreat
	rageBotMod:Slider("Max Shift", 0, 80, 0, 1) -- shot-origin shift past walls; live test: the server rejects shifted shots, so it stays 0

	---------- Movement: SpinBot
	local spinHum
	local spinBot = addModule("Movement", "SpinBot", "Rotates your character; speed is degrees per second", function(m)
		m:Conn(LP.CharacterAdded, function()
			task.wait()
			if m.Enabled then
				local hum = myHum()
				if hum then spinHum = hum hum.AutoRotate = false end
			end
		end)
		m:Conn(RunService.Heartbeat, function(dt)
			if (followMod and followMod.Enabled)  then return end
			local hum, root = myHum(), rootOf(LP.Character)
			if not (hum and root and hum.Health > 0) then return end
			if spinHum ~= hum then spinHum = hum end
			hum.AutoRotate = false
			root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(m.Values.Speed * dt), 0)
		end)
	end, function()
		if spinHum and spinHum.Parent and not ((followMod and followMod.Enabled) ) then spinHum.AutoRotate = true end
		spinHum = nil
	end)
	spinBot:Slider("Speed", 30, 3600, 720, 60)

	---------- Movement: Speed
	local speedStates = setmetatable({}, { __mode = "k" })
	local function applySpeed(m)
		local hum = myHum()
		if not hum then return end
		local state = speedStates[hum]
		if not state then
			state = { Base = hum.WalkSpeed }
			speedStates[hum] = state
		end
		state.Applied = state.Base * m.Values.Multiplier
		if hum.WalkSpeed ~= state.Applied then hum.WalkSpeed = state.Applied end
	end
	local speedMod = addModule("Movement", "Speed", "Multiplies WalkSpeed and restores the base speed when disabled", function(m)
		local function bindHumanoid(hum)
			if m.WalkSpeedConn then
				m.WalkSpeedConn:Disconnect()
				local index = table.find(m.Conns, m.WalkSpeedConn)
				if index then table.remove(m.Conns, index) end
			end
			speedStates[hum] = { Base = hum.WalkSpeed }
			m.WalkSpeedConn = m:Conn(hum:GetPropertyChangedSignal("WalkSpeed"), function() applySpeed(m) end)
			applySpeed(m)
		end
		m:Conn(LP.CharacterAdded, function(char)
			local hum = char:WaitForChild("Humanoid", 5)
			if m.Enabled and hum then bindHumanoid(hum) end
		end)
		if LP.Character then
			task.spawn(function()
				local hum = LP.Character:WaitForChild("Humanoid", 5)
				if m.Enabled and hum then bindHumanoid(hum) end
			end)
		end
	end, function()
		m.WalkSpeedConn = nil
		for hum, state in pairs(speedStates) do
			if hum.Parent and hum.WalkSpeed == state.Applied then hum.WalkSpeed = state.Base end
		end
		table.clear(speedStates)
	end)
	speedMod:Slider("Multiplier", 1, 10, 2, 0.5, function() applySpeed(speedMod) end)

	---------- Visual: Third Person
	local thirdPerson = addModule("Visual", "Third Person", "Forces third person; hold Alt or open the menu to free the mouse", function(m)
		m.Yaw, m.Pitch = 0, 0
		m.Distance = 12
		m.Params = RaycastParams.new()
		m.Params.FilterType = Enum.RaycastFilterType.Exclude
		m.SavedMouseBehavior = UIS.MouseBehavior
		m.SavedMouseIcon = UIS.MouseIconEnabled
		local function altHeld()
			return UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)
		end
		local function resetOrientation()
			local root = rootOf(LP.Character)
			if not root then return end
			local look = root.CFrame.LookVector
			m.Yaw = math.atan2(-look.X, -look.Z)
			m.Pitch = math.asin(math.clamp(look.Y, -1, 1))
		end
		resetOrientation()
		m:Conn(LP.CharacterAdded, function()
			task.wait()
			if m.Enabled then resetOrientation() end
		end)
		m:Conn(UIS.InputChanged, function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
			if altHeld() or (Shy.IsMenuOpen and Shy.IsMenuOpen()) then return end
			local xDirection = m.Values["Invert X"] and 1 or -1
			local yDirection = m.Values["Invert Y"] and 1 or -1
			m.Yaw += input.Delta.X * 0.0025 * xDirection
			m.Pitch = math.clamp(m.Pitch + input.Delta.Y * 0.0025 * yDirection, -1.35, 1.35)
		end)
		RunService:BindToRenderStep("shywareThirdPerson", Enum.RenderPriority.Last.Value + 1, function()
			local freeMouse = altHeld() or (Shy.IsMenuOpen and Shy.IsMenuOpen())
			if freeMouse then
				UIS.MouseBehavior = Enum.MouseBehavior.Default
				UIS.MouseIconEnabled = true
			else
				UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
				UIS.MouseIconEnabled = false
			end
			local cam, hum, root = workspace.CurrentCamera, myHum(), rootOf(LP.Character)
			if not (cam and hum and root and hum.Health > 0) then return end
			cam.CameraType = Enum.CameraType.Custom
			local look = (CFrame.Angles(0, m.Yaw, 0) * CFrame.Angles(m.Pitch, 0, 0)).LookVector
			local target = root.Position + Vector3.new(0, 1.8, 0)
			m.Params.FilterDescendantsInstances = { LP.Character }
			local hit = workspace:Raycast(target, -look * m.Distance, m.Params)
			local distance = hit and math.max(0.5, hit.Distance - 0.4) or m.Distance
			cam.CFrame = CFrame.lookAt(target + look * distance, target)
		end)
	end, function()
		pcall(function() RunService:UnbindFromRenderStep("shywareThirdPerson") end)
		UIS.MouseBehavior = m.SavedMouseBehavior or Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = m.SavedMouseIcon ~= false
	end)
	thirdPerson:Bool("Invert X", false)
	thirdPerson:Bool("Invert Y", false)

	---------- Visual: ESP (names + health bars; tracers and x-ray are options)
	local ESP_COLOR = Color3.fromRGB(211, 211, 211) -- light gray: names, tracers, x-ray
	local function torsoOf(char) -- R15 UpperTorso, R6 Torso, else the root part
		return char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"))
	end
	local espFolder
	local espObjs = {} -- plr -> { bg, bar, hrp, tracer, hl, charConn }
	-- screen point for a world position. Points behind the camera are mirrored and everything is
	-- clamped to the screen edge, so a tracer never vanishes when its target leaves the view.
	local function tracerPoint(cam, pos)
		local sp = cam:WorldToViewportPoint(pos)
		local center = cam.ViewportSize / 2
		local d = Vector2.new(sp.X, sp.Y) - center
		if sp.Z < 0 then
			d = -d
			d = d.Magnitude < 1 and Vector2.new(0, 1) or d.Unit * 10000
		end
		local scale = math.min((center.X - 2) / math.max(math.abs(d.X), 1e-3), (center.Y - 2) / math.max(math.abs(d.Y), 1e-3))
		if scale < 1 then d = d * scale end
		return center + d
	end
	local function espWipe(o)
		if o.bg then o.bg:Destroy() o.bg = nil end
		if o.hl then o.hl:Destroy() o.hl = nil end
		if o.tracer then pcall(function() o.tracer:Remove() end) o.tracer = nil end
		o.bar, o.hrp, o.torso, o.hp = nil, nil, nil, nil
		o.hum, o.alive, o.shown, o.trShown = nil, nil, nil, nil
	end
	local function espClean(plr)
		local o = espObjs[plr]
		if not o then return end
		espObjs[plr] = nil
		espWipe(o)
		if o.charConn then o.charConn:Disconnect() end
	end
	local function espAttach(m, plr)
		if plr == LP then return end
		espClean(plr)
		local o = {}
		espObjs[plr] = o
		local function build(char)
			espWipe(o)
			local hrp = char:WaitForChild("HumanoidRootPart", 5)
			if not (hrp and m.Enabled and espObjs[plr] == o and espFolder) then return end
			local bg = create("BillboardGui", { Name = plr.Name, AlwaysOnTop = true, Size = UDim2.new(5, 0, 2.5, 0), StudsOffset = Vector3.new(0, 2.5, 0), ResetOnSpawn = false, Adornee = hrp, Parent = espFolder })
			create("TextLabel", { Size = UDim2.new(1, 0, 0.4, 0), BackgroundTransparency = 1, Text = plr.Name, TextColor3 = ESP_COLOR, FontFace = FONT_B, TextScaled = true, Parent = bg })
			local back = create("Frame", { Size = UDim2.new(0.8, 0, 0.15, 0), Position = UDim2.new(0.1, 0, 0.45, 0), BackgroundColor3 = Color3.fromRGB(50, 45, 70), BorderSizePixel = 0, Parent = bg })
			o.bar = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 255, 0), BorderSizePixel = 0, Parent = back })
			o.bg, o.hrp = bg, hrp
			if m.Values["X-Ray"] then
				o.hl = create("Highlight", { FillColor = ESP_COLOR, OutlineColor = ESP_COLOR, FillTransparency = 0.6, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = char, Parent = char })
			end
		end
		if plr.Character then task.spawn(build, plr.Character) end
		o.charConn = plr.CharacterAdded:Connect(function(char) task.wait(0.5) build(char) end)
	end
	local esp = addModule("Visual", "ESP", "Names and health bars through walls", function(m)
		espFolder = create("Folder", { Name = "shywareESP" })
		if not pcall(function() espFolder.Parent = CoreGui end) then espFolder.Parent = gui.Parent end
		for _, plr in ipairs(Players:GetPlayers()) do espAttach(m, plr) end
		m:Conn(Players.PlayerAdded, function(plr) espAttach(m, plr) end)
		m:Conn(Players.PlayerRemoving, espClean)
		-- perf: alive / health / visibility are refreshed at 10 Hz and only written when they change;
		-- only the tracer endpoints move every frame, and the projection of your own torso is done once
		local acc, myT = 0, nil
		m:Conn(RunService.RenderStepped, function(dt)
			local cam = workspace.CurrentCamera
			if not cam then return end
			acc += dt
			local slow = acc >= 0.1
			if slow then acc = 0 end
			local tracersOn = m.Values.Tracers and Drawing ~= nil
			local range = m.Values["Tracer Range"]
			local from
			if tracersOn then
				-- while the RageBot avatar is driven, tracers (and the range check) start from the avatar's torso instead of the real
				-- body, which is out at the enemy; otherwise from your own torso as before
				local avatar = (rageBotMod and rageBotMod.CosmeticModel) or (Shy.KnifeRage and Shy.KnifeRage.CosmeticModel)
				local avatarTorso = avatar and avatar.Parent and torsoOf(avatar)
				if avatarTorso then
					myT = avatarTorso
				elseif not (myT and myT.Parent) or (myT.Parent and myT.Parent.Name == "shywareRageCosmetic") then
					myT = torsoOf(LP.Character)
				end
				if myT then
					local mine = cam:WorldToViewportPoint(myT.Position)
					-- from your torso; if it isn't in front of the camera (first person), from bottom centre
					from = mine.Z > 0 and Vector2.new(mine.X, mine.Y) or Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
				end
			end
			for plr, o in pairs(espObjs) do
				if slow then
					local hum = o.hum
					if not (hum and hum.Parent) then
						local char = plr.Character
						hum = char and char:FindFirstChildOfClass("Humanoid")
						o.hum = hum
					end
					local alive = o.bg ~= nil and o.hrp ~= nil and o.hrp.Parent ~= nil and hum ~= nil and hum.Health > 0
					o.alive = alive
					if o.bg and o.shown ~= alive then o.shown = alive o.bg.Enabled = alive end
					if alive then
						local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
						if hp ~= o.hp then
							o.hp = hp
							o.bar.Size = UDim2.fromScale(hp, 1)
							o.bar.BackgroundColor3 = hp > 0.6 and Color3.fromRGB(0, 255, 0) or hp > 0.3 and Color3.fromRGB(255, 165, 0) or Color3.fromRGB(255, 0, 0)
						end
					end
				end
				if tracersOn and o.alive and o.bg and not o.tracer then
					local ok, line = pcall(Drawing.new, "Line")
					if ok then
						line.Visible, line.Color, line.Thickness, line.Transparency = false, ESP_COLOR, 1.5, 0.9
						o.tracer = line
					end
				end
				local tr = o.tracer
				if tr then
					local shown = false
					if tracersOn and o.alive and from then
						local target = o.torso
						if not (target and target.Parent) then target = torsoOf(plr.Character) o.torso = target end
						if target and (target.Position - myT.Position).Magnitude <= range then
							tr.From = from
							tr.To = tracerPoint(cam, target.Position)
							shown = true
						end
					end
					if o.trShown ~= shown then o.trShown = shown tr.Visible = shown end
				end
			end
		end)
	end, function()
		for plr in pairs(espObjs) do espClean(plr) end
		if espFolder then espFolder:Destroy() espFolder = nil end
	end)
	esp:Bool("Tracers", true)
	esp:Slider("Tracer Range", 50, 1000, 250, 10) -- studs; players beyond it get no tracer
	esp:Bool("X-Ray", true, function(_, m)
		for _, plr in ipairs(Players:GetPlayers()) do espAttach(m, plr) end -- rebuild so highlights appear/disappear
	end)

	---------- Utility: Unlock All (one-time use: second press only shows a notification)
	-- body below is the pasted unlock script, verbatim, wrapped in a function so it runs once on demand
	local function runUnlockAll()
-- PARTIE 1/2 - TOUT SAUF FINISHERS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local playerScripts = player.PlayerScripts
local controllers = playerScripts.Controllers
local EnumLibrary = require(ReplicatedStorage.Modules:WaitForChild("EnumLibrary", 10))
if EnumLibrary then EnumLibrary:WaitForEnumBuilder() end
local CosmeticLibrary = require(ReplicatedStorage.Modules:WaitForChild("CosmeticLibrary", 10))
local ItemLibrary = require(ReplicatedStorage.Modules:WaitForChild("ItemLibrary", 10))
local DataController = require(controllers:WaitForChild("PlayerDataController", 10))
local equipped, favorites = {}, {}
local constructingWeapon, viewingProfile = nil, nil
local lastUsedWeapon = nil

-- [why wraps were never stored: in this executor an error caught by pcall INSIDE a __namecall hook still escapes to the caller (live 2026-11-28:
--  pcall(function() error("plain") end) inside a hooked FireServer made the call itself fail with "plain"), and EnumLibrary:ToEnum throws for every name that has no
--  enum (all wraps and emotes, skins have one). cloneCosmetic runs inside the EquipCosmetic hooks, so equipping a wrap raised the name and nothing was saved.
--  The enum of every cosmetic is therefore read here, outside any hook, and the hooks only read the cache | confirmed live: ToEnum ok for a skin, error for wraps/emotes]
local enumCache = {}
local function enumOf(name)
    local cached = enumCache[name]
    if cached ~= nil then return cached or nil end
    if not EnumLibrary then return nil end
    local ok, id = pcall(EnumLibrary.ToEnum, EnumLibrary, name)
    enumCache[name] = (ok and id) or false
    return (ok and id) or nil
end
for cosmeticName in pairs(CosmeticLibrary.Cosmetics) do enumOf(cosmeticName) end

local function cloneCosmetic(name, cosmeticType, options)
    local base = CosmeticLibrary.Cosmetics[name]
    if not base then return nil end
    local data = {}
    for key, value in pairs(base) do data[key] = value end
    data.Name = name
    data.Type = data.Type or cosmeticType
    data.Seed = data.Seed or math.random(1, 1000000)
    local enumId = enumOf(name)
    if enumId then data.Enum, data.ObjectID = enumId, data.ObjectID or enumId end
    if options then
        if options.inverted ~= nil then data.Inverted = options.inverted end
        if options.favoritesOnly ~= nil then data.OnlyUseFavorites = options.favoritesOnly end
    end
    return data
end

-- what each player has equipped: yours, or what another shyware user shares (registry /api/cos, filled by Shy.CosOthers in the settings column)
local noEquipped, sharedCache = {}, {}
Shy.UnlockEquipped = equipped
local function eqOf(plr)
    if plr == player then return equipped end
    local shared = plr and Shy.CosOthers and Shy.CosOthers[plr.UserId]
    local raw = shared and shared.eq
    if type(raw) ~= "table" then return noEquipped end
    local cached = sharedCache[plr.UserId]
    if cached and cached.src == raw then return cached.built end
    local built = {}
    for weapon, cosmetics in pairs(raw) do
        if type(weapon) == "string" and type(cosmetics) == "table" then
            for cosmeticType, d in pairs(cosmetics) do
                if type(d) == "table" and type(d.n) == "string" then
                    local cloned = cloneCosmetic(d.n, cosmeticType, {inverted = d.i})
                    if cloned then
                        if type(d.s) == "number" then cloned.Seed = d.s end
                        built[weapon] = built[weapon] or {}
                        built[weapon][cosmeticType] = cloned
                    end
                end
            end
        end
    end
    sharedCache[plr.UserId] = {src = raw, built = built}
    return built
end
Shy.UnlockEqOf = eqOf -- for checking what a player is shown with

local saveFile = "unlockall/config.json"
local function saveConfig()
    if not writefile then return end
    pcall(function()
        local config = {equipped = {}, favorites = favorites}
        for weapon, cosmetics in pairs(equipped) do
            config.equipped[weapon] = {}
            for cosmeticType, cosmeticData in pairs(cosmetics) do
                if cosmeticData and cosmeticData.Name then
                    config.equipped[weapon][cosmeticType] = {
                        name = cosmeticData.Name, seed = cosmeticData.Seed, inverted = cosmeticData.Inverted
                    }
                end
            end
        end
        makefolder("unlockall")
        writefile(saveFile, HttpService:JSONEncode(config))
    end)
end

local function loadConfig()
    if not readfile or not isfile or not isfile(saveFile) then return end
    pcall(function()
        local config = HttpService:JSONDecode(readfile(saveFile))
        if config.equipped then
            for weapon, cosmetics in pairs(config.equipped) do
                equipped[weapon] = {}
                for cosmeticType, cosmeticData in pairs(cosmetics) do
                    local cloned = cloneCosmetic(cosmeticData.name, cosmeticType, {inverted = cosmeticData.inverted})
                    if cloned then cloned.Seed = cosmeticData.seed equipped[weapon][cosmeticType] = cloned end
                end
            end
        end
        favorites = config.favorites or {}
    end)
end

-- ==================== VERSION SKINS ====================
CosmeticLibrary.OwnsCosmeticNormally = function(self, inventory, name, weapon)
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    if cosmetic and cosmetic.Type == "Skin" then return true end
    return false
end

CosmeticLibrary.OwnsCosmeticUniversally = function(self, inventory, name, weapon)
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    if cosmetic and cosmetic.Type == "Skin" then return true end
    return false
end

CosmeticLibrary.OwnsCosmeticForWeapon = function(self, inventory, name, weapon)
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    if cosmetic and cosmetic.Type == "Skin" then return true end
    return false
end

local originalOwnsCosmetic = CosmeticLibrary.OwnsCosmetic
CosmeticLibrary.OwnsCosmetic = function(self, inventory, name, weapon)
    if name:find("MISSING_") then return originalOwnsCosmetic(self, inventory, name, weapon) end
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    -- EXCLURE LES FINISHERS
    if cosmetic and cosmetic.Type == "Skin" then return true end
    return originalOwnsCosmetic(self, inventory, name, weapon)
end

local originalGet = DataController.Get
DataController.Get = function(self, key)
    local data = originalGet(self, key)
    if key == "CosmeticInventory" then
        local proxy = {}
        if data then for k, v in pairs(data) do
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and cosmetic.Type == "Skin" then proxy[k] = v end
        end end
        return setmetatable(proxy, {__index = function(t, k)
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and cosmetic.Type == "Skin" then return true end
            return nil
        end})
    end
    if key == "FavoritedCosmetics" then
        local result = data and table.clone(data) or {}
        for weapon, favs in pairs(favorites) do
            result[weapon] = result[weapon] or {}
            for name, isFav in pairs(favs) do
                local cosmetic = CosmeticLibrary.Cosmetics[name]
                if cosmetic and cosmetic.Type == "Skin" then result[weapon][name] = isFav end
            end
        end
        return result
    end
    return data
end

local originalGetWeaponData = DataController.GetWeaponData
DataController.GetWeaponData = function(self, weaponName)
    local data = originalGetWeaponData(self, weaponName)
    if not data then return nil end
    local merged = {}
    for key, value in pairs(data) do merged[key] = value end
    merged.Name = weaponName
    if equipped[weaponName] then
        for cosmeticType, cosmeticData in pairs(equipped[weaponName]) do
            if cosmeticType == "Skin" then merged[cosmeticType] = cosmeticData end
        end
    end
    return merged
end

local FighterController
pcall(function() FighterController = require(controllers:WaitForChild("FighterController", 10)) end)

if hookmetamethod then
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local dataRemotes = remotes and remotes:FindFirstChild("Data")
    local equipRemote = dataRemotes and dataRemotes:FindFirstChild("EquipCosmetic")
    local favoriteRemote = dataRemotes and dataRemotes:FindFirstChild("FavoriteCosmetic")
    local replicationRemotes = remotes and remotes:FindFirstChild("Replication")
    local fighterRemotes = replicationRemotes and replicationRemotes:FindFirstChild("Fighter")
    local useItemRemote = fighterRemotes and fighterRemotes:FindFirstChild("UseItem")

    if equipRemote then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() ~= "FireServer" then return oldNamecall(self, ...) end
            local args = {...}
            if useItemRemote and self == useItemRemote then
                local objectID = args[1]
                if FighterController then
                    pcall(function()
                        local fighter = FighterController:GetFighter(player)
                        if fighter and fighter.Items then
                            for _, item in pairs(fighter.Items) do
                                if item:Get("ObjectID") == objectID then lastUsedWeapon = item.Name break end
                            end
                        end
                    end)
                end
            end
            if self == equipRemote then
                local weaponName, cosmeticType, cosmeticName, options = args[1], args[2], args[3], args[4] or {}
                -- EXCLURE LES FINISHERS
                if cosmeticType ~= "Skin" then return oldNamecall(self, ...) end
                if cosmeticName and cosmeticName ~= "None" and cosmeticName ~= "" then
                    local inventory = DataController:Get("CosmeticInventory")
                    if inventory and rawget(inventory, cosmeticName) then return oldNamecall(self, ...) end
                end
                equipped[weaponName] = equipped[weaponName] or {}
                if not cosmeticName or cosmeticName == "None" or cosmeticName == "" then
                    equipped[weaponName][cosmeticType] = nil
                    if not next(equipped[weaponName]) then equipped[weaponName] = nil end
                else
                    local cloned = cloneCosmetic(cosmeticName, cosmeticType, {inverted = options.IsInverted, favoritesOnly = options.OnlyUseFavorites})
                    if cloned then equipped[weaponName][cosmeticType] = cloned end
                end
                task.defer(function()
                    pcall(function() DataController.CurrentData:Replicate("WeaponInventory") end)
                    task.wait(0.2)
                    saveConfig()
                end)
                return
            end
            if self == favoriteRemote then
                local cosmetic = CosmeticLibrary.Cosmetics[args[2]]
                if cosmetic and cosmetic.Type == "Skin" then
                    favorites[args[1]] = favorites[args[1]] or {}
                    favorites[args[1]][args[2]] = args[3] or nil
                    saveConfig()
                    task.spawn(function() pcall(function() DataController.CurrentData:Replicate("FavoritedCosmetics") end) end)
                end
                return
            end
            return oldNamecall(self, ...)
        end)
    end
end

local ClientItem
pcall(function() ClientItem = require(player.PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem) end)

if ClientItem and ClientItem._CreateViewModel then
    local originalCreateViewModel = ClientItem._CreateViewModel
    ClientItem._CreateViewModel = function(self, viewmodelRef)
        local weaponName = self.Name
        local weaponPlayer = self.ClientFighter and self.ClientFighter.Player
        constructingWeapon = (weaponPlayer == player) and weaponName or nil
        if eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Skin and viewmodelRef then
            local dataKey, skinKey, nameKey = self:ToEnum("Data"), self:ToEnum("Skin"), self:ToEnum("Name")
            if viewmodelRef[dataKey] then
                viewmodelRef[dataKey][skinKey] = eqOf(weaponPlayer)[weaponName].Skin
                viewmodelRef[dataKey][nameKey] = eqOf(weaponPlayer)[weaponName].Skin.Name
            elseif viewmodelRef.Data then
                viewmodelRef.Data.Skin = eqOf(weaponPlayer)[weaponName].Skin
                viewmodelRef.Data.Name = eqOf(weaponPlayer)[weaponName].Skin.Name
            end
        end
        local result = originalCreateViewModel(self, viewmodelRef)
        constructingWeapon = nil
        return result
    end
end

local viewModelModule = player.PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem:FindFirstChild("ClientViewModel")
if viewModelModule then
    local ClientViewModel = require(viewModelModule)
    local originalNew = ClientViewModel.new
    ClientViewModel.new = function(replicatedData, clientItem)
        local weaponPlayer = clientItem.ClientFighter and clientItem.ClientFighter.Player
        local weaponName = constructingWeapon or clientItem.Name
        if eqOf(weaponPlayer)[weaponName] then
            local ReplicatedClass = require(ReplicatedStorage.Modules.ReplicatedClass)
            local dataKey = ReplicatedClass:ToEnum("Data")
            replicatedData[dataKey] = replicatedData[dataKey] or {}
            local cosmetics = eqOf(weaponPlayer)[weaponName]
            if cosmetics.Skin then replicatedData[dataKey][ReplicatedClass:ToEnum("Skin")] = cosmetics.Skin end
        end
        local result = originalNew(replicatedData, clientItem)
        return result
    end
end

local originalGetViewModelImage = ItemLibrary.GetViewModelImageFromWeaponData
ItemLibrary.GetViewModelImageFromWeaponData = function(self, weaponData, highRes)
    if not weaponData then return originalGetViewModelImage(self, weaponData, highRes) end
    local weaponName = weaponData.Name
    local shouldShowSkin = (weaponData.Skin and equipped[weaponName] and weaponData.Skin == equipped[weaponName].Skin) or (viewingProfile == player and equipped[weaponName] and equipped[weaponName].Skin)
    if shouldShowSkin and equipped[weaponName] and equipped[weaponName].Skin then
        local skinInfo = self.ViewModels[equipped[weaponName].Skin.Name]
        if skinInfo then return skinInfo[highRes and "ImageHighResolution" or "Image"] or skinInfo.Image end
    end
    return originalGetViewModelImage(self, weaponData, highRes)
end

-- ==================== VERSION CHARMS ====================
local originalOwnsCosmeticCharm = CosmeticLibrary.OwnsCosmetic
CosmeticLibrary.OwnsCosmetic = function(self, inventory, name, weapon)
    if name:find("MISSING_") then return originalOwnsCosmeticCharm(self, inventory, name, weapon) end
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    -- EXCLURE LES FINISHERS
    if cosmetic and (cosmetic.Type == "Charm" or name:lower():find("charm")) then return true end
    return originalOwnsCosmeticCharm(self, inventory, name, weapon)
end

local originalGetCharm = DataController.Get
DataController.Get = function(self, key)
    local data = originalGetCharm(self, key)
    if key == "CosmeticInventory" then
        local proxy = {}
        if data then for k, v in pairs(data) do
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Charm" or k:lower():find("charm")) then proxy[k] = v end
        end end
        return setmetatable(proxy, {__index = function(t, k)
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Charm" or k:lower():find("charm")) then return true end
            return nil
        end})
    end
    if key == "FavoritedCosmetics" then
        local result = data and table.clone(data) or {}
        for weapon, favs in pairs(favorites) do
            result[weapon] = result[weapon] or {}
            for name, isFav in pairs(favs) do
                local cosmetic = CosmeticLibrary.Cosmetics[name]
                if cosmetic and (cosmetic.Type == "Charm" or name:lower():find("charm")) then result[weapon][name] = isFav end
            end
        end
        return result
    end
    return data
end

local originalGetWeaponDataCharm = DataController.GetWeaponData
DataController.GetWeaponData = function(self, weaponName)
    local data = originalGetWeaponDataCharm(self, weaponName)
    if not data then return nil end
    local merged = {}
    for key, value in pairs(data) do merged[key] = value end
    merged.Name = weaponName
    if equipped[weaponName] then
        for cosmeticType, cosmeticData in pairs(equipped[weaponName]) do
            if cosmeticType == "Charm" then merged[cosmeticType] = cosmeticData end
        end
    end
    return merged
end

if hookmetamethod then
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local dataRemotes = remotes and remotes:FindFirstChild("Data")
    local equipRemote = dataRemotes and dataRemotes:FindFirstChild("EquipCosmetic")
    local favoriteRemote = dataRemotes and dataRemotes:FindFirstChild("FavoriteCosmetic")

    if equipRemote then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() ~= "FireServer" then return oldNamecall(self, ...) end
            local args = {...}
            if self == equipRemote then
                local weaponName, cosmeticType, cosmeticName, options = args[1], args[2], args[3], args[4] or {}
                if cosmeticType ~= "Charm" then return oldNamecall(self, ...) end
                if cosmeticName and cosmeticName ~= "None" and cosmeticName ~= "" then
                    local inventory = DataController:Get("CosmeticInventory")
                    if inventory and rawget(inventory, cosmeticName) then return oldNamecall(self, ...) end
                end
                equipped[weaponName] = equipped[weaponName] or {}
                if not cosmeticName or cosmeticName == "None" or cosmeticName == "" then
                    equipped[weaponName][cosmeticType] = nil
                    if not next(equipped[weaponName]) then equipped[weaponName] = nil end
                else
                    local cloned = cloneCosmetic(cosmeticName, cosmeticType, {inverted = options.IsInverted, favoritesOnly = options.OnlyUseFavorites})
                    if cloned then equipped[weaponName][cosmeticType] = cloned end
                end
                task.defer(function()
                    pcall(function() DataController.CurrentData:Replicate("WeaponInventory") end)
                    task.wait(0.2)
                    saveConfig()
                end)
                return
            end
            if self == favoriteRemote then
                local cosmetic = CosmeticLibrary.Cosmetics[args[2]]
                if cosmetic and (cosmetic.Type == "Charm" or args[2]:lower():find("charm")) then
                    favorites[args[1]] = favorites[args[1]] or {}
                    favorites[args[1]][args[2]] = args[3] or nil
                    saveConfig()
                    task.spawn(function() pcall(function() DataController.CurrentData:Replicate("FavoritedCosmetics") end) end)
                end
                return
            end
            return oldNamecall(self, ...)
        end)
    end
end

if ClientItem and ClientItem._CreateViewModel then
    local originalCreateViewModelCharm = ClientItem._CreateViewModel
    ClientItem._CreateViewModel = function(self, viewmodelRef)
        local weaponName = self.Name
        local weaponPlayer = self.ClientFighter and self.ClientFighter.Player
        constructingWeapon = (weaponPlayer == player) and weaponName or nil
        if eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Charm and viewmodelRef then
            local dataKey, charmKey, nameKey = self:ToEnum("Data"), self:ToEnum("Charm"), self:ToEnum("Name")
            if viewmodelRef[dataKey] then
                viewmodelRef[dataKey][charmKey] = eqOf(weaponPlayer)[weaponName].Charm
                viewmodelRef[dataKey][nameKey] = eqOf(weaponPlayer)[weaponName].Charm.Name
            elseif viewmodelRef.Data then
                viewmodelRef.Data.Charm = eqOf(weaponPlayer)[weaponName].Charm
                viewmodelRef.Data.Name = eqOf(weaponPlayer)[weaponName].Charm.Name
            end
        end
        local result = originalCreateViewModelCharm(self, viewmodelRef)
        constructingWeapon = nil
        return result
    end
end

if viewModelModule then
    local ClientViewModel = require(viewModelModule)
    if ClientViewModel.GetCharm then
        local originalGetCharmFunc = ClientViewModel.GetCharm
        ClientViewModel.GetCharm = function(self)
            local weaponName = self.ClientItem and self.ClientItem.Name
            local weaponPlayer = self.ClientItem and self.ClientItem.ClientFighter and self.ClientItem.ClientFighter.Player
            if weaponName and eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Charm then
                return eqOf(weaponPlayer)[weaponName].Charm
            end
            return originalGetCharmFunc(self)
        end
    end
    local originalNewCharm = ClientViewModel.new
    ClientViewModel.new = function(replicatedData, clientItem)
        local weaponPlayer = clientItem.ClientFighter and clientItem.ClientFighter.Player
        local weaponName = constructingWeapon or clientItem.Name
        if eqOf(weaponPlayer)[weaponName] then
            local ReplicatedClass = require(ReplicatedStorage.Modules.ReplicatedClass)
            local dataKey = ReplicatedClass:ToEnum("Data")
            replicatedData[dataKey] = replicatedData[dataKey] or {}
            local cosmetics = eqOf(weaponPlayer)[weaponName]
            if cosmetics.Charm then replicatedData[dataKey][ReplicatedClass:ToEnum("Charm")] = cosmetics.Charm end
        end
        local result = originalNewCharm(replicatedData, clientItem)
        return result
    end
end

-- ==================== VERSION DANCES ====================
local originalOwnsCosmeticDance = CosmeticLibrary.OwnsCosmetic
CosmeticLibrary.OwnsCosmetic = function(self, inventory, name, weapon)
    if name:find("MISSING_") then return originalOwnsCosmeticDance(self, inventory, name, weapon) end
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    -- EXCLURE LES FINISHERS
    if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or name:lower():find("dance") or name:lower():find("emote")) then return true end
    return originalOwnsCosmeticDance(self, inventory, name, weapon)
end

local originalGetDance = DataController.Get
DataController.Get = function(self, key)
    local data = originalGetDance(self, key)
    if key == "CosmeticInventory" then
        local proxy = {}
        if data then for k, v in pairs(data) do
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or k:lower():find("dance") or k:lower():find("emote")) then proxy[k] = v end
        end end
        return setmetatable(proxy, {__index = function(t, k)
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or k:lower():find("dance") or k:lower():find("emote")) then return true end
            return nil
        end})
    end
    if key == "FavoritedCosmetics" then
        local result = data and table.clone(data) or {}
        for weapon, favs in pairs(favorites) do
            result[weapon] = result[weapon] or {}
            for name, isFav in pairs(favs) do
                local cosmetic = CosmeticLibrary.Cosmetics[name]
                if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or name:lower():find("dance") or name:lower():find("emote")) then result[weapon][name] = isFav end
            end
        end
        return result
    end
    return data
end

local originalGetWeaponDataDance = DataController.GetWeaponData
DataController.GetWeaponData = function(self, weaponName)
    local data = originalGetWeaponDataDance(self, weaponName)
    if not data then return nil end
    local merged = {}
    for key, value in pairs(data) do merged[key] = value end
    merged.Name = weaponName
    return merged
end

if hookmetamethod then
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local dataRemotes = remotes and remotes:FindFirstChild("Data")
    local equipRemote = dataRemotes and dataRemotes:FindFirstChild("EquipCosmetic")
    local favoriteRemote = dataRemotes and dataRemotes:FindFirstChild("FavoriteCosmetic")

    if equipRemote then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() ~= "FireServer" then return oldNamecall(self, ...) end
            local args = {...}
            if self == equipRemote then
                local weaponName, cosmeticType, cosmeticName, options = args[1], args[2], args[3], args[4] or {}
                if cosmeticType == "Dance" or cosmeticType == "Emote" or (cosmeticName and (cosmeticName:lower():find("dance") or cosmeticName:lower():find("emote"))) then
                    equipped.Dances = equipped.Dances or {}
                    if not cosmeticName or cosmeticName == "None" or cosmeticName == "" then
                        equipped.Dances[cosmeticType] = nil
                    else
                        local cloned = cloneCosmetic(cosmeticName, cosmeticType, {inverted = options.IsInverted, favoritesOnly = options.OnlyUseFavorites})
                        if cloned then equipped.Dances[cosmeticType] = cloned end
                    end
                    task.defer(function()
                        pcall(function() DataController.CurrentData:Replicate("CosmeticInventory") end)
                        task.wait(0.2)
                        saveConfig()
                    end)
                    return
                end
                return oldNamecall(self, ...)
            end
            if self == favoriteRemote then
                local cosmetic = CosmeticLibrary.Cosmetics[args[2]]
                if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or args[2]:lower():find("dance") or args[2]:lower():find("emote")) then
                    favorites[args[1]] = favorites[args[1]] or {}
                    favorites[args[1]][args[2]] = args[3] or nil
                    saveConfig()
                    task.spawn(function() pcall(function() DataController.CurrentData:Replicate("FavoritedCosmetics") end) end)
                end
                return
            end
            return oldNamecall(self, ...)
        end)
    end
end

local EmoteController
pcall(function()
    EmoteController = require(controllers:WaitForChild("EmoteController", 10))
    if EmoteController and EmoteController.GetEmotes then
        local originalGetEmotes = EmoteController.GetEmotes
        EmoteController.GetEmotes = function(self)
            local emotes = originalGetEmotes(self)
            for name, cosmetic in pairs(CosmeticLibrary.Cosmetics) do
                if cosmetic and (cosmetic.Type == "Dance" or cosmetic.Type == "Emote" or name:lower():find("dance") or name:lower():find("emote")) then
                    if not emotes[name] then
                        emotes[name] = {
                            Name = name,
                            Type = cosmetic.Type,
                            ObjectID = cosmetic.ObjectID,
                            Enum = cosmetic.Enum
                        }
                    end
                end
            end
            return emotes
        end
    end
end)

-- ==================== EMOTES, CLIENT SIDE ====================
-- [EmoteController:EquipEmote(slot, name) fires Remotes.Data.EquipEmote; :UseEmote(slot) reads PlayerDataController:Get("EquippedEmotes")[slot].Name and calls
--  :UseEmoteByName(name), which fires Remotes.Replication.Fighter.UseEmoteByName; the server answers by replicating "EmotePlayed" and
--  ClientHumanoidEntity:PlayEmote(serial) runs require(ReplicatedStorage.Modules.Emotes[name]).new(humanoid), SetSerial(serial), PlayClient() | live Rivals build,
--  all three decompiled 2026-11-28 | confirmed in the source] The server refuses emotes you do not own, so those are equipped and played here only (nobody else sees them).
do
    local localEmotes = {} -- slot -> emote name, yours only
    local emotesFile = "unlockall/emotes.json"
    local function saveEmotes()
        if not writefile then return end
        pcall(function()
            local list = {}
            for slot, name in pairs(localEmotes) do list[#list + 1] = {slot = slot, name = name} end
            makefolder("unlockall")
            writefile(emotesFile, HttpService:JSONEncode(list))
        end)
    end
    pcall(function()
        if readfile and isfile and isfile(emotesFile) then
            for _, entry in ipairs(HttpService:JSONDecode(readfile(emotesFile))) do
                if entry.name and CosmeticLibrary.Cosmetics[entry.name] then localEmotes[entry.slot] = entry.name end
            end
        end
    end)
    local function reallyOwned(name)
        local ok, inventory = pcall(function() return DataController.CurrentData:Get("CosmeticInventory") end)
        return ok and type(inventory) == "table" and inventory[name] ~= nil
    end
    local function refreshEmotes()
        pcall(function() DataController.CurrentData:Replicate("EquippedEmotes") end)
        pcall(function() EmoteController.CanEmoteChanged:Fire() end)
    end
    local function holdsLocal(name)
        for _, n in pairs(localEmotes) do if n == name then return true end end
        return false
    end

    if EmoteController and type(EmoteController.EquipEmote) == "function" then
        local originalEquipEmote = EmoteController.EquipEmote
        EmoteController.EquipEmote = function(self, slot, name)
            if name == nil or name == "" or name == "None" then
                if localEmotes[slot] then
                    localEmotes[slot] = nil
                    saveEmotes()
                    refreshEmotes()
                end
                return originalEquipEmote(self, slot, name)
            end
            local cosmetic = CosmeticLibrary.Cosmetics[name]
            if cosmetic and cosmetic.Type == "Emote" and not reallyOwned(name) then
                for other, held in pairs(localEmotes) do
                    if held == name then localEmotes[other] = nil end -- an emote sits in one slot
                end
                localEmotes[slot] = name
                saveEmotes()
                refreshEmotes()
                return
            end
            if localEmotes[slot] then localEmotes[slot] = nil saveEmotes() end -- a real emote takes the slot
            return originalEquipEmote(self, slot, name)
        end
    end

    local originalGetForEmotes = DataController.Get
    DataController.Get = function(self, key)
        local data = originalGetForEmotes(self, key)
        if key == "EquippedEmotes" and next(localEmotes) ~= nil then
            local merged = {}
            if type(data) == "table" then for slot, value in pairs(data) do merged[slot] = value end end
            for slot, name in pairs(localEmotes) do
                local cloned = cloneCosmetic(name, "Emote")
                if cloned then merged[slot] = cloned end
            end
            return merged
        end
        return data
    end

    if type(DataController.IsEmoteEquipped) == "function" then
        local originalIsEmoteEquipped = DataController.IsEmoteEquipped
        DataController.IsEmoteEquipped = function(self, name, ...)
            if holdsLocal(name) then return true end
            return originalIsEmoteEquipped(self, name, ...)
        end
    end

    local localCount, watcher = 0, nil
    local function playHere(name)
        local fighter = FighterController and FighterController:GetFighter(player)
        local entity = fighter and fighter.Entity
        if not (entity and type(entity.PlayEmote) == "function") then return end
        local cloned = cloneCosmetic(name, "Emote")
        localCount += 1
        local played = pcall(entity.PlayEmote, entity, {Name = name, Seed = cloned and cloned.Seed or math.random(1, 1000000), ObjectID = "shyemote" .. localCount})
        if not played then return end
        -- the server would stop the emote when you move or act: do the same here
        if watcher then watcher:Disconnect() end
        local started = os.clock()
        watcher = RunService.Heartbeat:Connect(function()
            local hum = entity.Humanoid
            if not (entity:IsEmoting() and hum and hum.Parent) then
                watcher:Disconnect()
                watcher = nil
                return
            end
            if os.clock() - started > 0.4 and (hum.MoveDirection.Magnitude > 0.1 or hum.Jump or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
                pcall(entity.CancelEmote, entity)
                watcher:Disconnect()
                watcher = nil
            end
        end)
    end
    if EmoteController and type(EmoteController.UseEmoteByName) == "function" then
        local originalUseEmoteByName = EmoteController.UseEmoteByName
        EmoteController.UseEmoteByName = function(self, name)
            local cosmetic = CosmeticLibrary.Cosmetics[name]
            if cosmetic and cosmetic.Type == "Emote" and not reallyOwned(name) then
                self._equipping_items_cooldown = tick() + 0.5
                playHere(name)
                return
            end
            return originalUseEmoteByName(self, name)
        end
    end
    refreshEmotes()
end

-- ==================== VERSION WRAPS ====================
local originalOwnsCosmeticWrap = CosmeticLibrary.OwnsCosmetic
CosmeticLibrary.OwnsCosmetic = function(self, inventory, name, weapon)
    if name:find("MISSING_") then return originalOwnsCosmeticWrap(self, inventory, name, weapon) end
    local cosmetic = CosmeticLibrary.Cosmetics[name]
    -- EXCLURE LES FINISHERS
    if cosmetic and (cosmetic.Type == "Wrap" or cosmetic.Type == "Wrapping" or name:lower():find("wrap")) then return true end
    return originalOwnsCosmeticWrap(self, inventory, name, weapon)
end

local originalGetWrapVer = DataController.Get
DataController.Get = function(self, key)
    local data = originalGetWrapVer(self, key)
    if key == "CosmeticInventory" then
        local proxy = {}
        if data then for k, v in pairs(data) do
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Wrap" or cosmetic.Type == "Wrapping" or k:lower():find("wrap")) then proxy[k] = v end
        end end
        return setmetatable(proxy, {__index = function(t, k)
            local cosmetic = CosmeticLibrary.Cosmetics[k]
            -- EXCLURE LES FINISHERS
            if cosmetic and (cosmetic.Type == "Wrap" or cosmetic.Type == "Wrapping" or k:lower():find("wrap")) then return true end
            return nil
        end})
    end
    if key == "FavoritedCosmetics" then
        local result = data and table.clone(data) or {}
        for weapon, favs in pairs(favorites) do
            result[weapon] = result[weapon] or {}
            for name, isFav in pairs(favs) do
                local cosmetic = CosmeticLibrary.Cosmetics[name]
                if cosmetic and (cosmetic.Type == "Wrap" or cosmetic.Type == "Wrapping" or name:lower():find("wrap")) then result[weapon][name] = isFav end
            end
        end
        return result
    end
    return data
end

local originalGetWeaponDataWrap = DataController.GetWeaponData
DataController.GetWeaponData = function(self, weaponName)
    local data = originalGetWeaponDataWrap(self, weaponName)
    if not data then return nil end
    local merged = {}
    for key, value in pairs(data) do merged[key] = value end
    merged.Name = weaponName
    if equipped[weaponName] then
        for cosmeticType, cosmeticData in pairs(equipped[weaponName]) do
            if cosmeticType == "Wrap" or cosmeticType == "Wrapping" then merged[cosmeticType] = cosmeticData end
        end
    end
    return merged
end

if hookmetamethod then
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local dataRemotes = remotes and remotes:FindFirstChild("Data")
    local equipRemote = dataRemotes and dataRemotes:FindFirstChild("EquipCosmetic")
    local favoriteRemote = dataRemotes and dataRemotes:FindFirstChild("FavoriteCosmetic")

    if equipRemote then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() ~= "FireServer" then return oldNamecall(self, ...) end
            local args = {...}
            if self == equipRemote then
                local weaponName, cosmeticType, cosmeticName, options = args[1], args[2], args[3], args[4] or {}
                if cosmeticType ~= "Wrap" and cosmeticType ~= "Wrapping" then return oldNamecall(self, ...) end
                if cosmeticName and cosmeticName ~= "None" and cosmeticName ~= "" then
                    local inventory = DataController:Get("CosmeticInventory")
                    if inventory and rawget(inventory, cosmeticName) then return oldNamecall(self, ...) end
                end
                equipped[weaponName] = equipped[weaponName] or {}
                if not cosmeticName or cosmeticName == "None" or cosmeticName == "" then
                    equipped[weaponName][cosmeticType] = nil
                    if not next(equipped[weaponName]) then equipped[weaponName] = nil end
                else
                    local cloned = cloneCosmetic(cosmeticName, cosmeticType, {inverted = options.IsInverted, favoritesOnly = options.OnlyUseFavorites})
                    if cloned then equipped[weaponName][cosmeticType] = cloned end
                end
                task.defer(function()
                    pcall(function() DataController.CurrentData:Replicate("WeaponInventory") end)
                    task.wait(0.2)
                    saveConfig()
                end)
                return
            end
            if self == favoriteRemote then
                local cosmetic = CosmeticLibrary.Cosmetics[args[2]]
                if cosmetic and (cosmetic.Type == "Wrap" or cosmetic.Type == "Wrapping" or args[2]:lower():find("wrap")) then
                    favorites[args[1]] = favorites[args[1]] or {}
                    favorites[args[1]][args[2]] = args[3] or nil
                    saveConfig()
                    task.spawn(function() pcall(function() DataController.CurrentData:Replicate("FavoritedCosmetics") end) end)
                end
                return
            end
            return oldNamecall(self, ...)
        end)
    end
end

if ClientItem and ClientItem._CreateViewModel then
    local originalCreateViewModelWrap = ClientItem._CreateViewModel
    ClientItem._CreateViewModel = function(self, viewmodelRef)
        local weaponName = self.Name
        local weaponPlayer = self.ClientFighter and self.ClientFighter.Player
        constructingWeapon = (weaponPlayer == player) and weaponName or nil
        if eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Wrap and viewmodelRef then
            local dataKey, wrapKey, nameKey = self:ToEnum("Data"), self:ToEnum("Wrap"), self:ToEnum("Name")
            if viewmodelRef[dataKey] then
                viewmodelRef[dataKey][wrapKey] = eqOf(weaponPlayer)[weaponName].Wrap
                viewmodelRef[dataKey][nameKey] = eqOf(weaponPlayer)[weaponName].Wrap.Name
            elseif viewmodelRef.Data then
                viewmodelRef.Data.Wrap = eqOf(weaponPlayer)[weaponName].Wrap
                viewmodelRef.Data.Name = eqOf(weaponPlayer)[weaponName].Wrap.Name
            end
        end
        local result = originalCreateViewModelWrap(self, viewmodelRef)
        constructingWeapon = nil
        return result
    end
end

if viewModelModule then
    local ClientViewModel = require(viewModelModule)
    if ClientViewModel.GetWrap then
        local originalGetWrapFunc = ClientViewModel.GetWrap
        ClientViewModel.GetWrap = function(self)
            local weaponName = self.ClientItem and self.ClientItem.Name
            local weaponPlayer = self.ClientItem and self.ClientItem.ClientFighter and self.ClientItem.ClientFighter.Player
            if weaponName and eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Wrap then
                return eqOf(weaponPlayer)[weaponName].Wrap
            end
            return originalGetWrapFunc(self)
        end
    end
    local originalNewWrap = ClientViewModel.new
    ClientViewModel.new = function(replicatedData, clientItem)
        local weaponPlayer = clientItem.ClientFighter and clientItem.ClientFighter.Player
        local weaponName = constructingWeapon or clientItem.Name
        if eqOf(weaponPlayer)[weaponName] then
            local ReplicatedClass = require(ReplicatedStorage.Modules.ReplicatedClass)
            local dataKey = ReplicatedClass:ToEnum("Data")
            replicatedData[dataKey] = replicatedData[dataKey] or {}
            local cosmetics = eqOf(weaponPlayer)[weaponName]
            if cosmetics.Wrap then replicatedData[dataKey][ReplicatedClass:ToEnum("Wrap")] = cosmetics.Wrap end
        end
        local result = originalNewWrap(replicatedData, clientItem)
        if eqOf(weaponPlayer)[weaponName] and eqOf(weaponPlayer)[weaponName].Wrap and result._UpdateWrap then
            result:_UpdateWrap()
            task.delay(0.1, function() if not result._destroyed then result:_UpdateWrap() end end)
        end
        return result
    end
end

-- ==================== FINAL ====================
pcall(function()
    local ViewProfile = require(player.PlayerScripts.Modules.Pages.ViewProfile)
    if ViewProfile and ViewProfile.Fetch then
        local originalFetch = ViewProfile.Fetch
        ViewProfile.Fetch = function(self, targetPlayer)
            viewingProfile = targetPlayer
            return originalFetch(self, targetPlayer)
        end
    end
end)

loadConfig()
	end

	-- the hooks above can't be undone, so the flag lives in genv (keyed by the server's JobId) and survives a shyware reload
	local unlockAll = addModule("Utility", "Unlock All", "One-time use: unlocks skins, charms, dances and wraps", function(m)
		task.defer(function() m:Set(false) end) -- button behaviour: always flips back off
		if genv.shywareUnlockDone == game.JobId then
			notify("Unlock All", "Already used. It only works once per server, rejoin to run it again.", 4)
			return
		end
		genv.shywareUnlockDone = game.JobId
		local ok, err = pcall(runUnlockAll)
		notify("Unlock All", ok and "Unlocked: skins, charms, dances, wraps." or ("Failed: " .. tostring(err)), 4)
	end, function() end)
	unlockAll.NoDot = true -- button, not a toggle: no status dot

	---------- Utility: Device Spoof (tells the game your input device is something else)
	local function realDevice()
		if UIS.KeyboardEnabled then return "MouseKeyboard" end
		if UIS.TouchEnabled then return "Touch" end
		if UIS.GamepadEnabled then return "Gamepad" end
		return "MouseKeyboard"
	end
	local function sendDevice(...)
		local node = ReplicatedStorage
		for _, n in ipairs(RIVALS.SetControls) do node = node and node:WaitForChild(n, 5) end
		if not node then notify("Device Spoof", "SetControls remote not found.", 3.5) return false end
		for i, device in ipairs({ ... }) do
			if i > 1 then task.wait(0.3) end
			pcall(function() node:FireServer(device) end)
		end
		return true
	end
	local spoof = addModule("Utility", "Device Spoof", "Reports a different input device to the game", function(m)
		sendDevice(realDevice(), m.Values.Device)
	end, function()
		task.spawn(sendDevice, realDevice())
	end)
	spoof:Mode("Device", { "MouseKeyboard", "Touch", "Gamepad" }, "Touch", function(v)
		task.spawn(sendDevice, realDevice(), v)
	end)

	---------- Utility: Level & Streak (client side only, nothing is sent to the server)
	-- [LocalPlayer attributes "Level" / "StatisticDuelsWinStreak" and PlayerDataController data keys
	--  "Level" / "StatisticDuelsWinStreak" / "StatisticDuelsWinStreakHighest" | live Rivals build, read in-game
	--  2026-11-23 | confirmed present]. The game's HUD listens to the attributes; the menu reads the data table.
	local LS = { Level = "Level", Streak = "StatisticDuelsWinStreak", Best = "StatisticDuelsWinStreakHighest", XP = "XP" }
	-- [why the profile showed stale values | read from the live Rivals client 2026-11-25: the career page (Equipment.Interface.Right.Level) redraws from
	--  PlayerDataController:Get("Level") only on GetDataChangedSignal("Level") / page open, and ReplicatedClass:Replicate(key) is what fires that signal
	--  (ReplicateToClient is nil on the client, so nothing is sent to the server) | confirmed live: Replicate("Level") fired the listener with 9, "Level"]
	-- [the career bar prints "MAX" instead of the level when GetXPRequiredToLevelUp(shown level) <= XP | same page, same read | confirmed in the module source;
	--  required XP for level 1..999 read live: 50 at level 1-9, 1013 at 100, 4609 at 999]
	local lsSaved = { attr = {}, data = {} } -- key -> { original value }
	local lsOurs = { attr = {}, data = {} }  -- key -> last value we wrote (to tell it from a server update)
	local function lsData()
		local ok, DC = pcall(function() return require(LP.PlayerScripts.Controllers.PlayerDataController) end)
		local cd = ok and type(DC) == "table" and DC.CurrentData
		if not cd or type(cd.Data) ~= "table" then return nil end
		return cd.Data, cd, DC
	end
	local lsLoot
	local function lsXPNeeded(level)
		if lsLoot == nil then
			local ok, LL = pcall(function() return require(ReplicatedStorage.Modules.LootLibrary) end)
			lsLoot = (ok and type(LL) == "table") and LL or false
		end
		if not lsLoot then return nil end
		local ok, n = pcall(function() return lsLoot:GetXPRequiredToLevelUp(level) end)
		return (ok and type(n) == "number") and n or nil
	end
	-- true when the value was written
	local function lsPut(kind, key, cur, v, write)
		if v == nil or cur == v then return false end
		if lsSaved[kind][key] == nil or cur ~= lsOurs[kind][key] then lsSaved[kind][key] = { cur } end
		lsOurs[kind][key] = v
		write(v)
		return true
	end
	-- wakes the game's own listeners (profile page, stats) for the keys we changed
	local function lsNotify(cd, DC, keys)
		if #keys == 0 then return end
		for _, key in ipairs(keys) do pcall(cd.Replicate, cd, key) end
		pcall(function() DC.StatisticsUpdated:Fire() end)
	end
	local function lsApply(m)
		local level, streak = tonumber(m.Values.Level), tonumber(m.Values.Streak)
		local data, cd, DC = lsData()
		local changed = {}
		for _, p in ipairs({ { LS.Level, level }, { LS.Streak, streak } }) do
			local key, v = p[1], p[2]
			lsPut("attr", key, LP:GetAttribute(key), v, function(x) LP:SetAttribute(key, x) end)
			if data and lsPut("data", key, data[key], v, function(x) data[key] = x end) then table.insert(changed, key) end
		end
		if data and streak then
			local box = lsSaved.data[LS.Best]
			local trueBest = box and box[1] or data[LS.Best] or 0
			if lsPut("data", LS.Best, data[LS.Best], math.max(trueBest, streak), function(x) data[LS.Best] = x end) then table.insert(changed, LS.Best) end
		end
		if data and level then
			-- the real XP is kept unless it would make the career bar read MAX / "Level up now!" at the shown level
			local need = lsXPNeeded(level)
			local box = lsSaved.data[LS.XP]
			local realXP = box and box[1] or data[LS.XP]
			if need and type(realXP) == "number" then
				local want = math.min(realXP, math.max(need - 1, 0))
				if lsPut("data", LS.XP, data[LS.XP], want, function(x) data[LS.XP] = x end) then table.insert(changed, LS.XP) end
			end
		end
		if cd then lsNotify(cd, DC, changed) end
	end
	local function lsRestore()
		local data, cd, DC = lsData()
		for key, box in pairs(lsSaved.attr) do pcall(LP.SetAttribute, LP, key, box[1]) end
		local changed = {}
		if data then
			for key, box in pairs(lsSaved.data) do
				data[key] = box[1]
				table.insert(changed, key)
			end
		end
		for _, t in pairs({ lsSaved.attr, lsSaved.data, lsOurs.attr, lsOurs.data }) do table.clear(t) end
		if cd then lsNotify(cd, DC, changed) end
	end
	local function lsDigits(v) return (tostring(v):gsub("%D", ""):sub(1, 5)) end
	local levelStreak = addModule("Utility", "Level & Streak", "Client-side only: shows a custom level and win streak", function(m)
		lsApply(m)
		-- if the server pushes a real value, put ours back straight away
		for _, key in ipairs({ LS.Level, LS.Streak }) do
			m:Conn(LP:GetAttributeChangedSignal(key), function() lsApply(m) end)
		end
		-- the game's own data signals fire on a server push too (they are also what refreshes the profile page)
		local _, cd = lsData()
		if cd then
			for _, key in ipairs({ LS.Level, LS.Streak, LS.XP }) do
				local okSig, sig = pcall(function() return cd:GetDataChangedSignal(key) end)
				if okSig and sig then
					local okC, c = pcall(function()
						return sig:Connect(function() if m.Enabled then task.defer(lsApply, m) end end)
					end)
					if okC and c then
						table.insert(m.Conns, { Disconnect = function() pcall(function() c:Disconnect() end) end })
					end
				end
			end
		end
		while m.Enabled do -- safety net in case the data object is replaced (rejoin to lobby): re-checked once a second
			task.wait(1)
			if m.Enabled then lsApply(m) end
		end
	end, lsRestore)
	levelStreak:Text("Level", "100", "level to show", function(_, m) lsApply(m) end, lsDigits)
	levelStreak:Text("Streak", "25", "win streak to show", function(_, m) lsApply(m) end, lsDigits)

	---------- Utility: RankedSpoof (the Ranked requirements read as met, only on your screen)
	-- [PlayerDataUtility:IsRankedUnlocked(PlayerDataController, LP) returns (unlocked, { Level, Wins, Tasks, AccountAge, Authentication, Attestation, AgeCheck,
	--  Robux = { have, need } }); SeasonController:IsRankedUnlocked, Pages.Ranked.Locked (the bars), Pages.Matchmaking and Pages.ViewProfile all go through it | live
	--  Rivals build, decompiled 2026-11-25 | confirmed in the source; the first three entries are the ones always required, Robux 1000 skips the other four]
	-- [UNVERIFIED: whether the server lets you queue Ranked without the real requirements. This only changes what your client computes and draws.]
	-- no locals here on purpose: the main chunk is at Lua's 200 local limit, the state lives on the module table
	addModule("Utility", "RankedSpoof", "Shows every Ranked requirement as met (only on your screen)", function(m)
		local ok, mod = pcall(function() return require(ReplicatedStorage.Modules.PlayerDataUtility) end)
		if not (ok and type(mod) == "table" and type(mod.IsRankedUnlocked) == "function") then
			notify("RankedSpoof", "Ranked code not found, join the game fully and try again.", 3.5)
			task.defer(function() m:Set(false) end)
			return
		end
		local original = mod.IsRankedUnlocked
		m.Util, m.Original = mod, original
		m.Ours = function(self, ...)
			local okCall, _, req = pcall(original, self, ...)
			if okCall and type(req) == "table" then
				for _, pair in pairs(req) do
					if type(pair) == "table" and type(pair[2]) == "number" then pair[1] = pair[2] end
				end
				return true, req
			end
			return true, {}
		end
		mod.IsRankedUnlocked = m.Ours
		notify("RankedSpoof", "On. Reopen the Ranked page to see it.", 3)
	end, function(m)
		if m.Util and m.Util.IsRankedUnlocked == m.Ours then m.Util.IsRankedUnlocked = m.Original end
		m.Util, m.Original, m.Ours = nil, nil, nil
	end)
end

---------------------------------------------------------------- ClickGUI (category columns)
local PW, PH, GAP, HEADER, ROW = 230, 420, 16, 54, 40
local totalW = #Categories * PW + (#Categories - 1) * GAP

local function viewportScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	return math.clamp(math.min(vp.X / (totalW + 40), vp.Y / (PH + 110)), 0.4, 1)
end

local holder = create("Frame", { Name = "ClickGUI", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(totalW, PH + 56), BackgroundTransparency = 1, Visible = false, Parent = gui })
Shy.Holder = holder
local hScale = create("UIScale", { Scale = viewportScale(), Parent = holder })

-- watermark under the columns
local wm = create("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, PH + 14), Size = UDim2.fromOffset(320, 58), BackgroundTransparency = 1, GroupTransparency = 1, Parent = holder })
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 2), Size = UDim2.new(1, 0, 0, 22), FontFace = FONT_B, TextSize = 20, Text = "shyware", TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, ZIndex = 1, Parent = wm }) -- shadow
shine(create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), FontFace = FONT_B, TextSize = 20, Text = "shyware", TextColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = wm }), 0.3)
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 25), Size = UDim2.new(1, 0, 0, 16), FontFace = FONT_M, TextSize = 11, Text = "developed by kbaudasher", TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, ZIndex = 1, Parent = wm }) -- shadow
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 16), FontFace = FONT_M, TextSize = 11, Text = "developed by kbaudasher", TextColor3 = T.Sub, ZIndex = 2, Parent = wm })
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 41), Size = UDim2.new(1, 0, 0, 16), FontFace = FONT_M, TextSize = 11, Text = "open sourced by tellexi", TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5, ZIndex = 1, Parent = wm }) -- shadow
create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 16), FontFace = FONT_M, TextSize = 11, Text = "open sourced by tellexi", TextColor3 = T.Sub, ZIndex = 2, Parent = wm })

-- a visible Modal button frees the mouse (even in first person) while the menu is open
create("TextButton", { Name = "MouseUnlock", Modal = true, BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(1, 1), Parent = holder })

local panels = {}
local DIM = Color3.fromRGB(118, 118, 130)

local function slideValueText(s, v)
	if s.Step < 1 then
		local str = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
		return str
	end
	return tostring(math.floor(v + 0.5))
end

local function makePanel(i, cat)
	local base = UDim2.fromOffset((i - 1) * (PW + GAP), 0)
	local outer = create("Frame", { Position = base, Size = UDim2.fromOffset(PW, PH), BackgroundTransparency = 1, Parent = holder }, { corner(12) })
	local ost = create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 1, Parent = outer })
	shine(ost, i * 0.15)
	local grp = create("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Parent = outer }, { corner(12) })
	-- column background: same dark gradient as the HUD buttons (own frame, so the gradient doesn't tint the contents)
	create("Frame", { Name = "Bg", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.03, BorderSizePixel = 0, ZIndex = 0, Parent = grp }, {
		corner(12),
		create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(40, 40, 48), Color3.fromRGB(13, 13, 16)) }),
	})

	local header = create("Frame", { Size = UDim2.new(1, 0, 0, HEADER), BackgroundColor3 = Color3.fromRGB(6, 6, 8), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = grp })
	local hc = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = header },
		{ create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }) })
	local ico = create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 22), FontFace = ICON_FONT, TextSize = 21, Text = cat.Icon, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = 1, Parent = hc })
	shine(ico, i * 0.15)
	create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, FontFace = FONT_M, TextSize = 19, Text = cat.Name, TextColor3 = T.Text, LayoutOrder = 2, Parent = hc })

	local list = create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = T.SilverDim, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = grp,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }),
	})

	local panel = { Outer = outer, Stroke = ost, Group = grp, List = list, Base = base, Index = i }
	panels[cat.Name] = panel

	-- drag the column by its header
	local dragging, startIn, startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startIn, startPos = true, input.Position, outer.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					panel.Base = outer.Position
				end
			end)
		end
	end)
	conn(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = (input.Position - startIn) / hScale.Scale
			outer.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
		end
	end)
	return panel
end

-- one row (module or setting): centered name, status dot, expandable settings area
local function makeRow(parent, order, text)
	local cont = create("Frame", { Size = UDim2.new(1, 0, 0, ROW), BackgroundColor3 = Color3.fromRGB(24, 24, 29), ClipsDescendants = true, LayoutOrder = order, Parent = parent }, { corner(8) })
	local btn = create("TextButton", { Size = UDim2.new(1, 0, 0, ROW), BackgroundTransparency = 1, Text = "", Parent = cont })
	local name = create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -40, 0, ROW), Position = UDim2.fromOffset(20, 0), FontFace = FONT_M, TextSize = 16, Text = text, TextColor3 = DIM, Parent = cont })
	local nameGrad = shine(name, "y")
	nameGrad.Enabled = false
	local dot = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, ROW / 2), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.fromRGB(70, 70, 80), Parent = cont }, { corner(3) })
	local settings = create("Frame", { Position = UDim2.fromOffset(0, ROW), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = cont }, {
		create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }),
	})
	btn.MouseEnter:Connect(function() tween(cont, 0.18, { BackgroundColor3 = Color3.fromRGB(32, 32, 38) }) end)
	btn.MouseLeave:Connect(function() tween(cont, 0.18, { BackgroundColor3 = Color3.fromRGB(24, 24, 29) }) end)

	local row = { Cont = cont, Btn = btn, Name = name, Dot = dot, Settings = settings, Expanded = false }
	function row.SetOn(on)
		nameGrad.Enabled = on
		tween(name, 0.25, { TextColor3 = on and Color3.new(1, 1, 1) or DIM })
		tween(dot, 0.25, { BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(70, 70, 80), Size = on and UDim2.fromOffset(6, 6) or UDim2.fromOffset(5, 5) })
	end
	function row.Resize(instant)
		local h = ROW
		if row.Expanded then h = ROW + settings.AbsoluteSize.Y / math.max(hScale.Scale, 0.01) end
		if instant then cont.Size = UDim2.new(1, 0, 0, h) else tween(cont, 0.35, { Size = UDim2.new(1, 0, 0, h) }) end
	end
	function row.Toggle()
		if #settings:GetChildren() <= 2 then return end
		row.Expanded = not row.Expanded
		row.Resize()
	end
	settings:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if row.Expanded then row.Resize(true) end end)

	-- right-click (PC) or hold (mobile) opens settings; plain click/tap fires OnClick
	local suppress = false
	btn.MouseButton2Click:Connect(row.Toggle)
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			local held = true
			local startPos = input.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End or (input.Position - startPos).Magnitude > 10 then held = false end
			end)
			task.delay(0.45, function()
				if held then suppress = true row.Toggle() end
			end)
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if suppress then suppress = false return end
		if row.OnClick then row.OnClick() end
	end)
	return row
end

-- setting widgets
local function sliderWidget(parent, order, s, get, set)
	local f = create("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0.6, 0, 0, 16), FontFace = FONT_M, TextSize = 12, Text = s.Name .. ":", TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
	local val = create("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 0, 16), FontFace = FONT_M, TextSize = 12, Text = "", TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	local track = create("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(42, 42, 50), BorderSizePixel = 0, Parent = f }, { corner(2) })
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track }, { corner(2) })
	shine(fill, 0.2)
	local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track }, { corner(5) })
	local hit = create("TextButton", { Position = UDim2.fromOffset(-4, 14), Size = UDim2.new(1, 8, 0, 20), BackgroundTransparency = 1, Text = "", Parent = f })
	local function render(v, animate)
		local a = (v - s.Min) / (s.Max - s.Min)
		val.Text = slideValueText(s, v)
		if animate then
			tween(fill, 0.12, { Size = UDim2.fromScale(a, 1) })
			tween(knob, 0.12, { Position = UDim2.fromScale(a, 0.5) })
		else
			fill.Size = UDim2.fromScale(a, 1)
			knob.Position = UDim2.fromScale(a, 0.5)
		end
	end
	render(get())
	local dragging = false
	local function update(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local v = s.Min + math.floor((s.Max - s.Min) * a / s.Step + 0.5) * s.Step
		v = math.clamp(v, s.Min, s.Max)
		if v ~= get() then set(v) end
		render(v, true)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tween(knob, 0.15, { Size = UDim2.fromOffset(13, 13) })
			update(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					tween(knob, 0.15, { Size = UDim2.fromOffset(10, 10) })
				end
			end)
		end
	end)
	conn(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input.Position.X)
		end
	end)
	return function() if not dragging then render(get(), true) end end
end

local function modeWidget(parent, order, s, get, set)
	local f = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = parent },
		{ create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), FontFace = FONT_M, TextSize = 12, Text = s.Name .. ":", TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = f })
	local box = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(15, 15, 19), LayoutOrder = 2, Parent = f }, {
		corner(6),
		create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }),
		create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local opts = {}
	local function render()
		for o, b in pairs(opts) do
			local on = get() == o
			b.Grad.Enabled = on
			tween(b.Btn, 0.2, { TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(80, 80, 92) })
		end
	end
	for idx, o in ipairs(s.Options) do
		local b = create("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, FontFace = FONT_M, TextSize = 12, Text = o, TextColor3 = Color3.fromRGB(80, 80, 92), LayoutOrder = idx, Parent = box })
		local g = shine(b, "y")
		opts[o] = { Btn = b, Grad = g }
		b.MouseButton1Click:Connect(function() set(o) render() end)
	end
	render()
	return render
end

-- text box setting: "Name:" label + a dark field with a silver focus border
local function textWidget(parent, order, s, get, set)
	local f = create("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), FontFace = FONT_M, TextSize = 12, Text = s.Name .. ":", TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
	local field = create("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(15, 15, 19), Parent = f }, { corner(6) })
	local st = create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 1, Thickness = 1, Parent = field })
	shine(st, 0.1)
	local box = create("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -18, 1, 0),
		FontFace = FONT_M, TextSize = 12, Text = get(), PlaceholderText = s.Placeholder or "", PlaceholderColor3 = Color3.fromRGB(85, 85, 96),
		TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, Parent = field,
	})
	box.Focused:Connect(function() tween(st, 0.2, { Transparency = 0.25 }) end)
	box.FocusLost:Connect(function()
		tween(st, 0.2, { Transparency = 1 })
		set(box.Text)
		box.Text = get() -- shows the cleaned-up value (e.g. digits only for IDs)
	end)
	return function() if not box:IsFocused() then box.Text = get() end end
end

local function boolWidget(parent, order, s, get, set)
	local b = create("TextButton", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "", LayoutOrder = order, Parent = parent })
	local box = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = Color3.fromRGB(30, 30, 37), Parent = b }, { corner(4) })
	local mark = create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = ICON_FONT, TextSize = 14, Text = "check", TextColor3 = Color3.new(1, 1, 1), Parent = box })
	local mg = shine(mark, "y")
	create("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 1, 0), FontFace = FONT_M, TextSize = 12, Text = s.Name, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = b })
	local function render(pop)
		local on = get()
		mark.Text = on and "check" or "x"
		mg.Enabled = on
		mark.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(95, 95, 106)
		if pop then mark.TextSize = 8 tween(mark, 0.3, { TextSize = 14 }, Enum.EasingStyle.Back) end
	end
	render()
	b.MouseButton1Click:Connect(function() set(not get()) end) -- SetValue redraws it
	return function() render(true) end
end

---------------------------------------------------------------- quality of life modules
-- One function scope on purpose: the main chunk is at Luau's 200-local limit, so nothing here adds a top-level local.
-- Registered before the config block so saved values and enabled states apply to them like to every other module.
;(function()
	local TeleportService = svc("TeleportService")
	local HttpService = svc("HttpService")
	local StatsService = svc("Stats")

	local function myHum() return LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") end
	local function rootOf(char) return char and char:FindFirstChild("HumanoidRootPart") end
	local function isAlive(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end
	-- same rule as the combat block: in my match and not on my team
	-- [Player attributes TeamID / EnvironmentID | live Rivals build, probed 2026-11-24 | confirmed live]
	local function isEnemy(plr)
		if plr == LP then return false end
		local env = LP:GetAttribute("EnvironmentID")
		if env ~= nil and plr:GetAttribute("EnvironmentID") ~= env then return false end
		if LP.Team ~= nil and plr.Team == LP.Team then return false end
		local team = LP:GetAttribute("TeamID")
		if team ~= nil and plr:GetAttribute("TeamID") == team then return false end
		return true
	end
	local function typing() return UIS:GetFocusedTextBox() ~= nil end
	local function menuOpen() return Shy.IsMenuOpen ~= nil and Shy.IsMenuOpen() end
	local function moduleOn(name)
		for _, other in ipairs(Shy.Modules) do
			if other.Name == name then return other.Enabled end
		end
		return false
	end
	local function newScreenGui(name, order)
		local g = create("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order or 5 })
		local ok = pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
		if not ok or not g.Parent then g.Parent = LP:WaitForChild("PlayerGui") end
		return g
	end
	-- things a ray from the camera or the mouse must not hit: your own body and the first person viewmodels
	local function excluded()
		local list = {}
		if LP.Character then list[#list + 1] = LP.Character end
		local viewmodels = workspace:FindFirstChild("ViewModels")
		if viewmodels then list[#list + 1] = viewmodels end
		return list
	end

	-- the game's own shoot / move code requires modules, which fails on an executor-identity thread (live error:
	-- "Cannot require a non-RobloxScript module from a RobloxScript"), so those calls run at identity 2
	local function asGame(fn, ...)
		local old = getthreadidentity and getthreadidentity() or nil
		if setthreadidentity then pcall(setthreadidentity, 2) end
		local r = table.pack(pcall(fn, ...))
		if old and setthreadidentity then pcall(setthreadidentity, old) end
		return table.unpack(r, 1, r.n)
	end
	local fighterController
	local function localFighter()
		if not fighterController then
			local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.FighterController) end)
			if not ok or type(controller) ~= "table" then return nil end
			fighterController = controller
		end
		local ok, fighter = pcall(fighterController.GetFighter, fighterController, LP)
		return ok and fighter or nil
	end
	-- [FighterController:GetFighter(plr).Entity:Get("IsInvincible") | live Rivals match, 2026-11-24 | confirmed live: true on protected players]
	local function invincible(plr)
		if not fighterController then return false end
		local okF, fighter = pcall(fighterController.GetFighter, fighterController, plr)
		local entity = okF and type(fighter) == "table" and fighter.Entity or nil
		if type(entity) ~= "table" or type(entity.Get) ~= "function" then return false end
		local okG, value = pcall(entity.Get, entity, "IsInvincible")
		return okG and value ~= nil and value ~= false and value ~= 0
	end

	---------- Combat: Triggerbot
	-- Fires through the game's own auto-shoot input (MechanicsController:EquippedItemInput), the same call RageBot uses.
	-- [EquippedItemInput("StartShooting") then "FinishShooting" 0.03 s later, held for the Flamethrower | live Rivals build, read from
	--  the decompiled MechanicsController 2026-11-24 | confirmed live in RageBot: shots land when run at identity 2]
	local trigger = addModule("Combat", "Triggerbot", "Fires on its own while the crosshair is on an enemy", function(m)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local seenSince, lastShot, mech = nil, 0, nil
		local function release()
			if m.Holding then
				m.Holding = false
				if mech then asGame(mech.EquippedItemInput, mech, "FinishShooting") end
			end
		end
		m.Release = release
		m:Conn(RunService.RenderStepped, function()
			local cam = workspace.CurrentCamera
			local fighter = localFighter()
			local item = fighter and fighter.EquippedItem
			if not (cam and item and LP.Character) or menuOpen() or typing() or UIS:IsKeyDown(Enum.KeyCode.LeftAlt) then
				seenSince = nil
				release()
				return
			end
			params.FilterDescendantsInstances = excluded()
			local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * m.Values.Range, params)
			local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
			local plr = model and Players:GetPlayerFromCharacter(model)
			if not (plr and isEnemy(plr) and isAlive(plr)) or (m.Values["Skip Protected"] and invincible(plr)) or (Shy.NoKatanaOn and Shy.IsDeflecting(plr)) then
				seenSince = nil
				release()
				return
			end
			local now = os.clock()
			seenSince = seenSince or now
			if now - seenSince < m.Values.Delay / 1000 then return end
			if not mech then
				local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.MechanicsController) end)
				mech = ok and type(controller) == "table" and controller or nil
			end
			if not (mech and type(mech.EquippedItemInput) == "function") then return end
			if item.Name == "Flamethrower" then
				if not m.Holding then m.Holding = asGame(mech.EquippedItemInput, mech, "StartShooting") end
			elseif now - lastShot >= 1 / m.Values["Fire Rate"] then
				lastShot = now
				if asGame(mech.EquippedItemInput, mech, "StartShooting") then
					task.delay(0.03, asGame, mech.EquippedItemInput, mech, "FinishShooting")
				end
			end
		end)
	end, function(m)
		if m.Release then m.Release() end
	end)
	trigger:Slider("Range", 50, 1000, 500, 10) -- studs the crosshair ray reaches
	trigger:Slider("Delay", 0, 300, 60, 10) -- ms the crosshair must stay on the enemy before it fires
	trigger:Slider("Fire Rate", 1, 20, 10, 1)
	trigger:Bool("Skip Protected", true) -- never shoot an enemy under spawn protection

	---------- Movement: Bunny Hop, Click Teleport, Anti Void
	addModule("Movement", "Bunny Hop", "Hold Space to jump again the moment you land", function(m)
		m:Conn(RunService.RenderStepped, function()
			local hum = myHum()
			if hum and hum.Health > 0 and UIS:IsKeyDown(Enum.KeyCode.Space) and not typing() and not menuOpen()
				and hum.FloorMaterial ~= Enum.Material.Air then
				hum.Jump = true
			end
		end)
	end, function() end)

	addModule("Movement", "Click Teleport", "Hold Ctrl and click to teleport to the point you clicked", function(m)
		m:Conn(UIS.InputBegan, function(input, processed)
			if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			if not (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then return end
			local cam, root = workspace.CurrentCamera, rootOf(LP.Character)
			if not (cam and root) then return end
			local at = UIS:GetMouseLocation()
			local ray = cam:ViewportPointToRay(at.X, at.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = excluded()
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
			if not hit then return end
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0)) * (root.CFrame - root.CFrame.Position)
		end)
	end, function() end)

	local antiVoid = addModule("Movement", "Anti Void", "Puts you back on solid ground if you fall out of the map", function(m)
		local last
		m:Conn(RunService.Heartbeat, function()
			local hum, root = myHum(), rootOf(LP.Character)
			if not (hum and root and hum.Health > 0) then last = nil return end
			if hum.FloorMaterial ~= Enum.Material.Air then last = root.CFrame return end
			-- RageBot, Follow and Fly move the body on purpose, so a "fall" then is not a void
			if moduleOn("RageBot") or moduleOn("KnifeRage") or moduleOn("Follow") or moduleOn("Fly") then return end
			if last and root.Position.Y < last.Position.Y - m.Values.Drop then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = last
			end
		end)
	end, function() end)
	antiVoid:Slider("Drop", 60, 500, 150, 10) -- studs below your last solid ground that count as falling out of the map

	---------- Visual: Crosshair, Stats HUD, Zoom, No Camera Shake
	local CROSSHAIR_COLORS = {
		White = Color3.fromRGB(255, 255, 255), Red = Color3.fromRGB(255, 70, 70), Green = Color3.fromRGB(80, 255, 120),
		Cyan = Color3.fromRGB(80, 220, 255), Pink = Color3.fromRGB(255, 120, 200),
	}
	local crosshair = addModule("Visual", "Crosshair", "Draws your own crosshair in the middle of the screen", function(m)
		local gui = newScreenGui("shywareCrosshair", 8)
		local pieces = {}
		function m.Rebuild()
			for _, p in ipairs(pieces) do p:Destroy() end
			table.clear(pieces)
			local size, gap, thick = m.Values.Size, m.Values.Gap, m.Values.Thickness
			local color = CROSSHAIR_COLORS[m.Values.Color] or CROSSHAIR_COLORS.White
			local function bar(w, h, x, y)
				pieces[#pieces + 1] = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(w, h),
					BackgroundColor3 = color, BorderSizePixel = 0, Parent = gui,
				}, { create("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.3 }) })
			end
			bar(thick, size, 0, -(gap + size / 2))
			bar(thick, size, 0, gap + size / 2)
			bar(size, thick, -(gap + size / 2), 0)
			bar(size, thick, gap + size / 2, 0)
			if m.Values.Dot then bar(thick + 1, thick + 1, 0, 0) end
		end
		m.Gui = gui
		m.Rebuild()
	end, function(m)
		if m.Gui then m.Gui:Destroy() m.Gui = nil end
		m.Rebuild = nil
	end)
	local function rebuildCrosshair(_, m) if m.Rebuild then m.Rebuild() end end
	crosshair:Slider("Size", 2, 30, 8, 1, rebuildCrosshair)
	crosshair:Slider("Gap", 0, 20, 4, 1, rebuildCrosshair)
	crosshair:Slider("Thickness", 1, 6, 2, 1, rebuildCrosshair)
	crosshair:Bool("Dot", true, rebuildCrosshair)
	crosshair:Mode("Color", { "White", "Red", "Green", "Cyan", "Pink" }, "White", rebuildCrosshair)

	local STATS_ANCHORS = {
		TopLeft = { Vector2.new(0, 0), UDim2.fromOffset(10, 10) },
		TopRight = { Vector2.new(1, 0), UDim2.new(1, -10, 0, 10) },
		BottomLeft = { Vector2.new(0, 1), UDim2.new(0, 10, 1, -10) },
		BottomRight = { Vector2.new(1, 1), UDim2.new(1, -10, 1, -10) },
	}
	-- [Fighter.Data.NumSpectators, a number | live Rivals match, 2026-11-24 | confirmed, read as 0]
	local statsHud = addModule("Visual", "Stats HUD", "Small FPS, ping and spectator counter", function(m)
		local gui = newScreenGui("shywareStats", 7)
		local label = create("TextLabel", {
			BackgroundColor3 = Color3.fromRGB(14, 14, 18), BackgroundTransparency = 0.3, BorderSizePixel = 0, TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.Code, TextSize = 14, AutomaticSize = Enum.AutomaticSize.XY, Text = "...", Parent = gui,
		}, {
			create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }),
			create("UICorner", { CornerRadius = UDim.new(0, 5) }),
		})
		function m.Place()
			local anchor = STATS_ANCHORS[m.Values.Position] or STATS_ANCHORS.TopLeft
			label.AnchorPoint, label.Position = anchor[1], anchor[2]
		end
		m.Gui = gui
		m.Place()
		local fps, acc = 60, 0
		m:Conn(RunService.RenderStepped, function(dt)
			fps = fps + (1 / math.max(dt, 1e-3) - fps) * math.min(1, dt * 4)
			acc += dt
			if acc < 0.25 then return end
			acc = 0
			local okP, ping = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
			local fighter = localFighter()
			local spectators = fighter and fighter.Data and fighter.Data.NumSpectators
			label.Text = string.format("FPS %d  |  Ping %s  |  Spectators %s", math.floor(fps + 0.5),
				okP and string.format("%d ms", math.floor(ping + 0.5)) or "?", type(spectators) == "number" and tostring(spectators) or "?")
		end)
	end, function(m)
		if m.Gui then m.Gui:Destroy() m.Gui = nil end
		m.Place = nil
	end)
	statsHud:Mode("Position", { "TopLeft", "TopRight", "BottomLeft", "BottomRight" }, "TopLeft", function(_, m) if m.Place then m.Place() end end)

	local zoom = addModule("Visual", "Zoom", "Hold a key to zoom the camera in", function(m)
		local current
		m:Conn(RunService.RenderStepped, function(dt)
			local cam = workspace.CurrentCamera
			local key = Enum.KeyCode[m.Values.Key]
			if not (cam and key) then return end
			if UIS:IsKeyDown(key) and not typing() and not menuOpen() then
				current = current or cam.FieldOfView
				current += (m.Values.FOV - current) * math.min(1, dt * 14)
				cam.FieldOfView = current
			else
				current = nil
			end
		end)
	end, function() end)
	zoom:Mode("Key", { "C", "Z", "X", "V", "B", "Q" }, "C")
	zoom:Slider("FOV", 10, 70, 30, 1)

	-- [CameraController._shake_enabled, a boolean | live Rivals match, key list read 2026-11-24 | the field is confirmed to exist;
	--  that false stops the shake is assumed from its name, so the module says nothing if the field is missing]
	addModule("Visual", "No Camera Shake", "Stops the game's camera shake", function(m)
		local ok, controller = pcall(function() return require(LP.PlayerScripts.Controllers.CameraController) end)
		if not (ok and type(controller) == "table" and type(controller._shake_enabled) == "boolean") then
			notify("No Camera Shake", "Camera shake switch not found in this build.", 3)
			return
		end
		m.Controller, m.Saved = controller, controller._shake_enabled
		m:Conn(RunService.RenderStepped, function() controller._shake_enabled = false end)
	end, function(m)
		if m.Controller and m.Saved ~= nil then m.Controller._shake_enabled = m.Saved end
		m.Controller, m.Saved = nil, nil
	end)

	---------- World: Time Lock, Gravity
	local timeLock = addModule("World", "Time Lock", "Holds the time of day", function(m)
		m.Saved = Lighting.ClockTime
		m:Conn(RunService.RenderStepped, function()
			if Lighting.ClockTime ~= m.Values.Hour then Lighting.ClockTime = m.Values.Hour end
		end)
	end, function(m)
		if m.Saved then Lighting.ClockTime = m.Saved end
		m.Saved = nil
	end)
	timeLock:Slider("Hour", 0, 24, 12, 0.5)

	local gravity = addModule("World", "Gravity", "Changes how hard you fall (only your own physics)", function(m)
		m.Saved = workspace.Gravity
		m:Conn(RunService.RenderStepped, function()
			if workspace.Gravity ~= m.Values.Gravity then workspace.Gravity = m.Values.Gravity end
		end)
	end, function(m)
		if m.Saved then workspace.Gravity = m.Saved end
		m.Saved = nil
	end)
	gravity:Slider("Gravity", 20, 300, 120, 5) -- the game runs at 196.2

	---------- Utility: Auto Rejoin, Rejoin, Server Hop, Join Notifier, Spectator Alert, Copy Server ID
	addModule("Utility", "Auto Rejoin", "Rejoins on its own when you get disconnected", function(m)
		m:Conn(GuiService.ErrorMessageChanged, function(message)
			if message == "" then return end
			notify("Auto Rejoin", "Disconnected, rejoining...", 4)
			task.wait(2)
			pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
		end)
	end, function() end)

	local rejoin = addModule("Utility", "Rejoin", "Rejoins this server", function(m)
		task.defer(function() m:Set(false) end) -- button behaviour: always flips back off
		notify("Rejoin", "Rejoining...", 3)
		pcall(function()
			if #Players:GetPlayers() <= 1 then
				TeleportService:Teleport(game.PlaceId, LP)
			else
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
			end
		end)
	end, function() end)
	rejoin.NoDot = true

	local hop = addModule("Utility", "Server Hop", "Joins another public server of this game", function(m)
		task.defer(function() m:Set(false) end)
		task.spawn(function()
			notify("Server Hop", "Looking for a server...", 3)
			local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
			local okGet, body = pcall(function() return game:HttpGet(url) end)
			local okDec, data = false, nil
			if okGet then okDec, data = pcall(function() return HttpService:JSONDecode(body) end) end
			if not (okDec and type(data) == "table" and type(data.data) == "table") then
				notify("Server Hop", "Could not read the server list.", 4)
				return
			end
			local options = {}
			for _, s in ipairs(data.data) do
				if s.id ~= game.JobId and type(s.playing) == "number" and type(s.maxPlayers) == "number" and s.playing >= 1 and s.playing < s.maxPlayers - 1 then
					options[#options + 1] = s
				end
			end
			if #options == 0 then
				notify("Server Hop", "No other server with free room found.", 4)
				return
			end
			local prefer = m.Values.Prefer
			if prefer == "Fuller" then
				table.sort(options, function(a, b) return a.playing > b.playing end)
			elseif prefer == "Emptier" then
				table.sort(options, function(a, b) return a.playing < b.playing end)
			else
				for i = #options, 2, -1 do
					local j = math.random(i)
					options[i], options[j] = options[j], options[i]
				end
			end
			notify("Server Hop", string.format("Joining a server with %d players.", options[1].playing), 3)
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, options[1].id, LP) end)
		end)
	end, function() end)
	hop.NoDot = true
	hop:Mode("Prefer", { "Fuller", "Emptier", "Random" }, "Fuller")

	local joinNotifier = addModule("Utility", "Join Notifier", "Tells you when players join or leave", function(m)
		m:Conn(Players.PlayerAdded, function(plr) notify("Join Notifier", plr.Name .. " joined", 2.5) end)
		m:Conn(Players.PlayerRemoving, function(plr)
			if m.Values["Show Leaves"] then notify("Join Notifier", plr.Name .. " left", 2.5) end
		end)
	end, function() end)
	joinNotifier:Bool("Show Leaves", true)

	addModule("Utility", "Spectator Alert", "Tells you when someone starts spectating you", function(m)
		local last, acc = 0, 0
		m:Conn(RunService.Heartbeat, function(dt)
			acc += dt
			if acc < 0.5 then return end
			acc = 0
			local fighter = localFighter()
			local count = fighter and fighter.Data and fighter.Data.NumSpectators
			if type(count) ~= "number" then return end
			if count > last then notify("Spectator Alert", count == 1 and "Someone is spectating you." or (count .. " players are spectating you."), 3) end
			last = count
		end)
	end, function() end)

	local copyId = addModule("Utility", "Copy Server ID", "Copies this server's id and a script that rejoins it", function(m)
		task.defer(function() m:Set(false) end)
		if not setclipboard then notify("Copy Server ID", "setclipboard isn't supported here.", 3) return end
		setclipboard(string.format('game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game.Players.LocalPlayer)', game.PlaceId, game.JobId))
		notify("Copy Server ID", "Copied.", 2.5)
	end, function() end)
	copyId.NoDot = true
end)()

---------------------------------------------------------------- config persistence (Potassium workspace/shyware/rivals.json)
-- loaded before the columns are built so every widget draws its saved value; saved (debounced) on every change
do
	local HttpService = svc("HttpService")
	local DIR, FILE, VERSION = "shyware", "shyware/rivals.json", 1
	local canIO = (writefile and readfile and isfile) and true or false
	local ready, closing, pending = false, false, false
	Shy.CfgData = {}

	local function modKey(m) return m.Cat .. "/" .. m.Name end
	local function keyName(k) return typeof(k) == "EnumItem" and k.Name or nil end
	local function keyFrom(name, fallback)
		if type(name) ~= "string" then return fallback end
		local ok, k = pcall(function() return Enum.KeyCode[name] end)
		return (ok and k) or fallback
	end
	Shy.CfgKey = keyFrom

	-- returns the sanitized value, or nil when the saved value is unusable for this setting
	local function validate(s, v)
		if s.Kind == "Slider" then
			if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
			return math.clamp(v, s.Min, s.Max)
		elseif s.Kind == "Mode" then
			return table.find(s.Options, v) and v or nil
		elseif s.Kind == "Text" then
			if type(v) ~= "string" then return nil end
			if s.Clean then
				local ok, r = pcall(s.Clean, v)
				if not ok then return nil end
				v = r
			end
			return v
		elseif s.Kind == "Bool" then
			if type(v) == "boolean" then return v end
			return nil
		end
		return nil
	end

	local function snapshot()
		local data = {
			version = VERSION,
			keybind = keyName(Shy.Keybind), panic = keyName(Shy.PanicKey),
			arraylist = Shy.ArrayListOn, blur = Shy.BlurOn, autounlock = Shy.AutoUnlock == true, autoexec = Shy.AutoExec == true,
			modules = {},
		}
		for _, m in ipairs(Shy.Modules) do
			local entry = { enabled = (m.Enabled and not m.NoDot) and true or false, values = {} }
			for _, s in ipairs(m.Settings) do
				local v = m.Values[s.Name]
				if validate(s, v) ~= nil then entry.values[s.Name] = v end
			end
			data.modules[modKey(m)] = entry
		end
		return data
	end

	function Shy.CfgSave()
		if not canIO or not ready then return end
		pcall(function()
			if isfolder then
				if not isfolder(DIR) then makefolder(DIR) end
			elseif makefolder then
				pcall(makefolder, DIR)
			end
			writefile(FILE, HttpService:JSONEncode(snapshot()))
		end)
	end

	function Shy.CfgDirty()
		if not ready or closing or pending then return end
		pending = true
		task.delay(0.5, function()
			pending = false
			if not closing then Shy.CfgSave() end
		end)
	end

	-- last write before Destroy turns every module off (that must not overwrite the saved enabled states)
	function Shy.CfgClose()
		if closing then return end
		Shy.CfgSave()
		closing = true
	end

	function Shy.CfgLoad()
		if not canIO then
			print("[shyware] config: writefile/readfile/isfile missing in this executor, settings will not persist")
			return
		end
		local okF, exists = pcall(isfile, FILE)
		if not (okF and exists) then return end
		local okR, raw = pcall(readfile, FILE)
		local okD, data = false, nil
		if okR then okD, data = pcall(function() return HttpService:JSONDecode(raw) end) end
		if not (okD and type(data) == "table" and type(data.modules) == "table") then
			if okR then pcall(writefile, FILE .. ".bad", raw) end
			print("[shyware] config: unreadable, using defaults (old file kept as " .. FILE .. ".bad)")
			return
		end
		Shy.CfgData = data
		Shy.Keybind = keyFrom(data.keybind, Shy.Keybind)
		for _, m in ipairs(Shy.Modules) do
			local entry = data.modules[modKey(m)]
			if type(entry) == "table" and type(entry.values) == "table" then
				for _, s in ipairs(m.Settings) do
					local v = validate(s, entry.values[s.Name])
					if v ~= nil then m.Values[s.Name] = v end
				end
			end
		end
	end

	-- turns saved-enabled modules back on (button-style modules are never auto-fired), then opens saving
	function Shy.CfgApply()
		local mods = Shy.CfgData.modules
		if type(mods) == "table" then
			for _, m in ipairs(Shy.Modules) do
				if closing then return end
				local entry = mods[modKey(m)]
				if type(entry) == "table" and entry.enabled == true and not m.NoDot and not m.Enabled then
					pcall(m.Set, m, true)
					task.wait(0.05)
				end
			end
		end
		if closing then return end
		ready = true
		Shy.CfgSave()
	end

	Shy.CfgLoad()
end

-- build columns
for i, cat in ipairs(Categories) do makePanel(i, cat) end

for i, m in ipairs(Shy.Modules) do
	local row = makeRow(panels[m.Cat].List, i, m.Name)
	row.OnClick = function() m:Set(not m.Enabled) end
	if m.NoDot then row.Dot.Visible = false end
	for j, s in ipairs(m.Settings) do
		local get = function() return m.Values[s.Name] end
		local set = function(v) m:SetValue(s.Name, v) end
		local widget = ({ Slider = sliderWidget, Mode = modeWidget, Bool = boolWidget, Text = textWidget })[s.Kind]
		if widget then
			m.Refresh = m.Refresh or {}
			m.Refresh[s.Name] = widget(row.Settings, j, s, get, set) -- redraw when the value changes
		end
	end
	cardUpdaters[m] = function() row.SetOn(m.Enabled) end
	row.SetOn(m.Enabled)
end

-- settings column
local settingsList = panels.Settings.List
do -- menu keybind
	local row = makeRow(settingsList, 1, "Keybind: " .. Shy.Keybind.Name)
	row.Dot.Visible = false
	local listening = false
	row.OnClick = function()
		if listening then return end
		listening = true
		row.Name.Text = "Press a key..."
		row.SetOn(true)
		local c
		c = UIS.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard then
				c:Disconnect()
				Shy.Keybind = input.KeyCode
				if Shy.CfgDirty then Shy.CfgDirty() end
				row.Name.Text = "Keybind: " .. input.KeyCode.Name
				row.SetOn(false)
				task.defer(function() listening = false end)
			end
		end)
	end
	Shy.IsBinding = function() return listening end
end
do -- panic key: unloads everything instantly (modules off, menu gone, effects and skin restored)
	Shy.PanicKey = Shy.CfgKey(Shy.CfgData.panic, Enum.KeyCode.Delete)
	local row = makeRow(settingsList, 2, "Panic Key: " .. Shy.PanicKey.Name)
	row.Dot.Visible = false
	local listening = false
	row.OnClick = function()
		if listening then return end
		listening = true
		row.Name.Text = "Press a key..."
		row.SetOn(true)
		local c
		c = UIS.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard then
				c:Disconnect()
				Shy.PanicKey = input.KeyCode
				if Shy.CfgDirty then Shy.CfgDirty() end
				row.Name.Text = "Panic Key: " .. input.KeyCode.Name
				row.SetOn(false)
				task.defer(function() listening = false end)
			end
		end)
	end
	local prev = Shy.IsBinding
	Shy.IsBinding = function() return listening or (prev ~= nil and prev()) end
end
do -- arraylist visibility
	local row = makeRow(settingsList, 3, "ArrayList")
	local on = Shy.CfgData.arraylist ~= false
	Shy.ArrayListOn = on
	row.SetOn(on)
	arr.Visible = on
	row.OnClick = function()
		on = not on
		Shy.ArrayListOn = on
		row.SetOn(on)
		arr.Visible = on
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
end
do -- blur
	local row = makeRow(settingsList, 4, "Menu Blur")
	Shy.BlurOn = Shy.CfgData.blur ~= false
	row.SetOn(Shy.BlurOn)
	row.OnClick = function()
		Shy.BlurOn = not Shy.BlurOn
		row.SetOn(Shy.BlurOn)
		if Shy.SetBlur then Shy.SetBlur() end
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
end
do -- Auto Unlock (runs Unlock All when the script starts) and Auto-Execute (starts the script again after a teleport)
	Shy.AutoUnlock = Shy.CfgData.autounlock == true
	Shy.AutoExec = Shy.CfgData.autoexec == true

	-- [Unlock All needs the game's data loaded: PlayerDataController.CurrentData | live Rivals build, read 2026-11-25 | confirmed]
	function Shy.RunAutoUnlock()
		for _, m in ipairs(Shy.Modules) do
			if m.Name == "Unlock All" then
				local waited = 0
				while waited < 20 do
					local ok, DC = pcall(function() return require(LP.PlayerScripts.Controllers.PlayerDataController) end)
					if ok and type(DC) == "table" and DC.CurrentData then break end
					task.wait(0.5)
					waited += 0.5
				end
				task.wait(1)
				if genv.shywareUnlockDone == game.JobId then return end -- already unlocked in this server: stay quiet
				m:Set(true)
				return
			end
		end
	end

	-- What runs in the next place. queue_on_teleport keeps it until the next teleport. It waits for the game, then for the Roblox topbar (which
	-- takes a moment to appear), then a few seconds more, and skips itself when the saved config says Auto-Execute is off.
	-- [queue_on_teleport / queueonteleport exist in Potassium, CoreGui.TopBarApp is the topbar | read in the live client 2026-11-25 | confirmed]
	Shy.AutoExecCode = [[
task.spawn(function()
	if not game:IsLoaded() then game.Loaded:Wait() end
	local CoreGui = game:GetService("CoreGui")
	local waited = 0
	while not CoreGui:FindFirstChild("TopBarApp") and waited < 15 do
		task.wait(0.5)
		waited += 0.5
	end
	task.wait(3)
	if isfile and readfile then
		local ok, data = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile("shyware/rivals.json")) end)
		if ok and type(data) == "table" and data.autoexec ~= true then return end
	end
	loadstring(game:HttpGet("https://scripts.kbau.lol/s/shyware"))()
end)
]]
	function Shy.QueueAutoExec()
		if not Shy.AutoExec then return end
		local queue = queue_on_teleport or queueonteleport
		if type(queue) ~= "function" then
			if not Shy.AutoExecWarned then Shy.AutoExecWarned = true notify("Auto-Execute", "This executor has no queue_on_teleport.", 4) end
			return
		end
		if genv.shywareQueuedFor == game.JobId then return end -- one queued run per server, however often the script is started here
		genv.shywareQueuedFor = game.JobId
		pcall(queue, Shy.AutoExecCode)
	end

	local unlockRow = makeRow(settingsList, 5, "Auto Unlock")
	unlockRow.SetOn(Shy.AutoUnlock)
	unlockRow.OnClick = function()
		Shy.AutoUnlock = not Shy.AutoUnlock
		unlockRow.SetOn(Shy.AutoUnlock)
		if Shy.AutoUnlock then task.spawn(Shy.RunAutoUnlock) end
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
	local execRow = makeRow(settingsList, 6, "Auto-Execute")
	execRow.SetOn(Shy.AutoExec)
	execRow.OnClick = function()
		Shy.AutoExec = not Shy.AutoExec
		execRow.SetOn(Shy.AutoExec)
		if Shy.AutoExec then Shy.QueueAutoExec() end
		if Shy.CfgDirty then Shy.CfgDirty() end
	end
end
do -- the Level / skins sharing registry was removed here: it uploaded your device id (RbxAnalyticsService client id) and user id
	Shy.CosOthers = {} -- kept empty so the Unlock All hooks (eqOf) still work; only your own cosmetics apply
end
do -- presets: a click turns the whole set on (all already on: turns the set off). Other modules are left alone, so presets can be combined.
	local PRESETS = {
		{ Name = "Closet",  Modules = { "ESP", "Silent Aim" } },
		{ Name = "Blatant", Modules = { "Speed", "NoMiss", "Noclip", "Infinite Jump" } },
		{ Name = "Visuals", Modules = { "Silver Tone", "Bloom", "Reflective" } },
		{ Name = "Anon",    Modules = { "Streamer Mode", "Device Spoof", "Level & Streak" } },
	}
	local function findModule(name)
		for _, m in ipairs(Shy.Modules) do
			if m.Name == name then return m end
		end
	end
	local rows = {}
	local function allOn(p)
		for _, m in ipairs(p.Mods) do
			if not m.Enabled then return false end
		end
		return #p.Mods > 0
	end
	local function refreshPresets()
		for i, p in ipairs(PRESETS) do rows[i].SetOn(allOn(p)) end
	end
	for i, p in ipairs(PRESETS) do
		p.Mods = {}
		for _, name in ipairs(p.Modules) do
			local m = findModule(name)
			if m then table.insert(p.Mods, m) else print("[shyware] preset " .. p.Name .. ": module '" .. name .. "' not found, skipped") end
		end
		local row = makeRow(settingsList, 8 + i, "Preset: " .. p.Name)
		row.SetOn(false)
		row.OnClick = function()
			local turnOff = allOn(p)
			Shy.FreeUserClick = true -- the free build opens its key popup for a locked module only on a user's own click
			for _, m in ipairs(p.Mods) do
				if not m.NoDot then pcall(m.Set, m, not turnOff) end
			end
			Shy.FreeUserClick = false
			refreshPresets()
		end
		rows[i] = row
	end
	-- a preset's light follows its modules, however they were switched
	for _, p in ipairs(PRESETS) do
		for _, m in ipairs(p.Mods) do
			local prev = cardUpdaters[m]
			cardUpdaters[m] = function() if prev then prev() end refreshPresets() end
		end
	end
	refreshPresets()
end
do -- unload
	local row = makeRow(settingsList, 13, "Unload")
	row.Dot.Visible = false
	row.OnClick = function() Shy.Destroy() end
end

-- open / close (columns cascade in)
local blur = create("BlurEffect", { Name = "shywareBlur", Size = 0, Enabled = true, Parent = Lighting })
local isOpen = false
Shy.IsMenuOpen = function() return isOpen end
Shy.SetBlur = function() tween(blur, 0.3, { Size = (isOpen and Shy.BlurOn) and 14 or 0 }) end
local openId = 0
local function setOpen(v)
	isOpen = v
	openId += 1
	local id = openId
	local base = viewportScale()
	hScale.Scale = base
	if v then
		holder.Visible = true
		for _, cat in ipairs(Categories) do
			local p = panels[cat.Name]
			p.Outer.Position = p.Base + UDim2.fromOffset(0, -28)
			p.Group.GroupTransparency = 1
			p.Stroke.Transparency = 1
			task.delay((p.Index - 1) * 0.06, function()
				if openId ~= id then return end
				tween(p.Outer, 0.5, { Position = p.Base }, Enum.EasingStyle.Back)
				tween(p.Group, 0.35, { GroupTransparency = 0 })
				tween(p.Stroke, 0.35, { Transparency = 0.55 })
			end)
		end
		tween(wm, 0.5, { GroupTransparency = 0 })
	else
		for _, cat in ipairs(Categories) do
			local p = panels[cat.Name]
			task.delay((#Categories - p.Index) * 0.03, function()
				if openId ~= id then return end
				tween(p.Outer, 0.22, { Position = p.Base + UDim2.fromOffset(0, 18) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				tween(p.Group, 0.2, { GroupTransparency = 1 })
				tween(p.Stroke, 0.2, { Transparency = 1 })
			end)
		end
		tween(wm, 0.2, { GroupTransparency = 1 })
		task.delay(0.35, function() if openId == id then holder.Visible = false end end)
	end
	Shy.SetBlur()
end
Shy.Toggle = function() setOpen(not isOpen) end

-- backup for games that force-lock / hide the mouse every frame (first person, custom cameras)
local savedIcon
RunService:BindToRenderStep("shywareMouse", Enum.RenderPriority.Last.Value, function()
	if isOpen then
		if savedIcon == nil then savedIcon = UIS.MouseIconEnabled end
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
	elseif savedIcon ~= nil then
		UIS.MouseIconEnabled = savedIcon
		savedIcon = nil
	end
end)

-- keybind
conn(UIS.InputBegan, function(input, gpe)
	if Shy.IsBinding and Shy.IsBinding() then return end
	-- panic works from anywhere, even while typing or when the menu is closed
	if input.KeyCode == Shy.PanicKey and Shy.PanicKey ~= Enum.KeyCode.Unknown then
		task.spawn(Shy.Destroy)
		return
	end
	if UIS:GetFocusedTextBox() then return end
	if input.KeyCode == Shy.Keybind then setOpen(not isOpen) end
end)

-- mobile toggle button
if UIS.TouchEnabled then
	local mb = create("TextButton", { Name = "MobileToggle", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", Parent = gui }, { corner(26) })
	create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(52, 52, 60), Color3.fromRGB(18, 18, 22)), Parent = mb })
	shine(create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.15, Parent = mb }), 0.4)
	local s = create("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = FONT_B, TextSize = 24, Text = "S", TextColor3 = Color3.new(1, 1, 1), Parent = mb })
	shine(s, 0.1)
	local sc = create("UIScale", { Parent = mb })
	local dragging, moved, startIn, startPos
	mb.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, moved, startIn, startPos = true, false, input.Position, mb.Position
			tween(sc, 0.1, { Scale = 0.9 })
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
					if not moved then setOpen(not isOpen) end
				end
			end)
		end
	end)
	conn(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - startIn
			if d.Magnitude > 8 then moved = true end
			if moved then mb.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end
		end
	end)
end

-- keep scale right when the screen changes size
conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
	if isOpen then hScale.Scale = viewportScale() end
end)

---------------------------------------------------------------- unload
function Shy.Destroy()
	if Shy.CfgClose then Shy.CfgClose() end
	if Shy.CosShutdown then pcall(Shy.CosShutdown) end
	for _, m in ipairs(Shy.Modules) do if m.Enabled then pcall(m.Set, m, false) end end
	for _, c in ipairs(Shy.Conns) do pcall(function() c:Disconnect() end) end
	table.clear(Shy.Conns)
	pcall(function() RunService:UnbindFromRenderStep("shywareMouse") end)
	if savedIcon ~= nil then UIS.MouseIconEnabled = savedIcon end
	setTopbar(true)
	pcall(function() blur:Destroy() end)
	pcall(function() gui:Destroy() end)
	task.wait(0.3) -- let the skin loop stop before restoring
	pcall(Shy.Unskin)
	if genv.shyware == Shy then genv.shyware = nil end
end

---------------------------------------------------------------- start
-- perf: Reflective no longer auto-starts (reflectance on every map part is a real GPU cost); enable it from the menu
if next(Shy.CfgData) == nil then silverSky:Set(true) end -- first run only; afterwards the saved state decides
task.spawn(Shy.CfgApply)
task.spawn(function()
	task.wait(2) -- the saved module states go first
	Shy.QueueAutoExec()
	if Shy.AutoUnlock then Shy.RunAutoUnlock() end
end)
notify("shyware", "Open sourced by tellexi", 4)
notify("shyware", (UIS.TouchEnabled and "Tap S" or ("Press " .. Shy.Keybind.Name)) .. " to open the menu.", 4)
print("[shyware] loaded")
