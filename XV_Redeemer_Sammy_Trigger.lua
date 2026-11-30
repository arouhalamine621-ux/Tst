-- XV Redeemer — Hybrid UI (XV structure × Traced aesthetic, Traced event blocker)
-- Runtime: Roblox executor, LocalScript context
-- Strips: mountOptimizer entirely
-- Adds: full Traced eventBlock (EventController + EffectController shim)
-- UI: XV pink base palette + Traced orange header accent + Traced fall-leaf layer

local Config = {
    SammyUserId        = 2678001507,
    RequireSenderId    = true,
    AcceptBareParts    = true,
    AcceptSentenceParts= true,
    MinPartLength      = 1,
    MaxCodeLength      = 50,
    AutoSubmitBlacklist= {"FIRE","Sammy","FireDragon101","taco"},
    WebhookEnabled     = true,
    WebhookDetail      = "reward_and_code",
    DefaultParts       = 3,
    MaxParts           = 12,
    BlacklistedMessages= {},
    CacheSweepInterval = 2,
    ResponseTimeout    = 18,
    SessionTimeout     = 180,
    DuplicateWindow    = 0,
    MessageIdTTL       = 600,
    AttemptTTL         = 600,
    RedeemedTTL        = 3600,
    CacheLimit         = 256,
    ExtractPart        = nil,
    ClassifyError      = nil,
}

local XV = {}
XV.SammyUserId          = 2678001507
XV.RequireSenderId      = true
XV.AcceptBareParts      = true
XV.AcceptSentenceParts  = true
XV.MinPartLength        = 1
XV.MaxCodeLength        = 50
XV.DefaultParts         = 3
XV.MaxParts             = 12
XV.AutoSubmitBlacklist  = {"FIRE","Sammy","FireDragon101","taco"}
XV.BlacklistedMessages  = {}
XV.WebhookEnabled       = true
XV.WebhookUrl           = ""
XV.WebhookDetail        = "reward_and_code"
XV.ResponseTimeout      = 18
XV.SessionTimeout       = 180
XV.DuplicateWindow      = 0
XV.CacheSweepInterval   = 2
XV.MessageIdTTL         = 600
XV.AttemptTTL           = 600
XV.RedeemedTTL          = 3600
XV.CacheLimit           = 256
XV.PanelWidth           = 340
XV.PanelHeight          = 600
XV.ContourBackground    = false
-- XV pink palette
XV.AccentR, XV.AccentG, XV.AccentB          = 255, 46, 147
XV.HighlightR, XV.HighlightG, XV.HighlightB = 255, 130, 190
XV.BgR, XV.BgG, XV.BgB                     = 11, 11, 13
XV.CardR, XV.CardG, XV.CardB               = 22, 22, 26
-- Traced orange accent (used for header line + leaf particles)
XV.OrangeAccentR, XV.OrangeAccentG, XV.OrangeAccentB = 214, 104, 36

-- Apply XV config into Config
Config.SammyUserId         = XV.SammyUserId
Config.RequireSenderId     = XV.RequireSenderId
Config.AcceptBareParts     = XV.AcceptBareParts
Config.AcceptSentenceParts = XV.AcceptSentenceParts
Config.MinPartLength       = XV.MinPartLength
Config.MaxCodeLength       = XV.MaxCodeLength
Config.DefaultParts        = XV.DefaultParts
Config.MaxParts            = XV.MaxParts
Config.AutoSubmitBlacklist = XV.AutoSubmitBlacklist
Config.BlacklistedMessages = XV.BlacklistedMessages
Config.WebhookEnabled      = XV.WebhookEnabled
Config.WebhookUrl          = XV.WebhookUrl ~= "" and XV.WebhookUrl or nil
Config.WebhookDetail       = XV.WebhookDetail
Config.ResponseTimeout     = XV.ResponseTimeout
Config.SessionTimeout      = XV.SessionTimeout
Config.DuplicateWindow     = XV.DuplicateWindow
Config.CacheSweepInterval  = XV.CacheSweepInterval
Config.MessageIdTTL        = XV.MessageIdTTL
Config.AttemptTTL          = XV.AttemptTTL
Config.RedeemedTTL         = XV.RedeemedTTL
Config.CacheLimit          = XV.CacheLimit

-- ═══════════════════════════════════════════════
--  SETTINGS STORE
-- ═══════════════════════════════════════════════
local function createSettingsStore(config, deps)
    config, deps = config or {}, deps or {}
    local path       = "XVRedeemer.settings.json"
    local maxBytes   = 16 * 1024
    local lastCanonical
    local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
    local maxParts     = finite(config.MaxParts) and math.max(1, math.floor(config.MaxParts)) or 12
    local defaultParts = finite(config.DefaultParts) and math.clamp(math.floor(config.DefaultParts), 1, maxParts) or math.min(3, maxParts)
    local function options(v) return type(v) == "table" and v or {} end
    local function bounded(v, mn, mx, fb, int)
        if not finite(v) then return fb end
        if int then v = math.floor(v) end
        return math.clamp(v, mn, mx)
    end
    local function sanitize(v)
        v = options(v)
        local admin = type(v.adminAbuse) == "table" and v.adminAbuse or {}
        local clean = {
            enabled  = v.enabled  == true,
            guess    = v.guess    == true,
            partsMode = v.partsMode == true,
            autoMode = v.autoMode == true,
            amount   = bounded(tonumber(v.amount), 1, maxParts, defaultParts, true),
            redeemed = options(v.redeemed),
            attempts = options(v.attempts),
            fpsBoost = v.fpsBoost == true,
            adminAbuse = { autoBuy = admin.autoBuy == true },
        }
        if type(v.manualBeforeAuto) == "table" then
            local m = v.manualBeforeAuto
            clean.manualBeforeAuto = {
                enabled              = m.enabled              == true,
                guess                = m.guess                == true,
                partsMode            = m.partsMode            == true,
                partsModeBeforeGuess = m.partsModeBeforeGuess == true,
            }
        end
        return clean
    end
    local function canonical(v)
        if type(v) ~= "table" then return tostring(v) end
        local keys, result = {}, {}
        for k in pairs(v) do table.insert(keys, k) end
        table.sort(keys)
        for _, k in ipairs(keys) do table.insert(result, '"' .. k .. '":' .. canonical(v[k])) end
        return "{" .. table.concat(result, ",") .. "}"
    end
    local store = { path = path }
    function store:sanitize(v) return sanitize(v) end
    function store:load()
        lastCanonical = nil
        if type(deps.read) ~= "function" or type(deps.decode) ~= "function" then return nil, "unavailable" end
        local ok, raw = pcall(deps.read, path)
        if not ok then return nil, "read_failed" end
        if raw == nil or raw == "" then return nil, "missing" end
        if type(raw) ~= "string" or #raw > maxBytes then return nil, "invalid_file" end
        local decoded, value = pcall(deps.decode, raw)
        if not decoded or type(value) ~= "table" then return nil, "decode_failed" end
        if value.version ~= 1 then return nil, "unsupported_version" end
        local clean = sanitize(value)
        lastCanonical = canonical(clean)
        return clean
    end
    function store:save(v)
        if type(deps.write) ~= "function" or type(deps.encode) ~= "function" then return false, "unavailable" end
        local clean      = sanitize(v)
        local normalized = canonical(clean)
        if normalized == lastCanonical then return true, "unchanged" end
        local ok, raw = pcall(deps.encode, clean)
        if not ok or type(raw) ~= "string" or #raw == 0 or #raw > maxBytes then return false, "encode_failed" end
        local written, result = pcall(deps.write, path, raw)
        if not written or result == false then return false, "write_failed" end
        lastCanonical = normalized
        return true, "saved"
    end
    return store
end

-- ═══════════════════════════════════════════════
--  SYSTEM PHRASES
-- ═══════════════════════════════════════════════
local xvSystemPhrases = {
    "font color","fontcolour","fontcolor","font colour",
    "sammy has activated bubblegum machine",
    "sammy activated 2x luck","sammy activated 6x luck","sammy activated 8x luck",
    "sammy activated 10x luck","sammy activated 12x luck","sammy activated 15x luck",
    "sammy activated 20x luck","sammy activated 25x luck","sammy activated 30x luck",
    "sammy activated 35x luck","sammy activated","coins shop","brainrot trader",
    "robux shop","robuxshop","spin wheel","spinwheel","trade plaza","tradeplaza",
    "event has started","allowfriends","setcreatorid","to buy this",
    "your base is already locked","your base is full","request failed",
    "you locked your base for","you got a free spin","broke into your base",
    "someone is stealing","trade has been completed","event has been activated",
    "has been activated","base is already locked","brainrot express has arrived",
    "brainrot express leaving in",
}
local xvSystemPhrasesCompact = {}
do
    local seen = {}
    for _, phrase in ipairs(xvSystemPhrases) do
        local c = phrase:lower():gsub("[^%w]", "")
        if c ~= "" and not seen[c] then seen[c] = true; xvSystemPhrasesCompact[#xvSystemPhrasesCompact + 1] = c end
    end
end
local function xvIsSystemPhrase(text)
    local c = text:lower():gsub("[^%w]", "")
    for _, sc in ipairs(xvSystemPhrasesCompact) do
        if c:find(sc, 1, true) then return true end
    end
    return false
end

-- ═══════════════════════════════════════════════
--  EVENT BLOCKER (ported from Traced)
-- ═══════════════════════════════════════════════
local function buildEventBlock(ReplicatedStorage)
    local eventBlock = {
        ready    = false,
        why      = "EventController unavailable",
        IsBlocked = function() return false end,
    }

    local function requireController(name)
        local folder = ReplicatedStorage:FindFirstChild("Controllers")
        folder = folder and folder:FindFirstChild(name, true)
        if not (folder and folder:IsA("ModuleScript")) then return nil end
        local ok, mod = pcall(require, folder)
        if ok and type(mod) == "table" then return mod end
    end

    local EventController  = requireController("EventController")
    local EffectController = requireController("EffectController")

    local valid = EventController
        and type(EventController.Events)  == "table"
        and type(EventController.Execute) == "function"

    if not valid then
        eventBlock.why = "EventController missing Events/Execute"
        return eventBlock
    end

    local tool = _G.__BrainrotEventTool
    if not tool then tool = {} _G.__BrainrotEventTool = tool end

    tool.origExecute   = tool.origExecute   or EventController.Execute
    tool.origGetActive = tool.origGetActive or EventController.GetActiveEvents
    if EffectController then tool.origRun = tool.origRun or EffectController.Run end
    tool.fakes        = tool.fakes        or {}
    tool.capture      = tool.capture      or {}
    tool.spawned      = tool.spawned      or {}
    tool.clearedAttrs = tool.clearedAttrs or {}
    tool.stashed      = tool.stashed      or {}
    if tool.blocked == nil then tool.blocked = false end

    eventBlock.S = tool
    eventBlock.IsBlocked = function() return tool.blocked and true or false end

    local effectsTable
    local getupvalue_ = debug and debug.getupvalue
    if getupvalue_ then
        local ok, v = pcall(getupvalue_, tool.origExecute, 5)
        if ok and type(v) == "table" then effectsTable = v end
    end

    if not tool.shimmed then
        EventController.GetActiveEvents = function(self)
            local list = {}
            if not tool.blocked then
                local ok, res = pcall(tool.origGetActive, self)
                if ok and type(res) == "table" then
                    for _, e in pairs(res) do list[#list + 1] = e end
                end
            end
            for _, fake in pairs(tool.fakes) do list[#list + 1] = fake end
            return list
        end
        tool.shimmed = true
    end

    local function refreshControllers()
        local lighting = requireController("LightingController")
        if lighting and type(lighting.Update) == "function" then pcall(function() lighting:Update() end) end
        local sound = requireController("SoundController")
        if sound and type(sound.UpdateOST) == "function" then pcall(function() sound:UpdateOST() end) end
    end

    local function isSkyEffect(inst)
        return inst:IsA("Sky") or inst:IsA("Atmosphere") or inst:IsA("Clouds") or inst:IsA("PostEffect")
    end

    local function stopAllEffects()
        if not (EffectController and type(EffectController.ActiveEffects) == "table") then return 0 end
        local keys = {}
        for k in pairs(EffectController.ActiveEffects) do keys[#keys + 1] = k end
        for _, k in ipairs(keys) do
            local def = type(EffectController.Effects) == "table" and EffectController.Effects[k] or nil
            EffectController.ActiveEffects[k] = nil
            if type(def) == "table" then
                if type(def.OnUpdate) == "function" then pcall(function() def:OnUpdate() end) end
                if type(def.OnStop)   == "function" then pcall(function() def:OnStop() end)   end
            end
        end
        return #keys
    end

    local ATTR_KEEP = {
        EventsLoaded = true, NextCrystalEvent = true, CrystalEventLastTime = true,
        SantaMerchantStockId = true, SantaMerchantNextStockId = true,
        FuseMachineLuck = true, FuseMachineLuckTimer = true,
    }
    local EVENT_ATTRS = {
        "AyMiGatitoEvent","ChicleteiraBicicleteiraEvent","EasterEvent","ExtinctEvent",
        "IndonesiaEvent","MeowlEvent","MexicoEvent","RipMyGrannyEvent","SkibidiEvent",
        "StPatricksEvent","StrawberryEvent","TrickOrTreatEvent","ValentinesEvent",
        "YinYangEvent","WitchingHourEvent",
    }
    local FX_NAMES = {"Lighting","WallRecolor","Atmosphere"}

    local function updateFx()
        if not (EffectController and type(EffectController.Effects) == "table") then return end
        for _, name in ipairs(FX_NAMES) do
            local fx = EffectController.Effects[name]
            if fx and type(fx.OnUpdate) == "function" then pcall(function() fx:OnUpdate() end) end
        end
    end

    local function clearEventAttrs()
        local set = {}
        for _, n in ipairs(EVENT_ATTRS) do set[n] = true end
        local cleared = 0
        for k, v in pairs(ReplicatedStorage:GetAttributes()) do
            if type(k) == "string" and v == true and not ATTR_KEEP[k] then
                if set[k] or k:find("Event") or k:find("Phase") or k:find("Hour") then
                    pcall(function() ReplicatedStorage:SetAttribute(k, nil) end)
                    tool.clearedAttrs[k] = true
                    cleared = cleared + 1
                end
            end
        end
        updateFx()
        return cleared
    end

    local function restoreEventAttrs()
        local n = 0
        for k in pairs(tool.clearedAttrs) do
            pcall(function() ReplicatedStorage:SetAttribute(k, true) end)
            n = n + 1
        end
        table.clear(tool.clearedAttrs)
        updateFx()
        return n
    end

    local function stopLoopedSounds()
        local n = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("Sound") and d.Playing and d.Looped then pcall(function() d:Stop() end) n = n + 1 end
        end
        return n
    end

    local function restoreStashed()
        local n = 0
        for k, parent in pairs(tool.stashed) do
            if typeof(k) == "Instance" then pcall(function() k.Parent = parent end) n = n + 1 end
            tool.stashed[k] = nil
        end
        return n
    end

    local function getEffectsApi()
        local e = _G.Effects
        if type(e) == "table" and type(e.Block) == "function" and type(e.Unblock) == "function" then return e end
    end

    eventBlock.Block = function()
        local api = getEffectsApi()
        if api then api.Block() tool.blocked = true return true, "blocked (effects panel)" end

        local cancelled = 0
        for k, ev in pairs(EventController.Events) do
            if type(ev) == "table" and rawget(ev, "Active") then
                local ok = type(EventController.Cancel) == "function"
                    and pcall(function() return EventController:Cancel(k) end)
                if not ok then rawset(ev, "Active", false) rawset(ev, "__started", false) end
                cancelled = cancelled + 1
            end
        end

        local effectsKilled = stopAllEffects()

        for k, cap in pairs(tool.capture) do
            if type(cap) == "table" and type(cap.caught) == "table" then
                for inst in pairs(cap.caught) do
                    if typeof(inst) == "Instance" and inst.Parent and not isSkyEffect(inst) then
                        pcall(function() inst:Destroy() end)
                    end
                end
            end
            tool.capture[k] = nil
        end

        table.clear(tool.spawned)
        table.clear(tool.fakes)

        if effectsTable then
            for k, group in pairs(effectsTable) do
                if type(group) == "table" then
                    for _, inst in ipairs(group) do
                        if typeof(inst) == "Instance" and not isSkyEffect(inst) then
                            pcall(function() inst:Destroy() end)
                        end
                    end
                end
                effectsTable[k] = nil
            end
        end

        EventController.Execute = function() return false end
        if EffectController then EffectController.Run = function() return false, false end end

        tool.blocked = true
        refreshControllers()
        clearEventAttrs()
        local sounds = stopLoopedSounds()
        return true, ("blocked %d event(s), %d fx, %d sound(s)"):format(cancelled, effectsKilled, sounds)
    end

    eventBlock.Unblock = function()
        local api = getEffectsApi()
        if api then api.Unblock() tool.blocked = false return true, "unblocked (effects panel)" end

        EventController.Execute = tool.origExecute
        if EffectController and tool.origRun then EffectController.Run = tool.origRun end
        tool.blocked = false

        local attrs  = restoreEventAttrs()
        local models = restoreStashed()
        refreshControllers()
        return true, ("unblocked - %d flag(s), %d model(s) restored"):format(attrs, models)
    end

    eventBlock.ready = true
    eventBlock.why   = nil
    return eventBlock
end

-- ═══════════════════════════════════════════════
--  SAMMY CODE TRIGGER
--  Enables auto-redeem only for the phrases shown in the reference:
--    "code is", "the code is", "use code",
--    "use the code", and "use code is".
--  Any number of trailing periods is accepted, including ... and ........
-- ═══════════════════════════════════════════════

-- Plain Lua patterns (not PCRE). The phrase match itself is enough;
-- trailing periods are optional, so code is. / code is.. / code is...
-- and longer dot sequences all match without needing a fixed dot limit.
local SAMMY_CODE_PLAINS = {
    "%f[%a]code%s+is%f[%A]",
    "%f[%a]the%s+code%s+is%f[%A]",
    "%f[%a]use%s+code%f[%A]",
    "%f[%a]use%s+the%s+code%f[%A]",
    "%f[%a]use%s+code%s+is%f[%A]",
}

local function sammyCodeTrigger(msg)
    -- Strip colour tags e.g. <font color="#...">
    local clean = msg:lower():gsub("<[^>]*>", ""):gsub("%s+", " ")
    for _, pat in ipairs(SAMMY_CODE_PLAINS) do
        if clean:find(pat) then return true end
    end
    return false
end

-- Hook — called from the chat listener after sender is verified as Sammy.
-- engine and ensureSetup are forward-declared; they exist by the time
-- any chat message fires.
local function onSammyMessage(msg)
    if sammyCodeTrigger(msg) then
        if engine and not engine.enabled then
            engine:setEnabled(true)
            ensureSetup()
            requestRefresh()
        end
    end
end

-- Wire into Roblox chat. This runs after the boot block so engine exists.
-- If your XV source already has a Sammy chat listener, call onSammyMessage(msg)
-- from inside it instead of connecting a second listener here.
local function hookSammyChat()
    local ok, ChatService = pcall(function()
        return game:GetService("TextChatService")
    end)
    if ok and ChatService and ChatService.MessageReceived then
        -- Modern TextChatService path
        ChatService.MessageReceived:Connect(function(msg)
            if not msg or not msg.TextSource then return end
            local src = msg.TextSource
            if not src then return end
            local ok2, uid = pcall(function() return src.UserId end)
            if ok2 and uid == Config.SammyUserId then
                onSammyMessage(msg.Text or "")
            end
        end)
        return
    end
    -- Legacy chat fallback: scan all players for Sammy
    local Players2 = game:GetService("Players")
    local function attachToPlayer(p)
        if p.UserId ~= Config.SammyUserId then return end
        p.Chatted:Connect(function(msg)
            onSammyMessage(msg)
        end)
    end
    for _, p in ipairs(Players2:GetPlayers()) do attachToPlayer(p) end
    Players2.PlayerAdded:Connect(attachToPlayer)
end

-- ═══════════════════════════════════════════════
--  ENGINE (createEngine)
-- FILL: paste createEngine from XV source verbatim
-- ═══════════════════════════════════════════════

-- ═══════════════════════════════════════════════
--  SUCCESSFUL REDEMPTION WEBHOOK
-- Set XV.WebhookUrl locally to a NEW Discord webhook URL.
-- The previously shared URL should be regenerated because it was exposed.
-- ═══════════════════════════════════════════════
local function createRedemptionWebhook(config)
    config = config or {}
    local function getRequest()
        if type(request) == "function" then return request end
        if type(http_request) == "function" then return http_request end
        if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
        return nil
    end
    return function(code)
        if config.WebhookEnabled ~= true then return false, "disabled" end
        local url = config.WebhookUrl
        if type(url) ~= "string" or url == "" then return false, "webhook URL not configured" end
        local send = getRequest()
        if not send then return false, "executor HTTP request function unavailable" end
        local HttpService = game:GetService("HttpService")
        local player = game:GetService("Players").LocalPlayer
        local playerName = player and (player.DisplayName or player.Name) or "Unknown"
        local payload = {
            username = "XV REDEEMER",
            embeds = {{
                title = "✅ Code Redeemed!",
                color = 16723731,
                fields = {
                    {name = "🔑 Redeemed Code", value = "```" .. tostring(code) .. "```", inline = false},
                    {name = "👤 Player", value = playerName, inline = true},
                    {name = "⚡ Status", value = "Successfully Redeemed", inline = true},
                },
                footer = {text = "XV REDEEMER"},
                timestamp = DateTime.now():ToIsoDate(),
            }},
        }
        local ok, response = pcall(send, {
            Url = url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode(payload),
        })
        if not ok then return false, tostring(response) end
        if type(response) == "table" and response.StatusCode and response.StatusCode >= 400 then
            return false, "Discord HTTP " .. tostring(response.StatusCode)
        end
        return true
    end
end

local sendRedemptionWebhook = createRedemptionWebhook(Config)

-- ═══════════════════════════════════════════════
--  SERVICES + BOOT GUARD
-- ═══════════════════════════════════════════════
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input             = game:GetService("UserInputService")
local Tween             = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local player            = Players.LocalPlayer
if not player then warn("XV Redeemer: run in a client") return end
local playerGui = player:WaitForChild("PlayerGui", 20)
if not playerGui then warn("XV Redeemer: PlayerGui not ready") return end

local env            = getgenv and getgenv() or _G
local KEY, GUI_NAME  = "__xv_redeemer", "XVRedeemer"
local previous       = env[KEY] or env.__xv_redeemer_prev
env.__xv_settings_store = createSettingsStore(Config, {
    encode = function(v) return game:GetService("HttpService"):JSONEncode(v) end,
    decode = function(v) return game:GetService("HttpService"):JSONDecode(v) end,
    read   = type(readfile)  == "function" and readfile  or nil,
    write  = type(writefile) == "function" and writefile or nil,
})
local saved = env.__xv_settings_store:load() or {}
if previous and previous.alive ~= false and not previous.closing and type(previous.snapshot) == "function" then
    local ok, snapshot = pcall(previous.snapshot)
    if ok and type(snapshot) == "table" then saved = snapshot end
end
local stopped = previous and type(previous.stop) == "function" and pcall(previous.stop)
if previous and not stopped and type(previous) == "table" then
    previous.alive = false
    for _, c  in ipairs(previous.connections or {}) do pcall(c.Disconnect, c) end
    for _, u  in ipairs(previous.restore    or {}) do pcall(u) end
    for t     in pairs(previous.jobs        or {}) do pcall(task.cancel, t) end
    for _, tw in pairs(previous.tweens      or {}) do pcall(tw.Cancel, tw) end
end
for _, name in ipairs({GUI_NAME, "PrivateAutoCodeRedeemer"}) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

local state = {
    alive       = true,
    connections = {},
    jobs        = {},
    tweens      = {},
    restore     = {},
    width       = saved.width     or 340,
    height      = saved.height    or 600,
    collapsed   = saved.collapsed == true,
    x           = saved.x,
    y           = saved.y,
}
env[KEY] = state
state.submissionLedger = saved.submissionLedger or {}
state.wasAutoMode      = saved.autoMode == true

-- ═══════════════════════════════════════════════
--  HELPERS
-- ═══════════════════════════════════════════════
local function connect(signal, cb)
    local c = signal:Connect(cb)
    table.insert(state.connections, c)
    return c
end
local function after(secs, cb)
    local t
    t = task.delay(secs, function()
        state.jobs[t] = nil
        if state.alive then cb() end
    end)
    state.jobs[t] = true
    return t
end
local function defer(cb)
    local t
    t = task.defer(function()
        state.jobs[t] = nil
        if state.alive then cb() end
    end)
    state.jobs[t] = true
    return t
end
local function cancelJob(t)
    if not t then return end
    state.jobs[t] = nil
    pcall(task.cancel, t)
end
local function animate(item, props, duration)
    local old = state.tweens[item]
    if old then old:Cancel() end
    local tw = Tween:Create(item,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    state.tweens[item] = tw
    tw.Completed:Once(function()
        if state.tweens[item] == tw then state.tweens[item] = nil end
    end)
    tw:Play()
end
local function make(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) make("UICorner", o, {CornerRadius = UDim.new(0, r)}) end
local function stroke(o, color, alpha)
    return make("UIStroke", o, {Color = color, Transparency = alpha or 0.7, Thickness = 1})
end
local function txtlabel(parent, name, value, position, size, fontSize, color, bold)
    return make("TextLabel", parent, {
        Name              = name,
        Text              = value,
        Position          = position,
        Size              = size,
        Font              = bold and Enum.Font.GothamMedium or Enum.Font.Gotham,
        TextSize          = fontSize,
        TextColor3        = color or Color3.new(1, 1, 1),
        BackgroundTransparency = 1,
        TextXAlignment    = Enum.TextXAlignment.Left,
        TextTruncate      = Enum.TextTruncate.AtEnd,
    })
end
local function mobileLayout()
    return Input.TouchEnabled and not Input.KeyboardEnabled
end
local function fitScale(w, h, area)
    local limit = mobileLayout() and 0.76 or 1
    return math.min(limit, math.max(0.1, (area.X - 24) / w), math.max(0.1, (area.Y - 24) / h))
end

-- ═══════════════════════════════════════════════
--  HYBRID PALETTE
-- ═══════════════════════════════════════════════
local accent    = Color3.fromRGB(XV.AccentR,       XV.AccentG,       XV.AccentB)
local highlight = Color3.fromRGB(XV.HighlightR,    XV.HighlightG,    XV.HighlightB)
local orange    = Color3.fromRGB(XV.OrangeAccentR,  XV.OrangeAccentG, XV.OrangeAccentB)
local bgColor   = Color3.fromRGB(XV.BgR,   XV.BgG,   XV.BgB)
local cardColor = Color3.fromRGB(XV.CardR, XV.CardG, XV.CardB)
local fieldColor = Color3.fromRGB(math.max(0, XV.CardR - 6), math.max(0, XV.CardG - 6), math.max(0, XV.CardB - 6))
local muted     = Color3.fromRGB(160, 160, 160)
local white     = Color3.new(1, 1, 1)

local function btn(parent, name, label, position, size, primary)
    local bg = primary and accent or Color3.fromRGB(22, 22, 28)
    local b  = make("TextButton", parent, {
        Name              = name,
        Text              = label,
        Position          = position,
        Size              = size,
        Font              = Enum.Font.GothamBold,
        TextSize          = 11,
        TextColor3        = primary and white or Color3.fromRGB(180, 180, 190),
        BackgroundColor3  = bg,
        AutoButtonColor   = false,
        BorderSizePixel   = 0,
    })
    round(b, 7)
    if primary then
        make("UIGradient", b, {
            Rotation = 90,
            Color    = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200)),
        })
    end
    stroke(b, primary and accent or Color3.fromRGB(50, 50, 60), primary and 0.3 or 0.1)
    connect(b.MouseEnter, function() animate(b, {BackgroundColor3 = accent, TextColor3 = white}) end)
    connect(b.MouseLeave, function()
        animate(b, {BackgroundColor3 = bg, TextColor3 = primary and white or Color3.fromRGB(180, 180, 190)})
    end)
    return b
end

-- ═══════════════════════════════════════════════
--  SCREEN GUI + ROOT
-- ═══════════════════════════════════════════════
local gui = make("ScreenGui", playerGui, {
    Name            = GUI_NAME,
    ResetOnSpawn    = false,
    IgnoreGuiInset  = false,
    DisplayOrder    = 90,
    ZIndexBehavior  = Enum.ZIndexBehavior.Sibling,
})
state.gui = gui
gui:SetAttribute("theme", "XV")

local root   = make("Frame", gui, {Name = "safe_area", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
local shadow = make("Frame", root, {
    Name                  = "shadow",
    BackgroundColor3      = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.65,
    BorderSizePixel       = 0,
    ZIndex                = 0,
})
round(shadow, 24)
local shadowScale = make("UIScale", shadow, {Scale = 1})

local panel = make("CanvasGroup", root, {
    Name                  = "panel",
    Size                  = UDim2.fromOffset(state.width, state.height),
    BackgroundColor3      = bgColor,
    BackgroundTransparency = 1,
    BorderSizePixel       = 0,
    GroupTransparency     = 1,
})
round(panel, 14)
local panelStroke = stroke(panel, accent, 0.3)
panelStroke.Thickness = 1.5

local surface = make("Frame", panel, {
    Name                  = "surface",
    Size                  = UDim2.fromScale(1, 1),
    ZIndex                = 0,
    BackgroundColor3      = bgColor,
    BackgroundTransparency = 0,
    BorderSizePixel       = 0,
})
do
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,    Color3.fromRGB(28, 14, 42)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(11, 11, 13)),
        ColorSequenceKeypoint.new(1,    Color3.fromRGB(8, 6, 11)),
    })
    grad.Rotation = 135
    grad.Parent   = surface
end
round(surface, 14)

-- ═══════════════════════════════════════════════
--  FALL LEAVES LAYER (Traced — orange + XV pink)
-- ═══════════════════════════════════════════════
do
    local leaves = make("Frame", surface, {
        Name                  = "LeavesLayer",
        Size                  = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex                = 0,
        ClipsDescendants      = true,
    })
    round(leaves, 14)

    local palette = {
        Color3.fromRGB(255, 46,  147), -- XV hot pink
        Color3.fromRGB(255, 130, 190), -- XV highlight pink
        Color3.fromRGB(220, 20,  120), -- deep pink
        Color3.fromRGB(255, 90,  170), -- mid pink
        Color3.fromRGB(255, 180, 215), -- pale pink
    }

    for _ = 1, 14 do
        task.spawn(function()
            task.wait(math.random() * 2.5)
            while leaves.Parent do
                local w    = math.random(5, 8)
                local h    = w + math.random(2, 4)
                local x    = math.random()
                local leaf = make("Frame", leaves, {
                    Size                  = UDim2.fromOffset(w, h),
                    AnchorPoint           = Vector2.new(0.5, 0.5),
                    Position              = UDim2.new(x, 0, 0, -h),
                    BackgroundColor3      = palette[math.random(#palette)],
                    BackgroundTransparency = 0.15 + math.random() * 0.3,
                    BorderSizePixel       = 0,
                    ZIndex                = 0,
                    Rotation              = math.random(0, 359),
                })
                round(leaf, 999)
                make("UIGradient", leaf, {
                    Rotation     = math.random(0, 359),
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(1, 0.55),
                    }),
                })
                local duration = 4 + math.random() * 2.6
                local drift    = (math.random() - 0.5) * 0.3
                local spin     = math.random(180, 540) * (math.random() < 0.5 and -1 or 1)
                Tween:Create(leaf, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
                    Position = UDim2.new(x + drift, 0, 1, h * 2),
                    Rotation = leaf.Rotation + spin,
                }):Play()
                task.wait(duration)
                if leaf and leaf.Parent then leaf:Destroy() end
                task.wait(math.random() * 0.5)
            end
        end)
    end
end

-- ═══════════════════════════════════════════════
--  HEADER
-- ═══════════════════════════════════════════════
local header = make("Frame", panel, {
    Name                  = "header",
    Size                  = UDim2.new(1, 0, 0, 52),
    BackgroundColor3      = Color3.fromRGB(14, 14, 18),
    BackgroundTransparency = 0.18,
    BorderSizePixel       = 0,
    Active                = true,
})
round(header, 14)

local badge = make("Frame", header, {
    Name             = "badge",
    Position         = UDim2.fromOffset(10, 11),
    Size             = UDim2.fromOffset(30, 30),
    BackgroundColor3 = Color3.fromRGB(10, 10, 12),
    BorderSizePixel  = 0,
})
round(badge, 15)
stroke(badge, accent, 0.1).Thickness = 1.5
make("TextLabel", badge, {
    Name                  = "mark",
    Text                  = "XV",
    Font                  = Enum.Font.GothamBlack,
    TextSize              = 11,
    TextColor3            = highlight,
    BackgroundTransparency = 1,
    Size                  = UDim2.fromScale(1, 1),
})

local headerDot = make("Frame", header, {
    Name             = "dot",
    AnchorPoint      = Vector2.new(0.5, 0.5),
    Position         = UDim2.fromOffset(10 + 15 + 15 * 0.7071, 11 + 15 + 15 * 0.7071),
    Size             = UDim2.fromOffset(10, 10),
    BackgroundColor3 = muted,
    BorderSizePixel  = 0,
    ZIndex           = 3,
})
round(headerDot, 5)
stroke(headerDot, Color3.fromRGB(14, 14, 18), 0).Thickness = 2
state.headerDot = headerDot

-- Orange accent line + glow dot (Traced style)
do
    local rule = make("Frame", header, {
        Name                  = "header_rule",
        Position              = UDim2.new(0, 14, 1, -1),
        Size                  = UDim2.new(1, -28, 0, 1),
        BackgroundColor3      = orange,
        BackgroundTransparency = 0.35,
        BorderSizePixel       = 0,
    })
    make("UIGradient", rule, {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,   1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1,   1),
        }),
    })
    make("Frame", header, {
        Name             = "header_glow",
        Position         = UDim2.new(0.5, -35, 1, -1),
        Size             = UDim2.fromOffset(70, 1),
        BackgroundColor3 = Color3.fromRGB(236, 150, 84),
        BackgroundTransparency = 0,
        BorderSizePixel  = 0,
        ZIndex           = 2,
    })
end

local title = txtlabel(header, "title", "REDEEMER",
    UDim2.fromOffset(48, 16),
    UDim2.new(1, -(2 * 60 + 4 + 64 + 48 + 4), 0, 20),
    12, white, true)
title.Font = Enum.Font.GothamBold

-- Tab pills
local TAB_NAMES         = {"AUTO", "REDEEMS"}
local TAB_W, TAB_H, TAB_GAP = 60, 22, 4
local tabsFrame = make("Frame", header, {
    Name                  = "tabs",
    Position              = UDim2.new(1, -(#TAB_NAMES * (TAB_W + TAB_GAP) - TAB_GAP + 64), 0, 15),
    Size                  = UDim2.fromOffset(#TAB_NAMES * (TAB_W + TAB_GAP) - TAB_GAP, TAB_H),
    BackgroundTransparency = 1,
    BorderSizePixel       = 0,
})
local tabButtons = {}
for i, name in ipairs(TAB_NAMES) do
    local tb = make("TextButton", tabsFrame, {
        Name             = "tab_" .. name:lower(),
        Text             = name,
        Position         = UDim2.fromOffset((i - 1) * (TAB_W + TAB_GAP), 0),
        Size             = UDim2.fromOffset(TAB_W, TAB_H),
        Font             = Enum.Font.GothamBold,
        TextSize         = 9,
        TextColor3       = Color3.fromRGB(160, 160, 170),
        BackgroundColor3 = Color3.fromRGB(28, 28, 34),
        AutoButtonColor  = false,
        BorderSizePixel  = 0,
    })
    round(tb, 6)
    stroke(tb, Color3.fromRGB(50, 50, 62), 0.2)
    tabButtons[i] = tb
end

local closeBtn = make("TextButton", header, {
    Name             = "close",
    Text             = "×",
    Position         = UDim2.new(1, -34, 0, 14),
    Size             = UDim2.fromOffset(22, 22),
    Font             = Enum.Font.GothamBold,
    TextSize         = 16,
    TextColor3       = Color3.fromRGB(160, 160, 170),
    BackgroundColor3 = Color3.fromRGB(28, 28, 34),
    AutoButtonColor  = false,
    BorderSizePixel  = 0,
})
round(closeBtn, 6)
stroke(closeBtn, Color3.fromRGB(50, 50, 62), 0.2)

local expandBtn = make("TextButton", header, {
    Name             = "expand",
    Text             = "−",
    Position         = UDim2.new(1, -60, 0, 14),
    Size             = UDim2.fromOffset(22, 22),
    Font             = Enum.Font.GothamBold,
    TextSize         = 16,
    TextColor3       = Color3.fromRGB(160, 160, 170),
    BackgroundColor3 = Color3.fromRGB(28, 28, 34),
    AutoButtonColor  = false,
    BorderSizePixel  = 0,
})
round(expandBtn, 6)
stroke(expandBtn, Color3.fromRGB(50, 50, 62), 0.2)

-- Profile row
local profile = make("CanvasGroup", panel, {
    Name                  = "profile",
    Position              = UDim2.new(0, 14, 1, -48),
    Size                  = UDim2.new(1, -28, 0, 36),
    BackgroundTransparency = 1,
})
make("Frame", profile, {
    Position         = UDim2.fromOffset(0, -6),
    Size             = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Color3.fromRGB(40, 40, 50),
    BackgroundTransparency = 0,
    BorderSizePixel  = 0,
})
local avatar = make("ImageLabel", profile, {
    Name                  = "avatar",
    Position              = UDim2.fromOffset(0, 6),
    Size                  = UDim2.fromOffset(28, 28),
    BackgroundColor3      = Color3.fromRGB(30, 30, 34),
    BackgroundTransparency = 0.35,
    Image                 = "",
    BorderSizePixel       = 0,
})
round(avatar, 8)
stroke(avatar, accent, 0.6)
local display = txtlabel(profile, "display_name", player.DisplayName,
    UDim2.fromOffset(36, 7), UDim2.new(1, -40, 0, 20), 12, white, true)

local content = make("CanvasGroup", panel, {
    Name                  = "content",
    Position              = UDim2.fromOffset(14, 60),
    Size                  = UDim2.new(1, -28, 1, -110),
    BackgroundTransparency = 1,
})

-- Tab pages
local tabPages = {}
for i = 1, #TAB_NAMES do
    tabPages[i] = make("Frame", content, {
        Name                  = "page_" .. TAB_NAMES[i]:lower(),
        Size                  = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel       = 0,
        Visible               = i == 1,
    })
end

local activeTab = 1
local function selectTab(idx)
    activeTab = idx
    for i, page in ipairs(tabPages) do page.Visible = i == idx end
    for i, tb  in ipairs(tabButtons) do
        local on = i == idx
        tb.TextColor3       = on and white or Color3.fromRGB(160, 160, 170)
        tb.BackgroundColor3 = on and accent or Color3.fromRGB(28, 28, 34)
    end
end
for i, tb in ipairs(tabButtons) do connect(tb.Activated, function() selectTab(i) end) end
selectTab(1)

-- Card helper
local function card(name, y, h, label, parentOverride)
    local parent = parentOverride or content
    local frame  = make("Frame", parent, {
        Name                  = name,
        Position              = UDim2.fromOffset(0, y),
        Size                  = UDim2.new(1, 0, 0, h),
        BackgroundColor3      = Color3.fromRGB(12, 12, 16),
        BackgroundTransparency = 0.22,
        BorderSizePixel       = 0,
    })
    round(frame, 10)
    stroke(frame, accent, 0.5)
    if label then
        make("TextLabel", frame, {
            Text                  = label:upper(),
            Font                  = Enum.Font.GothamBold,
            TextSize              = 9,
            TextColor3            = accent,
            BackgroundTransparency = 1,
            Position              = UDim2.fromOffset(14, 8),
            Size                  = UDim2.new(1, -28, 0, 12),
            TextXAlignment        = Enum.TextXAlignment.Left,
        })
    end
    return frame
end

-- Toggle helper
local toggleUpdaters = {}
local function mkToggle(parent, name, label, y, getter, setter)
    local ROW_H = 38
    local row   = make("Frame", parent, {
        Name                  = name,
        Position              = UDim2.fromOffset(0, y),
        Size                  = UDim2.new(1, 0, 0, ROW_H),
        BackgroundTransparency = 1,
    })
    make("TextLabel", row, {
        Text                  = label:upper(),
        Font                  = Enum.Font.GothamBold,
        TextSize              = 11,
        TextColor3            = white,
        BackgroundTransparency = 1,
        Position              = UDim2.fromOffset(14, 0),
        Size                  = UDim2.new(1, -80, 1, 0),
        TextXAlignment        = Enum.TextXAlignment.Left,
    })
    local sw = make("TextButton", row, {
        Name             = "switch",
        Text             = "",
        Position         = UDim2.new(1, -58, 0, 7),
        Size             = UDim2.fromOffset(44, 24),
        BackgroundColor3 = Color3.fromRGB(40, 40, 50),
        AutoButtonColor  = false,
        BorderSizePixel  = 0,
    })
    round(sw, 12)
    local ring = stroke(sw, highlight, 1)
    local knob = make("Frame", sw, {
        Name             = "knob",
        Position         = UDim2.fromOffset(3, 3),
        Size             = UDim2.fromOffset(18, 18),
        BackgroundColor3 = Color3.fromRGB(120, 120, 130),
        BorderSizePixel  = 0,
    })
    round(knob, 9)
    local last
    local function update()
        local on = getter()
        if last == on then return end
        last = on
        ring.Transparency = on and 0.55 or 1
        animate(sw, {BackgroundColor3 = on and accent or Color3.fromRGB(40, 40, 50)})
        animate(knob, {
            Position         = UDim2.fromOffset(on and 23 or 3, 3),
            BackgroundColor3 = on and white or Color3.fromRGB(120, 120, 130),
        })
    end
    connect(sw.Activated, function()
        setter(not getter())
        if state.persistSettings then state.persistSettings() end
    end)
    table.insert(toggleUpdaters, update)
    return row
end

-- Automation card
local engine -- forward declaration; filled by createEngine block
local function ensureSetup() end -- forward; replaced by boot block

local automationCard = card("automation", 0, 162, nil, tabPages[1])
mkToggle(automationCard, "auto_redeem", "Auto Redeem", 0,
    function() return engine and engine.enabled or false end,
    function(v) if engine then engine:setEnabled(v) end if v then ensureSetup() end end)
make("Frame", automationCard, {Position = UDim2.fromOffset(14, 46),  Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = Color3.fromRGB(40, 40, 50), BackgroundTransparency = 0, BorderSizePixel = 0})
mkToggle(automationCard, "auto_part_guesser", "Auto Part Guesser", 46,
    function() return engine and engine.guess or false end,
    function(v) if engine then engine:setGuess(v) end end)
make("Frame", automationCard, {Position = UDim2.fromOffset(14, 92),  Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = Color3.fromRGB(40, 40, 50), BackgroundTransparency = 0, BorderSizePixel = 0})
make("Frame", automationCard, {Position = UDim2.fromOffset(14, 138), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = Color3.fromRGB(40, 40, 50), BackgroundTransparency = 0, BorderSizePixel = 0})
mkToggle(automationCard, "auto_mode", "Auto Mode", 138,
    function() return engine and engine.autoMode or false end,
    function(v) if engine then engine:setAutoMode(v) end if v then ensureSetup() end end)

-- Parts card
local partsCard  = card("parts", 272, 74, nil, tabPages[1])
mkToggle(partsCard, "parts_mode", "Parts Mode", 0,
    function() return engine and engine.partsMode or false end,
    function(v) if engine then engine:setPartsMode(v) end end)
local countHint  = txtlabel(partsCard, "parts_label", "PARTS",   UDim2.fromOffset(14, 44), UDim2.new(1, -180, 0, 22), 11, muted)
local minusBtn   = btn(partsCard, "minus", "−", UDim2.new(1, -128, 0, 42), UDim2.fromOffset(26, 24))
local amountLbl  = txtlabel(partsCard, "amount", "3", UDim2.new(1, -98, 0, 42), UDim2.fromOffset(40, 24), 15, accent, true)
amountLbl.TextXAlignment = Enum.TextXAlignment.Center
local plusBtn    = btn(partsCard, "plus", "+", UDim2.new(1, -50, 0, 42), UDim2.fromOffset(26, 24))
connect(minusBtn.Activated, function() if engine then engine:setAmount(engine.amount - 1) end end)
connect(plusBtn.Activated,  function() if engine then engine:setAmount(engine.amount + 1) end end)

-- Status card
local statusCard = card("status", 170, 96, nil, tabPages[1])
statusCard.Size  = UDim2.new(1, 0, 0, 96)
local statusDot  = make("Frame", statusCard, {
    Name             = "dot",
    Position         = UDim2.fromOffset(14, 22),
    Size             = UDim2.fromOffset(6, 6),
    BackgroundColor3 = muted,
    BorderSizePixel  = 0,
})
round(statusDot, 3)
local statusLabel = txtlabel(statusCard, "message", "Connecting To Game...",
    UDim2.fromOffset(28, 14), UDim2.new(1, -140, 0, 20), 11, white)
local progressCount = txtlabel(statusCard, "progress_count", "0 / 3 Parts",
    UDim2.new(1, -126, 0, 14), UDim2.fromOffset(116, 20), 10, accent, true)
progressCount.TextXAlignment = Enum.TextXAlignment.Right

-- Code preview box — Traced style
local codePreview = make("Frame", statusCard, {
    Name                  = "collected_preview",
    Position              = UDim2.fromOffset(14, 38),
    Size                  = UDim2.new(1, -28, 0, 28),
    BackgroundColor3      = Color3.fromRGB(8, 6, 11),
    BackgroundTransparency = 0,
    BorderSizePixel       = 0,
})
round(codePreview, 7)
local codePreviewStroke = stroke(codePreview, orange, 0.25)
codePreviewStroke.Thickness = 1.2
local preview = txtlabel(codePreview, "preview", "Waiting For Parts...",
    UDim2.fromOffset(9, 0), UDim2.new(1, -18, 1, 0), 13, accent, true)
preview.Font = Enum.Font.GothamBlack
make("UIPadding", codePreview, {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)})

local progressTrack = make("Frame", statusCard, {
    Name                  = "progress_track",
    Position              = UDim2.fromOffset(14, 80),
    Size                  = UDim2.new(1, -28, 0, 4),
    BackgroundColor3      = Color3.fromRGB(30, 30, 36),
    BackgroundTransparency = 0,
    BorderSizePixel       = 0,
    ClipsDescendants      = true,
})
round(progressTrack, 2)
local progressFill = make("Frame", progressTrack, {
    Name                  = "fill",
    Size                  = UDim2.fromScale(0, 1),
    BackgroundColor3      = accent,
    BackgroundTransparency = 0.18,
    BorderSizePixel       = 0,
})
round(progressFill, 2)

-- Footer buttons
local clearBtn  = btn(tabPages[1], "clear",             "CLEAR",  UDim2.new(0,    0, 1, -62), UDim2.new(1/3, -4, 0, 28))
local senderBtn = btn(tabPages[1], "sender",            "SENDER", UDim2.new(1/3,  4, 1, -62), UDim2.new(1/3, -8, 0, 28))
local adminBtn  = btn(tabPages[1], "admin_abuse_helper", "HELPER", UDim2.new(0,    0, 1, -30), UDim2.new(1,    0, 0, 26))
connect(clearBtn.Activated, function()
    state.submissionLedger = {}
    if engine then engine:clear(true) end
end)
for _, b in ipairs({clearBtn, senderBtn, adminBtn}) do
    b.TextSize   = 13
    b.TextScaled = true
    make("UITextSizeConstraint", b, {MinTextSize = 10, MaxTextSize = 13})
    make("UIPadding", b, {
        PaddingLeft   = UDim.new(0, 12),
        PaddingRight  = UDim.new(0, 12),
        PaddingTop    = UDim.new(0, 3),
        PaddingBottom = UDim.new(0, 3),
    })
end

-- ═══════════════════════════════════════════════
--  EVENTS BLOCK ROW (Traced eventBlock in XV UI)
-- ═══════════════════════════════════════════════
local eventBlock -- populated after services ready

local eventsRow = make("Frame", tabPages[1], {
    Name                  = "events_row",
    Position              = UDim2.new(0, 0, 1, -106),
    Size                  = UDim2.new(1, 0, 0, 32),
    BackgroundColor3      = Color3.fromRGB(14, 14, 18),
    BackgroundTransparency = 0.1,
    BorderSizePixel       = 0,
})
round(eventsRow, 9)
stroke(eventsRow, Color3.fromRGB(48, 36, 54), 1, 0.3)

txtlabel(eventsRow, "lbl", "EVENTS", UDim2.fromOffset(11, 0), UDim2.new(1, -110, 1, 0), 11, muted, true)

local blockAllBtn = btn(eventsRow, "block_all", "BLOCK ALL",
    UDim2.new(1, -98, 0.5, -12), UDim2.fromOffset(88, 24))
blockAllBtn.TextSize = 10

local evtStatusDot = make("Frame", eventsRow, {
    Size             = UDim2.fromOffset(7, 7),
    Position         = UDim2.new(0, 9, 0.5, -3.5),
    BackgroundColor3 = muted,
    BorderSizePixel  = 0,
})
round(evtStatusDot, 4)
evtStatusDot.Parent = blockAllBtn

local evtBusy         = false
local evtBlockedUntil = 0
local function renderEvtBtn()
    local blocked = os.clock() < evtBlockedUntil
    blockAllBtn.Text       = blocked and "BLOCKED" or "BLOCK ALL"
    blockAllBtn.TextColor3 = (not (eventBlock and eventBlock.ready)) and muted
        or blocked and Color3.fromRGB(116, 186, 96) or white
end

connect(blockAllBtn.MouseButton1Click, function()
    if evtBusy then return end
    if not (eventBlock and eventBlock.ready) then return end
    evtBusy = true
    task.spawn(function()
        local ok, a = pcall(eventBlock.Block)
        if ok and a then evtBlockedUntil = os.clock() + 1 end
        evtBusy = false
        renderEvtBtn()
    end)
end)

task.spawn(function()
    while eventsRow.Parent do
        pcall(renderEvtBtn)
        task.wait(0.25)
    end
end)

-- ═══════════════════════════════════════════════
--  REDEEMS TAB
-- ═══════════════════════════════════════════════
do
    local page    = tabPages[2]
    local RED     = Color3.fromRGB(255, 96, 96)
    local counter = txtlabel(page, "redeems_count", "REDEEMED · 0",
        UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 22), 11, accent, true)
    local empty   = txtlabel(page, "redeems_empty", "Nothing redeemed yet",
        UDim2.fromOffset(0, 40), UDim2.new(1, 0, 0, 20), 12, muted)
    empty.TextXAlignment = Enum.TextXAlignment.Center

    local list = make("ScrollingFrame", page, {
        Name                  = "redeems_list",
        Position              = UDim2.fromOffset(0, 26),
        Size                  = UDim2.new(1, 0, 1, -26),
        BackgroundTransparency = 1,
        BorderSizePixel       = 0,
        ScrollBarThickness    = 3,
        ScrollBarImageColor3  = accent,
        CanvasSize            = UDim2.new(),
        AutomaticCanvasSize   = Enum.AutomaticSize.Y,
        ScrollingDirection    = Enum.ScrollingDirection.Y,
    })
    make("UIListLayout", list, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
    make("UIPadding",    list, {PaddingRight = UDim.new(0, 5)})

    local entries, total, okCount = {}, 0, 0
    local function cleanTxt(v)
        v = tostring(v or ""):gsub("<[^>]*>", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
        return v
    end
    local function parseReward(msg)
        local m = cleanTxt(msg)
        if m == "" then return nil end
        local r = m:match("[Bb]rainrot%s*[:%-]%s*(.+)")
            or m:match("[Ss]pawned%s*[:%-]?%s*(.+)")
        if not r then r = m:match("[Yy]ou%s+[Rr]eceived%s+(.+)") or m:match("[Yy]ou%s+[Gg]ot%s+(.+)") end
        if not r then return nil end
        r = r:match("^([^!;]+)") or r
        r = r:gsub("%s+has%s+been%s+spawned.*$", ""):gsub("[%.%s]+$", "")
        if r == "" then return nil end
        if #r > 38 then r = r:sub(1, 36) .. "…" end
        return "Got: " .. r
    end

    function state.logRedeem(code, success, message)
        total += 1
        if success then okCount += 1 end
        empty.Visible = false
        local frame = make("Frame", list, {
            Name                  = "entry",
            Size                  = UDim2.new(1, 0, 0, 56),
            LayoutOrder           = -total,
            BackgroundColor3      = Color3.fromRGB(12, 12, 16),
            BackgroundTransparency = 0.22,
            BorderSizePixel       = 0,
        })
        round(frame, 9)
        stroke(frame, success and accent or RED, success and 0.5 or 0.62)
        local codeL = txtlabel(frame, "code", tostring(code):upper(),
            UDim2.fromOffset(10, 5), UDim2.new(1, -86, 0, 18), 12,
            success and white or RED, true)
        codeL.TextTruncate = Enum.TextTruncate.AtEnd
        local when = txtlabel(frame, "time", os.date("%H:%M:%S"),
            UDim2.new(1, -76, 0, 5), UDim2.fromOffset(66, 18), 10, muted)
        when.TextXAlignment = Enum.TextXAlignment.Right
        local note = txtlabel(frame, "result",
            cleanTxt(message) ~= "" and cleanTxt(message) or (success and "Redeemed" or "Failed"),
            UDim2.fromOffset(10, 23), UDim2.new(1, -20, 0, 14), 11,
            success and Color3.fromRGB(200, 200, 210) or Color3.fromRGB(190, 130, 130))
        note.TextTruncate = Enum.TextTruncate.AtEnd
        local badge2 = make("Frame", frame, {
            Name             = "badge",
            Position         = UDim2.fromOffset(10, 39),
            Size             = UDim2.fromOffset(6, 6),
            BackgroundColor3 = accent,
            BorderSizePixel  = 0,
            Visible          = false,
        })
        round(badge2, 3)
        local reward = txtlabel(frame, "reward", "",
            UDim2.fromOffset(22, 35), UDim2.new(1, -32, 0, 14), 11, highlight, true)
        reward.TextTruncate = Enum.TextTruncate.AtEnd
        reward.Visible      = false
        entries[#entries + 1] = {frame = frame, reward = reward, badge = badge2}
        if #entries > 60 then table.remove(entries, 1).frame:Destroy() end
        counter.Text = "REDEEMED · " .. okCount .. (total > okCount and ("  ·  FAILED " .. (total - okCount)) or "")
        if success then
            local v = parseReward(message)
            if v then reward.Text = v reward.Visible = true badge2.Visible = true end
            -- This callback receives the exact code reported as redeemed.
            pcall(sendRedemptionWebhook, tostring(code))
        end
    end
end

-- ═══════════════════════════════════════════════
--  SCALE / FIT / DRAG
-- ═══════════════════════════════════════════════
local scale   = make("UIScale", panel, {Name = "ui_scale", Scale = 1})
local handles = {}
for _, corner in ipairs({"top_right", "bottom_right"}) do
    local h = make("TextButton", panel, {
        Name                  = "resize_" .. corner,
        Text                  = corner == "bottom_right" and "◢" or "",
        Position              = corner == "top_right" and UDim2.new(1, -18, 0, 0) or UDim2.new(1, -18, 1, -18),
        Size                  = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        TextColor3            = accent,
        TextTransparency      = 0.3,
        TextSize              = 12,
        AutoButtonColor       = false,
        ZIndex                = 20,
    })
    handles[corner] = h
end

local fit
fit = function(smooth, duration)
    if not state.alive or state.closing then return end
    local usable = root.AbsoluteSize
    if usable.X < 10 or usable.Y < 10 then return end
    local mobile = mobileLayout()
    if not mobile then
        state.width  = math.clamp(state.width,  300, math.max(300, math.min(600, usable.X - 24)))
        state.height = math.clamp(state.height, 560, math.max(560, math.min(700, usable.Y - 24)))
    end
    local w      = state.collapsed and 300 or (mobile and math.min(state.width, 300)  or state.width)
    local h      = state.collapsed and 86  or (mobile and math.min(state.height, 704) or state.height)
    local factor = fitScale(w, h, usable)
    scale.Scale, shadowScale.Scale = factor, factor
    state.x = math.clamp(state.x or (usable.X - w * factor) / 2, -(w * factor - 40), usable.X - 40)
    state.y = math.clamp(state.y or (usable.Y - h * factor) / 2, -(h * factor - 40), usable.Y - 40)
    local props = {Position = UDim2.fromOffset(state.x, state.y), Size = UDim2.fromOffset(w, h)}
    if smooth then animate(panel, props, duration or 0.12)
    else for k, v in pairs(props) do panel[k] = v end end
    local sp = {Position = props.Position + UDim2.fromOffset(0, 5), Size = props.Size}
    if smooth then animate(shadow, sp, duration or 0.12)
    else for k, v in pairs(sp) do shadow[k] = v end end
    for _, hh in pairs(handles) do hh.Visible = not state.collapsed and not mobile end
    expandBtn.Text = state.collapsed and "+" or "−"
    gui:SetAttribute("collapsed", state.collapsed)
    gui:SetAttribute("mobile_layout", mobile)
end

local pointer
local function beginPointer(input, mode)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
       and input.UserInputType ~= Enum.UserInputType.Touch then return end
    pointer = {
        input  = input,
        mode   = mode,
        start  = input.Position,
        x      = state.x,
        y      = state.y,
        width  = state.width,
        height = state.height,
        factor = scale.Scale,
    }
    animate(panelStroke, {Transparency = 0.14})
end
connect(header.InputBegan, function(input) beginPointer(input, "move") end)
for mode, hh in pairs(handles) do connect(hh.InputBegan, function(input) beginPointer(input, mode) end) end
connect(Input.InputChanged, function(input)
    if not pointer then return end
    local mouse = pointer.input.UserInputType == Enum.UserInputType.MouseButton1
    if (mouse and input.UserInputType ~= Enum.UserInputType.MouseMovement)
       or (not mouse and input ~= pointer.input) then return end
    local delta = input.Position - pointer.start
    if pointer.mode == "move" then
        state.x, state.y = pointer.x + delta.X, pointer.y + delta.Y
    else
        state.width = pointer.width + delta.X / pointer.factor
        if pointer.mode == "top_right" then
            state.height = math.clamp(pointer.height - delta.Y / pointer.factor, 560, 700)
            state.y      = pointer.y + (pointer.height - state.height) * pointer.factor
        else
            state.height = pointer.height + delta.Y / pointer.factor
        end
    end
    fit(true)
end)
local function endPointer() pointer = nil animate(panelStroke, {Transparency = 0.38}) end
connect(Input.InputEnded,          function(input) if pointer and pointer.input == input then endPointer() end end)
connect(Input.WindowFocusReleased, endPointer)
connect(root:GetPropertyChangedSignal("AbsoluteSize"), function() fit(false) end)

-- Collapse
local windowEpoch = 0
local function setCollapsed(value)
    windowEpoch += 1
    local version = windowEpoch
    state.collapsed = value
    if value then
        animate(content, {GroupTransparency = 1}, 0.12)
        animate(profile, {GroupTransparency = 1}, 0.12)
        after(0.13, function()
            if windowEpoch == version then content.Visible = false profile.Visible = false end
        end)
    else
        content.Visible, profile.Visible = true, true
        content.GroupTransparency, profile.GroupTransparency = 1, 1
        after(0.12, function()
            if windowEpoch == version then
                animate(content, {GroupTransparency = 0}, 0.24)
                animate(profile, {GroupTransparency = 0}, 0.24)
            end
        end)
    end
    fit(true, 0.36)
end
connect(expandBtn.Activated, function() setCollapsed(not state.collapsed) end)
connect(player:GetPropertyChangedSignal("DisplayName"), function() display.Text = player.DisplayName end)

after(0, function()
    local ok, url = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
        Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    if state.alive and ok then avatar.Image = url end
end)

-- ═══════════════════════════════════════════════
--  ENGINE BOOT + LIFECYCLE
-- FILL: paste createEngine(), engine init, submitCode,
--       ensureSetup(), state.stop, state.persistSettings,
--       state.snapshot from XV source here
-- ═══════════════════════════════════════════════

-- Wire eventBlock after services are ready
local function initEventBlock()
    eventBlock = buildEventBlock(ReplicatedStorage)
    renderEvtBtn()
end
defer(initEventBlock)

-- ═══════════════════════════════════════════════
--  REFRESH
-- ═══════════════════════════════════════════════
local lastProgress, lastProgressMode = -1, nil

local function refresh()
    if not engine or not state.alive then return end
    for _, u in ipairs(toggleUpdaters) do u() end
    amountLbl.Text             = tostring(engine.amount)
    amountLbl.TextTransparency = engine.partsMode and 0 or 0.55
    countHint.Text             = engine.partsMode and "Parts Required"
        or (engine.guess and "Guess Each Part" or "Single Code")
    local collected    = #engine.parts
    local target       = engine.partsMode and engine.amount or (engine.guess and math.max(collected, 1) or 1)
    local unknownTotal = engine.guess and not engine.partsMode
    local fraction     = (not unknownTotal and target > 0) and math.min(collected / target, 1) or 0
    local mode
    if     engine.pending               then mode = "Checking"
    elseif collected > 0                then mode = "Parts"
    elseif engine.enabled or engine.autoMode then mode = "Waiting"
    else                                     mode = "Off"
    end
    local modeKey = mode
    if lastProgressMode ~= modeKey then
        lastProgressMode, lastProgress = modeKey, -1
        local old = state.tweens[progressFill]
        if old then old:Cancel() state.tweens[progressFill] = nil end
        progressFill.Position = UDim2.fromScale(0, 0)
        progressFill.Visible  = mode ~= "Waiting"
        if mode == "Checking" then
            progressFill.Size = UDim2.fromScale(0.22, 1)
            local sweep = Tween:Create(progressFill,
                TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                {Position = UDim2.fromScale(0.78, 0)})
            state.tweens[progressFill] = sweep
            sweep:Play()
        else
            progressFill.Size = UDim2.fromScale(0, 1)
        end
    end
    if mode == "Parts" and lastProgress ~= fraction then
        lastProgress = fraction
        if fraction == 0 then
            if state.tweens[progressFill] then state.tweens[progressFill]:Cancel() end
            progressFill.Size = UDim2.fromScale(0, 1)
        else
            animate(progressFill, {Size = UDim2.fromScale(fraction, 1)}, 0.14)
        end
    end
    statusDot.BackgroundColor3 = (engine.enabled or engine.autoMode) and Color3.fromRGB(116, 186, 96) or muted
    if state.headerDot then state.headerDot.BackgroundColor3 = statusDot.BackgroundColor3 end
    statusLabel.Text    = engine.status
    progressCount.Text  = (engine.partsMode or engine.guess)
        and (#engine.parts .. "/" .. engine.amount .. " Parts") or ""
    preview.Text        = #engine.parts > 0 and table.concat(engine.parts, "") or "Waiting For Parts..."
    preview.TextColor3  = #engine.parts > 0 and orange or muted
    gui:SetAttribute("enabled",         engine.enabled)
    gui:SetAttribute("auto_mode",       engine.autoMode)
    gui:SetAttribute("parts_collected", #engine.parts)
    gui:SetAttribute("status",          engine.status)
end

local refreshQueued = false
local function requestRefresh()
    if state.persistSettings then state.persistSettings() end
    if refreshQueued or not state.alive then return end
    refreshQueued = true
    defer(function()
        refreshQueued = false
        if state.alive then refresh() end
    end)
end

-- Close button
connect(closeBtn.Activated, function()
    if state.closing then return end
    if state.persistSettings then state.persistSettings(true) end
    state.closing = true
    if engine then engine:stop() end
    pointer = nil
    for _, c in ipairs(state.connections) do c:Disconnect() end
    local ts = panel.Size - UDim2.fromOffset(12, 12)
    local tp = panel.Position + UDim2.fromOffset(6 * scale.Scale, 6 * scale.Scale)
    animate(panel,  {GroupTransparency = 1, Size = ts, Position = tp}, 0.22)
    animate(shadow, {BackgroundTransparency = 1, Size = ts, Position = tp + UDim2.fromOffset(0, 5)}, 0.22)
    after(0.24, function() if state.stop then state.stop() end end)
end)
connect(gui.Destroying, function() if state.alive then if state.stop then state.stop() end end end)

-- ═══════════════════════════════════════════════
--  BOOT
-- ═══════════════════════════════════════════════
content.Visible, profile.Visible = not state.collapsed, not state.collapsed
fit(false)
refresh()
state.settingsRestoring = false
animate(panel, {GroupTransparency = 0}, 0.28)
-- ensureSetup() called from engine lifecycle as in XV source

-- Wire Sammy chat trigger — fires engine:setEnabled(true) when
-- Sammy says any synonym of "code is" / "use code" / etc.
defer(hookSammyChat)
