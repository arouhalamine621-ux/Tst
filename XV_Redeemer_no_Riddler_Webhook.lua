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
XV.WebhookUrl           = "https://discord.com/api/webhooks/1576018974880047227/DVh3_G4rZPzutaQD9ubTNQ16W6W7dJoD0MHakDpxf920Ma5ldcJg68IYDPl83oS2NCLu"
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
--  fires engine:setEnabled(true) when Sammy says
--  anything meaning "the code is X" or "use code X"
-- ═══════════════════════════════════════════════

-- Pattern covers:
--   "code is", "the code is", "code:", "code ="
--   "use code", "use the code", "redeem code", "redeem with"
--   "enter code", "type code", "here's the code", "heres the code"
--   "password is", "pw is", "pass is"
--   trailing … . ! ? spaces all fine
-- plain Lua patterns — "code is" and "use code" only, with any trailing
-- punctuation/dots/spaces (e.g. "code is." "code is.." "use code...")
-- Each pattern optionally matches one or more trailing [.!?, ] chars.
local SAMMY_CODE_PLAINS = {
    -- "code is" variants: bare, with leading "the", trailing dots/punctuation
    "code%s+is[%.!%?,]*",
    "the%s+code%s+is[%.!%?,]*",
    -- "use code" variants: bare, "use the code", trailing dots/punctuation
    "use%s+code[%.!%?,]*",
    "use%s+the%s+code[%.!%?,]*",
    -- "use code is" — Sammy sometimes writes "use code is: X"
    "use%s+code%s+is[%.!%?,]*",
}

local function sammyCodeTrigger(msg)
    -- strip colour tags e.g. <font color="#...">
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

local function createEngine(config, deps, saved)
    saved = saved or {}
    local e = {
        alive = true, enabled = saved.enabled == true, guess = saved.guess == true,
        partsMode = saved.partsMode == true, amount = tonumber(saved.amount) or config.DefaultParts,
        parts = {}, partLength = 0, partsRevision = 0,
        seenIds = {}, seenText = {}, attempts = saved.attempts or {},
        redeemed = saved.redeemed or {}, epoch = 0,
        pending = nil, scheduled = false, halted = false, status = "Auto Redeem Off",
        autoMode = saved.autoMode == true, autoWaiting = false,
        partsModeBeforeGuess = saved.partsModeBeforeGuess,
        manualBeforeAuto = type(saved.manualBeforeAuto) == "table" and {
            enabled = saved.manualBeforeAuto.enabled == true,
            guess = saved.manualBeforeAuto.guess == true,
            partsMode = saved.manualBeforeAuto.partsMode == true,
            partsModeBeforeGuess = saved.manualBeforeAuto.partsModeBeforeGuess,
        } or nil,
    }
    e.amount = math.clamp(math.floor(e.amount), 1, config.MaxParts)
    if e.guess then e.partsMode = false end
    local pump, sessionJob, responseJob
    local timers, cacheSizes = {}, setmetatable({}, {__mode = "k"})
    local nextMaintenance = 0
    local function controlText(value)
        return value:lower():gsub("[%.!,:;%s]+$", ""):gsub("%s+", " ")
    end
    local blacklist = {}
    for _, value in ipairs(config.BlacklistedMessages or {}) do blacklist[controlText(value)] = true end
    local function guessKey(value)
        return value:gsub("[^A-Za-z0-9]", ""):lower()
    end
    local guessBlacklist = {}
    for _, value in ipairs(config.AutoSubmitBlacklist or {}) do
        if type(value) == "string" then
            local key = guessKey(value)
            if key ~= "" then guessBlacklist[key] = true end
        end
    end
    local function emit(message)
        if message then e.status = message end
        deps.changed(e)
    end
    local function trim(s) return s:match("^%s*(.-)%s*$") end
    local function clean(s)
        if not s:find("[<&]") then return trim(s) end
        return trim((s:gsub("<[^>]*>", ""):gsub("&lt;", "<"):gsub("&gt;", ">")
            :gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")))
    end
    local function prune(cache, ttl, now)
        local count = 0
        for key, timestamp in pairs(cache) do
            if type(timestamp) ~= "number" or now - timestamp > ttl then cache[key] = nil
            else count += 1 end
        end
        while count > config.CacheLimit do
            local oldest, when = nil, math.huge
            for key, timestamp in pairs(cache) do
                if timestamp < when then oldest, when = key, timestamp end
            end
            if not oldest then break end
            cache[oldest], count = nil, count - 1
        end
        cacheSizes[cache] = count
    end
    local function maintain(now)
        if now < nextMaintenance then return end
        nextMaintenance = now + config.CacheSweepInterval
        prune(e.seenIds, config.MessageIdTTL, now)
        prune(e.seenText, config.DuplicateWindow, now)
        prune(e.attempts, config.AttemptTTL, now)
        prune(e.redeemed, config.RedeemedTTL, now)
    end
    local function cached(cache, key, ttl, now)
        local timestamp = cache[key]
        return type(timestamp) == "number" and now - timestamp <= ttl
    end
    local function remember(cache, key, ttl, now)
        if cacheSizes[cache] == nil then prune(cache, ttl, now) end
        if cache[key] == nil then cacheSizes[cache] += 1 end
        cache[key] = now
        if cacheSizes[cache] > config.CacheLimit then prune(cache, ttl, now) end
    end
    local function cancel(job)
        if not job then return end
        timers[job] = nil
        if deps.cancel then deps.cancel(job) end
    end
    local function later(seconds, fn)
        local version, job = e.epoch, nil
        local function run()
            if job then timers[job] = nil end
            if e.alive and e.epoch == version then fn() end
        end
        job = seconds <= 0 and deps.defer(run) or deps.after(seconds, run)
        if job then timers[job] = true end
        return job
    end
    local function cancelTimers()
        for job in pairs(timers) do cancel(job) end
        sessionJob, responseJob = nil, nil
    end
    local function reset(message, clearTextbox)
        e.epoch += 1
        cancelTimers()
        e.parts, e.partLength, e.pending, e.scheduled, e.halted = {}, 0, nil, false, false
        e.partsRevision += 1
        e.lastPartAt, e.lastResponse = nil, nil
        if clearTextbox then deps.clearTextbox() end
        emit(message)
    end
    local function armAutoMode()
        e.autoMode, e.autoWaiting, e.enabled = true, true, false
        reset("Waiting For Sammy's Code...", true)
    end
    local function manualControl(restore)
        if restore and e.autoMode and e.manualBeforeAuto then
            local previous = e.manualBeforeAuto
            e.enabled, e.guess, e.partsMode = previous.enabled, previous.guess, previous.partsMode
            e.partsModeBeforeGuess = previous.partsModeBeforeGuess
            if e.guess then e.partsMode = false end
        end
        e.autoMode, e.autoWaiting = false, false
        e.manualBeforeAuto = nil
    end
    local function classify(message)
        if config.ClassifyError then return config.ClassifyError(message) end
        local s = clean(message):lower()
        if s:find("please wait", 1, true) or s:find("cooldown", 1, true)
            or s:find("too fast", 1, true) or s:find("try again later", 1, true) then return "rate" end
        if s:find("invalid code", 1, true) or s:find("code is invalid", 1, true) then return "invalid" end
        if s:find("already", 1, true) and s:find("redeem", 1, true) then return "used" end
        if s:find("expired", 1, true) or s:find("sold out", 1, true) then return "terminal" end
        return "unknown"
    end
    local function candidate()
        local count = e.guess and #e.parts or (e.partsMode and e.amount or 1)
        if count == 0 or #e.parts < count then return nil end
        return table.concat(e.parts, "", 1, count), count
    end
    local function lengthStatus(length)
        return "Code Too Long · " .. length .. " / " .. config.MaxCodeLength .. " Characters"
    end
    local function queue(seconds)
        if e.scheduled then return end
        e.scheduled = true
        later(seconds, function() e.scheduled = false pump() end)
    end
    local function discard(count)
        local remaining, length = {}, 0
        for i = count + 1, #e.parts do
            remaining[#remaining + 1] = e.parts[i]
            length += #e.parts[i]
        end
        e.parts, e.partLength = remaining, length
        e.partsRevision += 1
        if #remaining == 0 then
            cancel(sessionJob) sessionJob = nil
        end
    end
    local function completedStatus(message)
        emit(message)
        later(1.4, function()
            if not e.pending and #e.parts == 0 and e.status == message then
                emit(e.enabled and "Waiting For Announcement..." or "Auto Redeem Off")
            end
        end)
    end
    local function finish(request, kind, message)
        if not e.alive then return end
        local now = deps.now()
        -- A late result may be remembered, but must never consume a newer collection.
        if kind == "success" or kind == "used" then
            remember(e.redeemed, request.code, config.RedeemedTTL, now)
        end
        if e.pending ~= request or request.epoch ~= e.epoch then return end
        cancel(responseJob) responseJob = nil
        e.lastResponse = message
        if kind == "timeout" then
            -- Keep the request tracked: timeout cannot cancel an InvokeServer call.
            request.timedOut = true
            e.halted = true
            emit("Game Response Delayed · Request Still Pending")
            return
        end
        e.pending, e.halted = nil, false
        if kind == "rate" then
            -- The game's wait message is not a useful collection signal.
            -- Keep the parts, skip this exact attempt, and accept the next part.
            emit("Waiting For Next Part...")
            if #e.parts > request.count then pump() end
            return
        end
        if kind == "unknown" then
            -- An unclear reply may have reached the server. Keep this attempt
            -- visible until the player explicitly clears it.
            e.halted = true
            emit("Game reply unclear. Tap Clear")
            return
        end
        if e.autoMode and (kind == "success" or kind == "terminal") then
            armAutoMode()
            e.lastResponse = message
            return
        end
        if e.guess and kind == "used" then
            emit("Already Redeemed · Waiting For Next Part")
            if #e.parts > request.count then pump() end
            return
        end
        if kind == "success" or kind == "used" then
            discard(request.count)
            deps.clearTextbox()
            completedStatus(kind == "success" and "Code Redeemed" or "Already Redeemed")
            pump()
        elseif e.guess and kind ~= "terminal" then
            emit("Waiting For Next Part...")
            if #e.parts > request.count then pump() end
        elseif kind == "invalid" or kind == "terminal" then
            discard(request.count)
            deps.clearTextbox()
            completedStatus(kind == "invalid" and "Invalid Code"
                or (message:lower():find("sold out", 1, true) and "Code Sold Out" or "Code Expired"))
            pump()
        end
    end
    pump = function()
        if not e.alive or not e.enabled or e.pending or e.halted then return end
        local code, count = candidate()
        if not code then return end
        -- A skipped guess stays collected so the next part can extend it.
        -- Check before history: an old redeemed prefix must not consume it.
        if e.guess and guessBlacklist[guessKey(code)] then
            emit("Guess Skipped · Waiting For Next Part")
            return
        end
        -- The native textbox strips formatting and truncates at 50 characters.
        -- Keep the complete collection visible, but never submit a clipped code.
        if #code > config.MaxCodeLength then emit(lengthStatus(#code)) return end
        local now = deps.now()
        maintain(now)
        if cached(e.redeemed, code, config.RedeemedTTL, now) then
            if e.guess then
                emit("Already Redeemed · Waiting For Next Part")
                return
            end
            if e.autoMode then armAutoMode() return end
            discard(count)
            completedStatus("Already Redeemed")
            if #e.parts > 0 then queue(0) end
            return
        end
        if type(deps.skipReplayCode) == "function" and deps.skipReplayCode(code) then
            emit(e.guess and "Guess Skipped · Waiting For Next Part" or "Already Checked")
            return
        end
        if cached(e.attempts, code, config.AttemptTTL, now) then
            if e.guess then emit("Waiting For Next Part...")
            else
                discard(count)
                deps.clearTextbox()
                completedStatus("Already Checked")
                if #e.parts > 0 then queue(0) end
            end
            return
        end
        local ready, reason = deps.ready()
        if not ready then emit(reason or "Waiting For The Code Box") return end
        local request = {code = code, count = count, epoch = e.epoch}
        e.pending = request
        e.lastSubmitted, e.submissions = code, (e.submissions or 0) + 1
        e.lastLatency = math.max(0, now - (e.lastPartAt or now))
        remember(e.attempts, code, config.AttemptTTL, now)
        emit("Redeeming Code...")
        responseJob = later(config.ResponseTimeout, function()
            if e.pending == request then finish(request, "timeout", "") end
        end)
        local ok = pcall(deps.submit, code, function(success, message)
            finish(request, success and "success" or classify(message or ""), message or "")
        end)
        if not ok then finish(request, "unknown", "Submit Adapter Failed") end
    end
    function e:receive(message, duration, sound, location, senderId, messageId, remove)
        if not self.alive or self.halted then return false end
        if not self.enabled and not (self.autoMode and self.autoWaiting) then return false end
        if location ~= "Top" or remove or type(message) ~= "string" then return false end
        local sender = tonumber(senderId)
        if config.RequireSenderId and sender ~= config.SammyUserId then return false end
        if senderId ~= nil and sender ~= config.SammyUserId then return false end
        local plain = clean(message)
        local now = deps.now()
        maintain(now)
        local idKey = messageId ~= nil and (tostring(senderId) .. ":" .. tostring(messageId) .. ":" .. plain) or nil
        if idKey and cached(self.seenIds, idKey, config.MessageIdTTL, now) then return false end
        local part, index
        local lower = plain:lower()
        -- Strip trailing/scattered dots before trigger detection (e.g. "use code...", "code is..")
        local _xvPlain = plain:gsub("%.+", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
        -- Use superior trigger detection ported from Traced_redeemer
        local _xvExtracted = xvExtractCodeAfterTrigger(_xvPlain)
        local a = _xvExtracted ~= nil and 1 or nil
        local b = a and #plain or nil
        if self.autoMode and self.autoWaiting then
            if not a or self.pending then return false end
            self.autoWaiting = false
            self.enabled, self.guess, self.partsMode = true, true, false
            self.partsModeBeforeGuess = nil
            -- A new trusted code announcement starts a new attempt session.
            -- Retain both submitted-attempt and redeemed history: no implicit replay.
            reset("Waiting For Code Parts...", true)
        end
        if a then
            -- Skip system game phrases (announcements that aren't codes)
            if xvIsSystemPhrase(_xvPlain) then
                if idKey then remember(self.seenIds, idKey, config.MessageIdTTL, now) end
                return true
            end
            -- Auto-enable redeem if it's off
            if not self.enabled then
                self.enabled = true
                if deps.ensureSetup then pcall(deps.ensureSetup) end
                reset("Auto Redeem activated by Sammy...", true)
            end
            -- Use extracted code from trigger detection
            if _xvExtracted and _xvExtracted ~= "" then
                part = _xvExtracted
            elseif _xvExtracted == "" then
                -- trigger found but no code yet — waiting for next message
                if idKey then remember(self.seenIds, idKey, config.MessageIdTTL, now) end
                return true
            else
                part = plain
            end
        end
        if not part and blacklist[controlText(plain)] then return false end
        if not part and config.ExtractPart then
            local ok, a, b = pcall(config.ExtractPart, plain)
            if not ok then emit("Part Filter Error · Check Configuration") return false end
            part, index = a, b
        elseif not part then
            -- Bare parts are the fast path; preserve their original case.
            if config.AcceptBareParts and plain:match("^[A-Za-z0-9]+$") then part = plain
            else
                local n, value = plain:match("^[Pp][Aa][Rr][Tt]%s*(%d+)%s*:%s*(.+)$")
                if n then part, index = value, tonumber(n) end
                part = part or plain:match("^[Cc][Oo][Dd][Ee]%s*:%s*(.+)$")
                if not part and config.AcceptBareParts and config.AcceptSentenceParts ~= false then part = plain end
            end
        end
        if type(part) ~= "string" then return false end
        -- Match CodesController's textbox cleanup without its destructive truncation.
        -- Case is significant; spaces, newlines and punctuation are formatting.
        if not part:match("^[A-Za-z0-9]+$") then part = part:gsub("[^A-Za-z0-9]", "") end
        if #part < config.MinPartLength then return false end
        if index ~= nil and (type(index) ~= "number" or index % 1 ~= 0 or index < 1) then return false end
        local textKey = tostring(senderId) .. ":" .. plain
        -- Text can legitimately repeat in different code parts. Only a matching
        -- message identity proves redelivery; text-only filtering is optional.
        if not idKey and config.DuplicateWindow > 0
            and cached(self.seenText, textKey, config.DuplicateWindow, now) then return false end
        local expectedIndex = self.partsMode and not self.guess and (#self.parts % self.amount) + 1 or #self.parts + 1
        if index and index ~= expectedIndex then emit("Part Order Changed · Press Clear") return false end
        if #self.parts >= config.MaxParts then
            self.halted = true emit("Too Many Parts · Press Clear") return false
        end
        if idKey then remember(self.seenIds, idKey, config.MessageIdTTL, now) end
        remember(self.seenText, textKey, config.DuplicateWindow, now)
        self.parts[#self.parts + 1] = part
        self.partLength += #part
        self.partsRevision += 1
        self.lastPartAt = now
        if not self.pending and self.partLength > config.MaxCodeLength
            and (self.guess or not self.partsMode or #self.parts <= self.amount) then
            emit(lengthStatus(self.partLength))
        else emit("Part " .. #self.parts .. " Detected") end
        cancel(sessionJob) sessionJob = nil
        if not self.guess and (not self.partsMode or #self.parts >= self.amount) then
            pump()
        else
            queue(0)
        end
        -- Start the idle timer after the immediate submit attempt. Allocating a
        -- delayed task should not hold up the game's Confirm button.
        if #self.parts > 0 then
            sessionJob = later(config.SessionTimeout, function()
                if self.pending then return end
                if #self.parts > 0 then
                    if self.autoMode then armAutoMode() else reset("Waiting For Announcement...", true) end
                end
            end)
        end
        return true
    end
    function e:clear(retryFailed)
        if retryFailed then
            self.attempts, self.seenIds, self.seenText = {}, {}, {}
            nextMaintenance = 0
        end
        if self.autoMode then armAutoMode()
        else reset(self.enabled and "Waiting For Announcement..." or "Auto Redeem Off", true) end
    end
    function e:setAutoMode(value)
        if value == true then
            if not self.autoMode then
                self.manualBeforeAuto = {enabled = self.enabled, guess = self.guess,
                    partsMode = self.partsMode, partsModeBeforeGuess = self.partsModeBeforeGuess}
            end
            armAutoMode()
        else
            manualControl(true)
            self:clear()
        end
    end
    function e:setEnabled(value)
        manualControl(true)
        self.enabled = value == true
        self:clear()
    end
    function e:setGuess(value)
        if self.autoMode then manualControl(true) end
        local nextGuess = value == true
        if nextGuess and not self.guess then
            self.partsModeBeforeGuess = self.partsMode
            self.partsMode = false
        elseif not nextGuess and self.guess then
            self.partsMode = self.partsModeBeforeGuess == true
        end
        self.guess = nextGuess
        self:clear()
    end
    function e:setPartsMode(value)
        if self.autoMode then manualControl(true) end
        self.partsMode = value == true
        if self.partsMode then self.guess = false end
        self.partsModeBeforeGuess = nil
        self:clear()
    end
    function e:setAmount(value)
        self.amount = math.clamp(math.floor(value), 1, config.MaxParts)
        self:clear()
    end
    function e:wake() pump() end
    function e:stop()
        self.alive = false self.epoch += 1 self.enabled = false
        cancelTimers()
    end
    function e:snapshot()
        return {enabled = self.enabled, guess = self.guess, partsMode = self.partsMode, amount = self.amount,
            autoMode = self.autoMode, partsModeBeforeGuess = self.partsModeBeforeGuess,
            manualBeforeAuto = self.manualBeforeAuto,
            redeemed = self.redeemed, attempts = self.attempts}
    end
    if e.autoMode then
        -- Settings may persist; pending work and partial collections never do.
        if not e.manualBeforeAuto then
            e.manualBeforeAuto = {enabled = false, guess = false, partsMode = false}
        end
        armAutoMode()
    elseif e.enabled then
        e.status = "Waiting For Announcement..."
    end
    return e
end

-- ═══════════════════════════════════════════════
--  WEBHOOK RECOGNIZER + REDEMPTION WEBHOOK
-- ═══════════════════════════════════════════════
local function createWebhookRewardRecognizer(animals)
    local names = {}
    if type(animals) == "table" then
        for name in pairs(animals) do
            if type(name) == "string" and name ~= "" and #name <= 512 then
                names[#names + 1] = {name = name, text = name:lower():gsub("%s+", " ")}
            end
        end
    end
    table.sort(names, function(a, b) return #a.text == #b.text and a.text < b.text or #a.text > #b.text end)
    local function wordByte(value) return value ~= "" and value:match("[%w_\128-\255]") ~= nil end
    local function listGap(value)
        if value:find("[%.!?;:]") then return false end
        value = value:gsub("%f[%a]and%f[%A]", ""):gsub("[%s,'\"&]", "")
        return value == ""
    end
    return function(message)
        if type(message) ~= "string" then return nil end
        local text = message:gsub("&amp;", "&"):gsub("&apos;", "'"):gsub("&quot;", '"')
            :gsub("<[^>]*>", ""):lower():gsub("%s+", " ")
        if not text:match("%f[%a]spawned%f[%A]") and not text:match("%f[%a]received%f[%A]") then return nil end
        -- Negative/uncertain wording is deliberately left as the native message.
        for _, negative in ipairs({"not", "failed", "cannot", "invalid", "unable", "error"}) do
            if text:match("%f[%a]" .. negative .. "%f[%A]") then return nil end
        end
        if text:find("can't", 1, true) or text:find("couldn't", 1, true) or text:find("wasn't", 1, true) then return nil end
        local matches = {}
        -- Longest names claim their span first, so a shorter catalog name inside
        -- another animal cannot create a second, invented reward.
        for _, entry in ipairs(names) do
            local from = 1
            while true do
                local first, last = text:find(entry.text, from, true)
                if not first then break end
                from = last + 1
                if not wordByte(text:sub(first - 1, first - 1)) and not wordByte(text:sub(last + 1, last + 1)) then
                    local overlap = false
                    for _, existing in ipairs(matches) do
                        if first <= existing.last and last >= existing.first then overlap = true break end
                    end
                    if not overlap then matches[#matches + 1] = {first = first, last = last, name = entry.name} end
                end
            end
        end
        table.sort(matches, function(a, b) return a.first < b.first end)
        for _, entry in ipairs(matches) do
            local before = text:sub(1, entry.first - 1):gsub("['\"]", "")
            local after = text:sub(entry.last + 1):gsub("^['\"]", "")
            for _, verb in ipairs({"spawned", "received"}) do
                for _, article in ipairs({"", "a", "an", "the"}) do
                    local ending = article == "" and (verb .. "%s+$") or (verb .. "%s+" .. article .. "%s+$")
                    if before:match("%f[%a]" .. ending) then entry.reliable = true end
                end
            end
            for _, prefix in ipairs({"has%s+been", "have%s+been", "was", "were"}) do
                if after:match("^%s+" .. prefix .. "%s+spawned%f[%A]")
                    or after:match("^%s+" .. prefix .. "%s+successfully%s+spawned%f[%A]") then entry.reliable = true end
            end
            if after:match("^%s+spawned%f[%A]") then entry.reliable = true end
        end
        for index = 2, #matches do
            local previous, current = matches[index - 1], matches[index]
            if previous.reliable and listGap(text:sub(previous.last + 1, current.first - 1)) then current.reliable = true end
        end
        for index = #matches - 1, 1, -1 do
            local current, following = matches[index], matches[index + 1]
            if following.reliable and listGap(text:sub(current.last + 1, following.first - 1)) then current.reliable = true end
        end
        local result, seen = {}, {}
        for _, entry in ipairs(matches) do
            if entry.reliable and not seen[entry.name] then result[#result + 1], seen[entry.name] = entry.name, true end
        end
        return #result > 0 and table.concat(result, ", ") or nil
    end
end

local function createRedemptionWebhook(config, deps, saved)
    config, deps, saved = config or {}, deps or {}, saved or {}
    local w = {alive = true, status = "Webhook Off", postedCount = 0, failedCount = 0, pendingCount = 0}
    local history, jobs, active = {}, {}, {}
    local count, sequence = 0, 0
    local configuredLimit = tonumber(config.WebhookCacheLimit) or 256
    if configuredLimit ~= configuredLimit then configuredLimit = 256 end
    local limit = math.clamp(math.floor(configuredLimit), 1, 2048)
    local function emit(status)
        if status then w.status = status end
        if type(deps.changed) == "function" then pcall(deps.changed, w) end
    end
    local function now()
        if type(deps.now) == "function" then
            local ok, value = pcall(deps.now)
            if ok and type(value) == "number" and value == value and math.abs(value) < math.huge then return value end
        end
        return os.time()
    end
    local function codeValue(value)
        if type(value) ~= "string" then return nil end
        local code = value:match("^%s*(.-)%s*$")
        if #code == 0 or #code > 50 or not code:match("^[A-Za-z0-9]+$") then return nil end
        return code, code:lower()
    end
    local function endpoint()
        if config.WebhookEnabled ~= true then return nil, "disabled" end
        local value = config.WebhookUrl
        if type(value) ~= "string" or #value > 4096 then return nil, "invalid_url" end
        value = value:match("^%s*(.-)%s*$")
        if not value:match("^https://discord%.com/api/webhooks/%d+/[A-Za-z0-9_%.%-]+$") then
            return nil, "invalid_url"
        end
        return value
    end
    local function truncate(value, maxCharacters)
        local length = utf8.len(value)
        if not length then value = value:gsub("[\128-\255]", "") length = #value end
        if length <= maxCharacters then return value end
        local nextByte = utf8.offset(value, maxCharacters - 2)
        return value:sub(1, nextByte - 1) .. "..."
    end
    local function lowercasePlain(value)
        value = tostring(value or ""):gsub("&amp;", "&"):gsub("&apos;", "'")
            :gsub("&quot;", '"'):gsub("&lt;", "<"):gsub("&gt;", ">")
            :gsub("<[^>]*>", ""):gsub("[%z\1-\31\127]", " ")
            :gsub("[`*_~|\\]", ""):gsub("@", "(at)")
        local ok, result = pcall(function()
            local characters = {}
            for _, point in utf8.codes(value) do
                local emoji = (point >= 0x1F000 and point <= 0x1FAFF)
                    or (point >= 0x2600 and point <= 0x27BF)
                    or (point >= 0x2300 and point <= 0x23FF)
                    or (point >= 0x2190 and point <= 0x21FF)
                    or (point >= 0x2B00 and point <= 0x2BFF)
                    or point == 0xA9 or point == 0xAE or point == 0x203C or point == 0x2049
                    or point == 0x2122 or point == 0x2139 or point == 0x2934 or point == 0x2935
                    or point == 0x3030 or point == 0x303D or point == 0x3297 or point == 0x3299
                    or point == 0xFE0F or point == 0xFE0E or point == 0x200D or point == 0x20E3
                if not emoji then
                    if (point >= 0x41 and point <= 0x5A) or (point >= 0xC0 and point <= 0xD6)
                        or (point >= 0xD8 and point <= 0xDE) or (point >= 0x410 and point <= 0x42F)
                        or (point >= 0x391 and point <= 0x3A1) or (point >= 0x3A3 and point <= 0x3AB) then
                        point += 0x20
                    elseif point >= 0x400 and point <= 0x40F then point += 0x50
                    elseif point == 0x130 then point = 0x69
                    elseif point == 0x178 then point = 0xFF
                    elseif point == 0x1E9E then point = 0xDF
                    elseif ((point >= 0x100 and point <= 0x12F)
                        or (point >= 0x132 and point <= 0x137)
                        or (point >= 0x14A and point <= 0x177)) and point % 2 == 0 then point += 1
                    elseif ((point >= 0x139 and point <= 0x148)
                        or (point >= 0x179 and point <= 0x17E)) and point % 2 == 1 then point += 1 end
                    characters[#characters + 1] = utf8.char(point)
                end
            end
            return table.concat(characters)
        end)
        if not ok then result = value:gsub("[\128-\255]", ""):lower() end
        return result:lower():gsub("%s+", " "):match("^%s*(.-)%s*$")
    end
    local function rewardName(message)
        if type(deps.recognizeReward) == "function" then
            local ok, reward = pcall(deps.recognizeReward, message)
            if ok and type(reward) == "string" then
                reward = lowercasePlain(reward)
                if reward ~= "" then return truncate(reward, 256) end
            end
        end
        -- Only an explicit brainrot label is sufficient without a known-name
        -- catalog adapter. Generic "you received ..." can describe currency.
        local reward = message:match("%f[%a]brainrot%f[%A]%s*[:%-]%s*(.+)")
            or message:match("^you%s+received%s+a?%s*brainrot%s+(.+)$")
            or message:match("^spawned%s+brainrot%s*[:%-]?%s*(.+)$")
            or message:match("^brainrot%s+spawned%s*[:%-]?%s*(.+)$")
            or message:match("^successfully%s+redeemed%s+brainrot%s*[:%-]?%s*(.+)$")
            or message:match("^you%s+spawned%s+(.+)%s+brainrot[.!]?$" )
        if not reward then return nil end
        reward = reward:match("^([^!;]+)") or ""
        reward = reward:gsub("%s+has%s+been%s+spawned.*$", ""):gsub("[%.%s]+$", "")
        if reward == "" then return nil end
        return truncate(reward, 256)
    end
    local function payloadFor(code, message)
        local messageText = truncate(lowercasePlain(message), 4000)
        local reward = rewardName(messageText)
        local lines = {reward and ("brainrot: " .. reward) or "code redeemed"}
        if config.WebhookDetail ~= "reward_only" then lines[#lines + 1] = "code: " .. code:lower() end
        if not reward then lines[#lines + 1] = "game message: " .. (messageText ~= "" and messageText or "empty response") end
        return {content = truncate(table.concat(lines, "\n"), 2000), allowed_mentions = {parse = {}}}
    end
    local function oldestRemovable()
        local oldestKey, oldest
        for key, record in pairs(history) do
            if not active[record] and (not oldest or record.order < oldest.order
                or (record.order == oldest.order and key < oldestKey)) then
                oldestKey, oldest = key, record
            end
        end
        return oldestKey
    end
    local function makeRoom()
        while count >= limit do
            local oldest = oldestRemovable()
            if not oldest then return false end
            history[oldest], count = nil, count - 1
        end
        return true
    end
    local function import(records, state)
        if type(records) ~= "table" then return end
        for key, source in pairs(records) do
            local _, normalized = codeValue(key)
            if normalized and not history[normalized] then
                local actual = type(source) == "table" and source.code or key
                local code, actualKey = codeValue(actual)
                if actualKey ~= normalized then code = key end
                local order = type(source) == "table" and tonumber(source.order) or nil
                if not order or order ~= order or math.abs(order) == math.huge then order = sequence + 1 end
                sequence = math.max(sequence, order)
                local timestamp = type(source) == "table" and tonumber(source.at) or tonumber(source)
                if timestamp and (timestamp ~= timestamp or math.abs(timestamp) == math.huge) then timestamp = nil end
                history[normalized] = {code = code, at = timestamp or now(), order = order, state = state}
                count += 1
                if state == "posted" then w.postedCount += 1 end
            end
        end
    end
    import(saved.posted, "posted")
    import(saved.reserved, "reserved")
    while count > limit do
        local oldest = oldestRemovable()
        if not oldest then break end
        history[oldest], count = nil, count - 1
    end
    local function finish(record, successful, status)
        jobs[record], active[record] = nil, nil
        record.state = successful and "posted" or "failed"
        w.pendingCount = math.max(0, w.pendingCount - 1)
        if successful then w.postedCount += 1 else w.failedCount += 1 end
        if w.alive then emit(status) end
    end
    function w:successful(value, message)
        if not self.alive then return false, "stopped" end
        local url, reason = endpoint()
        if not url then
            emit(reason == "disabled" and "Webhook Off" or "Webhook URL Not Configured")
            return false, reason
        end
        local code, key = codeValue(value)
        if not code then return false, "invalid_code" end
        if history[key] then return false, "duplicate" end
        if type(deps.request) ~= "function" or type(deps.encode) ~= "function" or type(deps.defer) ~= "function" then
            emit("Webhook Transport Unavailable")
            return false, "unavailable"
        end
        if not makeRoom() then emit("Webhook Queue Full") return false, "queue_full" end
        sequence += 1
        local record = {code = code, at = now(), order = sequence, state = "reserved"}
        history[key], count, active[record] = record, count + 1, true
        self.pendingCount += 1
        local started = false
        local ok, job = pcall(deps.defer, function()
            started = true
            if not self.alive or record.state ~= "reserved" then return end
            -- Configuration may have been switched off while this job was queued.
            local currentUrl = endpoint()
            if currentUrl ~= url then finish(record, false, "Webhook Cancelled") return end
            local encoded, body = pcall(function() return deps.encode(payloadFor(code, message)) end)
            if not encoded or type(body) ~= "string" then
                finish(record, false, "Webhook Encoding Failed") return
            end
            record.state = "sending"
            local sent, response = pcall(deps.request, {
                Url = url .. "?wait=true", Method = "POST",
                Headers = {["Content-Type"] = "application/json"}, Body = body,
            })
            if not sent then finish(record, false, "Webhook Request Failed") return end
            local status = type(response) == "table" and tonumber(response.StatusCode or response.status_code or response.status) or nil
            if status and (status ~= status or status < 100 or status > 599 or status % 1 ~= 0) then status = nil end
            if status and status >= 200 and status < 300 then
                finish(record, true, "Webhook Posted")
            elseif status == 429 then
                finish(record, false, "Webhook Rate Limited")
            elseif status then
                finish(record, false, "Webhook HTTP " .. tostring(math.floor(status)))
            else finish(record, false, "Webhook Response Unclear") end
        end)
        if not ok or (job == nil and not started) then
            if active[record] then finish(record, false, "Webhook Scheduling Failed") end
            return false, "schedule_failed"
        end
        if active[record] then jobs[record] = job end
        if not started then emit("Webhook Queued") end
        return true
    end
    function w:stop()
        if not self.alive then return end
        self.alive = false
        for record, job in pairs(jobs) do
            if type(deps.cancel) == "function" then pcall(deps.cancel, job) end
            jobs[record], active[record] = nil, nil
        end
        self.pendingCount = 0
        self.status = "Webhook Stopped"
    end
    function w:snapshot()
        local snapshot = {posted = {}, reserved = {}}
        for key, record in pairs(history) do
            local target = record.state == "posted" and snapshot.posted or snapshot.reserved
            target[key] = {code = record.code, at = record.at, order = record.order}
        end
        return snapshot
    end
    local initialUrl, reason = endpoint()
    w.status = initialUrl and "Webhook Ready" or (reason == "disabled" and "Webhook Off" or "Webhook URL Not Configured")
    return w
end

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
--  ENGINE BOOT + LIFECYCLE (from XV source)
-- ═══════════════════════════════════════════════
local engine, refresh, fit, redemptionWebhook, ensureSetup, adminHelper, gui
state.stop = function()
    if not state.alive then return end
    if state.persistSettings then state.persistSettings(true) end
    if state.retypeReplay then state.retypeReplay:stop() end
    state.alive = false
    if redemptionWebhook then pcall(redemptionWebhook.stop, redemptionWebhook) end
    if state.fps then pcall(state.fps.stop, state.fps) end
    if adminHelper then pcall(adminHelper.stop, adminHelper) end
    if engine then pcall(engine.stop, engine) end
    for _, connection in ipairs(state.connections) do pcall(connection.Disconnect, connection) end
    for _, undo in ipairs(state.restore) do pcall(undo) end
    for thread in pairs(state.jobs) do pcall(task.cancel, thread) end
    for _, tween in pairs(state.tweens) do pcall(tween.Cancel, tween) end
    if gui and gui.Parent then gui:Destroy() end
    if env[KEY] == state then env[KEY] = nil end
end
local notification, notificationRemote, codesScript, codeBox, codeButton, codesFlags
local codesEnabled, buttonConnected, codeBoxReady = true, false, false
local flight, readyReason = nil, "connecting to game..."
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(state.connections, connection)
    return connection
end
local function after(seconds, callback)
    local thread
    thread = task.delay(seconds, function()
        state.jobs[thread] = nil
        if state.alive then callback() end
    end)
    state.jobs[thread] = true
    return thread
end
local function defer(callback)
    local thread
    thread = task.defer(function()
        state.jobs[thread] = nil
        if state.alive then callback() end
    end)
    state.jobs[thread] = true
    return thread
end
local function cancelJob(thread)
    if not thread then return end
    state.jobs[thread] = nil
    pcall(task.cancel, thread)
end
local function titleCase(value)
    return (value:gsub("%a[%w']*", function(word) return word:sub(1, 1):upper() .. word:sub(2) end))
end
local function animate(item, properties, duration)
    local old = state.tweens[item]
    if old then old:Cancel() end
    if state.fps and state.fps.enabled and not item:GetAttribute("xv_window_animation") then
        state.tweens[item] = nil
        for key, value in pairs(properties) do item[key] = value end
        return
    end
    local tween = Tween:Create(item, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    state.tweens[item] = tween
    tween.Completed:Once(function() if state.tweens[item] == tween then state.tweens[item] = nil end end)
    tween:Play()
end
local function make(class, parent, properties)
    local object = Instance.new(class)
    for key, value in pairs(properties or {}) do object[key] = value end
    object.Parent = parent
    return object
end
-- One built-in Halloween palette. All ornaments use native, passive UI shapes.
Halloween = {
    background  = Color3.fromRGB(XV.BgR, XV.BgG, XV.BgB),
    surfaceTop  = Color3.fromRGB(XV.BgR + 7, XV.BgG + 7, XV.BgB + 9),
    surfaceBottom = Color3.fromRGB(XV.BgR, XV.BgG, XV.BgB),
    accent      = Color3.fromRGB(XV.AccentR, XV.AccentG, XV.AccentB),
    highlight   = Color3.fromRGB(XV.HighlightR, XV.HighlightG, XV.HighlightB),
    muted       = Color3.fromRGB(160, 160, 160),
    white       = Color3.fromRGB(255, 255, 255),
    purple      = Color3.fromRGB(XV.AccentR, XV.AccentG, XV.AccentB),
    green       = Color3.fromRGB(80, 220, 140),
    red         = Color3.fromRGB(248, 80, 90),
    card        = Color3.fromRGB(XV.CardR, XV.CardG, XV.CardB),
    field       = Color3.fromRGB(math.max(0,XV.CardR-6), math.max(0,XV.CardG-6), math.max(0,XV.CardB-6)),
    off         = Color3.fromRGB(30, 30, 34),
}

function Halloween.shape(parent, name, x, y, w, h, color, radius, z, alpha, rotation)
    local shape = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
        BackgroundTransparency = alpha or 0, BorderSizePixel = 0,
        Active = false, Selectable = false, ZIndex = z or 1, Rotation = rotation or 0})
    if radius then make("UICorner", shape, {CornerRadius = UDim.new(0, radius)}) end
    return shape
end

function Halloween.line(parent, name, x1, y1, x2, y2, color, z, alpha, thickness)
    local dx, dy = x2 - x1, y2 - y1
    local line = Halloween.shape(parent, name, (x1 + x2) / 2, (y1 + y2) / 2,
        math.sqrt(dx * dx + dy * dy), thickness or 1, color, nil, z, alpha,
        math.deg(math.atan2(dy, dx)))
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    return line
end

function Halloween.icon(parent, kind, position, pixels, z, tint)
    z = z or 1
    local holder = make("Frame", parent, {Name = "halloween_" .. kind,
        Position = position, Size = UDim2.fromOffset(pixels, pixels),
        BackgroundTransparency = 1, Active = false, Selectable = false, ZIndex = z})
    local canvas = make("Frame", holder, {Name = "drawing", Size = UDim2.fromOffset(48, 48),
        BackgroundTransparency = 1, Active = false, Selectable = false, ZIndex = z})
    make("UIScale", canvas, {Scale = pixels / 48})
    local function part(name, x, y, w, h, color, radius, alpha, rotation)
        return Halloween.shape(canvas, name, x, y, w, h, color, radius, z, alpha, rotation)
    end
    local function line(name, x1, y1, x2, y2, color, alpha, thickness)
        return Halloween.line(canvas, name, x1, y1, x2, y2, color, z, alpha, thickness)
    end
    if kind == "spider" then
        local spider = tint or Halloween.red
        for side = -1, 1, 2 do
            for leg = 0, 3 do
                local x, y = 24 + side * 8, 19 + leg * 4
                line("leg" .. side .. leg .. "a", x, y, 24 + side * 17, y - 6, spider, 0, 2)
                line("leg" .. side .. leg .. "b", 24 + side * 17, y - 6, 24 + side * 21, y + 2, spider, 0, 2)
            end
        end
        part("body", 16, 15, 17, 23, spider, 9)
        part("head", 18, 9, 13, 13, spider, 7)
        part("left_eye", 21, 14, 2, 3, Halloween.highlight, 1)
        part("right_eye", 26, 14, 2, 3, Halloween.highlight, 1)
    end
    return holder
end

function Halloween.web(parent, right, width, height, z, alpha)
    local web = make("Frame", parent, {Name = right and "halloween_right_cobweb" or "halloween_left_cobweb",
        Position = right and UDim2.new(1, -width, 0, 0) or UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1,
        Active = false, Selectable = false, ZIndex = z or 1})
    local rays = {{1, 0.1}, {0.96, 0.38}, {0.76, 0.72}, {0.4, 0.94}, {0.08, 1}}
    local function x(value) return right and width - value or value end
    for index, ray in ipairs(rays) do
        Halloween.line(web, "ray" .. index, x(0), 0, x(width * ray[1]), height * ray[2],
            Halloween.muted, z, alpha or 0.66)
    end
    for ring = 1, 4 do
        local factor = ring / 4
        for index = 1, #rays - 1 do
            local a, b = rays[index], rays[index + 1]
            Halloween.line(web, "silk" .. ring .. "_" .. index,
                x(width * a[1] * factor), height * a[2] * factor,
                x(width * b[1] * factor), height * b[2] * factor,
                Halloween.muted, z, alpha or 0.66)
        end
    end
    return web
end

function Halloween.decorateWindow(surface, compact)
    -- Corner webs stay in the header; content and controls have no background ornaments.
    local layer = make("Frame", surface, {Name = "halloween_scenery", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Active = false, Selectable = false, ClipsDescendants = true, ZIndex = 1})
    Halloween.web(layer, false, 55, compact and 52 or 60, 1, 0.8)
    Halloween.web(layer, true, compact and 66 or 74, compact and 52 or 60, 1, 0.76)
    return layer
end

function Halloween.ornamentRow(parent, name, position, pixels, kinds, right, z)
    local gap, width = 6, #kinds * pixels + math.max(0, #kinds - 1) * 6
    local row = make("Frame", parent, {Name = name, Position = position,
        AnchorPoint = right and Vector2.new(1, 0) or Vector2.zero,
        Size = UDim2.fromOffset(width, pixels), BackgroundTransparency = 1,
        Active = false, Selectable = false, ZIndex = z or 1})
    for index, kind in ipairs(kinds) do
        Halloween.icon(row, kind, UDim2.fromOffset((index - 1) * (pixels + gap), 0), pixels, z)
    end
    return row
end

function Halloween.decorateCard(frame)
    make("UIGradient", frame, {Rotation = 100, Color = ColorSequence.new(
        Color3.fromRGB(255, 235, 220), Color3.fromRGB(183, 143, 208))})
    local seam = make("Frame", frame, {Name = "halloween_candle_seam", Position = UDim2.fromOffset(0, 14),
        Size = UDim2.new(0, 2, 1, -28), BackgroundColor3 = Halloween.accent,
        BackgroundTransparency = 0.26, BorderSizePixel = 0, Active = false, Selectable = false})
    make("UICorner", seam, {CornerRadius = UDim.new(0, 2)})
end

function Halloween.knobFace(knob)
    local z = knob.ZIndex + 1
    local face = make("Frame", knob, {Name = "halloween_lantern_face", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Active = false, Selectable = false, ZIndex = z})
    for index, x in ipairs({0.23, 0.59}) do
        make("Frame", face, {Name = "eye", Position = UDim2.fromScale(x, 0.26),
            Size = UDim2.fromScale(0.21, 0.17), Rotation = index == 1 and 28 or -28,
            BackgroundColor3 = Halloween.background, BorderSizePixel = 0, ZIndex = z,
            Active = false, Selectable = false})
    end
    local mouth = make("Frame", face, {Name = "grin", Position = UDim2.fromScale(0.22, 0.53),
        Size = UDim2.fromScale(0.58, 0.3), BackgroundColor3 = Halloween.background,
        BorderSizePixel = 0, ZIndex = z, Active = false, Selectable = false})
    make("UICorner", mouth, {CornerRadius = UDim.new(0.5, 0)})
    for index, x in ipairs({0.33, 0.61}) do
        make("Frame", face, {Name = "fang" .. index, Position = UDim2.fromScale(x, 0.51),
            Size = UDim2.fromScale(0.12, 0.17), BackgroundColor3 = Halloween.white,
            BorderSizePixel = 0, ZIndex = z + 1, Active = false, Selectable = false})
    end
end
local accent, highlight, muted = Halloween.accent, Halloween.highlight, Halloween.muted
local white, cardColor, fieldColor = Halloween.white, Halloween.card, Halloween.field
local function mobileLayout()
    return Input.TouchEnabled and not Input.KeyboardEnabled
end
local function fitScale(width, height, area)
    local limit = mobileLayout() and 0.76 or 1
    return math.min(limit, math.max(0.1, (area.X - 24) / width), math.max(0.1, (area.Y - 24) / height))
end
local function round(object, radius) make("UICorner", object, {CornerRadius = UDim.new(0, radius)}) end
local function stroke(object, color, alpha)
    return make("UIStroke", object, {Color = color, Transparency = alpha or 0.7, Thickness = 1})
end
local function text(parent, name, value, position, size, fontSize, color, bold)
    return make("TextLabel", parent, {Name = name, Text = value, Position = position, Size = size,
        Font = bold and Enum.Font.GothamMedium or Enum.Font.Gotham, TextSize = fontSize,
        TextColor3 = color or white, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd})
end
local function button(parent, name, label, position, size, primary)
    local bg = primary and accent or Color3.fromRGB(22,22,28)
    local b = make("TextButton", parent, {Name = name, Text = label, Position = position, Size = size,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = primary and white or Color3.fromRGB(180,180,190),
        BackgroundColor3 = bg, BackgroundTransparency = 0, AutoButtonColor = false, BorderSizePixel = 0})
    round(b, 7)
    if primary then make("UIGradient", b, {Rotation = 90, Color = ColorSequence.new(Color3.new(1,1,1), Color3.fromRGB(190,190,200))}) end
    stroke(b, primary and accent or Color3.fromRGB(50,50,60), primary and 0.3 or 0.1)
    connect(b.MouseEnter, function()
        animate(b, {BackgroundColor3 = accent, TextColor3 = white})
    end)
    connect(b.MouseLeave, function()
        animate(b, {BackgroundColor3 = bg, TextColor3 = primary and white or Color3.fromRGB(180,180,190)})
    end)
    return b
end

gui = make("ScreenGui", playerGui, {Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = false,
    DisplayOrder = 90, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
state.gui = gui
gui:SetAttribute("theme", "XV")
local root = make("Frame", gui, {Name = "safe_area", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
local shadow = make("Frame", root, {Name = "shadow", BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 0})
round(shadow, 24)
local shadowScale = make("UIScale", shadow, {Scale = 1})
local panel = make("CanvasGroup", root, {Name = "panel", Size = UDim2.fromOffset(state.width, state.height),
    BackgroundColor3 = Halloween.background, BackgroundTransparency = 1,
    BorderSizePixel = 0, GroupTransparency = 1})
round(panel, 14)
local panelStroke = stroke(panel, accent, 0.3)
panelStroke.Thickness = 1.5
local surface = make("Frame", panel, {Name = "surface", Size = UDim2.fromScale(1, 1), ZIndex = 0,
    BackgroundColor3 = Halloween.background, BackgroundTransparency = 0, BorderSizePixel = 0})
round(surface, 14)
-- xv: flat surface
-- ── Flowing contour backdrop (animated topographic lines, pink on black) ──────
-- Drawn into an EditableImage in small row-slices per frame so it stays cheap.
-- Falls back to a light striped drift if EditableImage is unavailable.
pcall(function()
    local W, H = XV.ContourResX or 150, XV.ContourResY or 274
    local SPEED = XV.ContourSpeed or 1
    local LEVELS = XV.ContourLevels or 14
    local OPACITY = XV.ContourOpacity or 0.85
    local CHUNKS = XV.ContourChunks or 18
    local rowsPer = math.max(1, math.ceil(H / CHUNKS))
    H = rowsPer * CHUNKS

    local function buildLite()
        local layer = make("Frame", surface, {Name = "contours_lite", Size = UDim2.fromScale(1.7, 1.7),
            Position = UDim2.fromScale(-0.35, -0.35), BackgroundColor3 = accent,
            BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 1, Active = false})
        local keys = {NumberSequenceKeypoint.new(0, 1)}
        for i = 1, 6 do
            local c = i / 7
            table.insert(keys, NumberSequenceKeypoint.new(c - 0.012, 1))
            table.insert(keys, NumberSequenceKeypoint.new(c, i % 2 == 0 and 0.45 or 0.75))
            table.insert(keys, NumberSequenceKeypoint.new(c + 0.012, 1))
        end
        table.insert(keys, NumberSequenceKeypoint.new(1, 1))
        local gradient = make("UIGradient", layer, {Transparency = NumberSequence.new(keys)})
        local t0 = os.clock()
        connect(RunService.Heartbeat, function()
            if not state.alive or not layer.Parent then return end
            if state.fps and state.fps.enabled then return end
            local t = (os.clock() - t0) * SPEED
            gradient.Rotation = 62 + 16 * math.sin(t * 0.22)
            gradient.Offset = Vector2.new(0.12 * math.sin(t * 0.17), 0.14 * math.sin(t * 0.11))
        end)
    end

    if XV.ContourBackground == false then return end

    -- 1) editable image
    local image
    pcall(function()
        image = game:GetService("AssetService"):CreateEditableImage({Size = Vector2.new(W, H)})
    end)
    if not image then
        pcall(function()
            local created = Instance.new("EditableImage")
            created.Size = Vector2.new(W, H)
            image = created
        end)
    end

    -- 2) bind it to a label
    local label
    if image then
        label = make("ImageLabel", surface, {Name = "contours", Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Stretch,
            ImageTransparency = 1 - OPACITY, ZIndex = 1, Active = false, Selectable = false})
        local bound = pcall(function() label.ImageContent = Content.fromObject(image) end)
        if not bound then bound = pcall(function() image.Parent = label end) end
        if not bound then label:Destroy() label = nil end
    end
    if not label then buildLite() return end

    -- 3) wrapping value-noise lattices; drifting them at different speeds makes the contours evolve
    local GRID = 16
    local function makeLayer(seed)
        local rng, v = Random.new(seed), table.create(GRID * GRID)
        for i = 1, GRID * GRID do v[i] = rng:NextNumber() end
        return v
    end
    local L1, L2, L3, L4 = makeLayer(7), makeLayer(23), makeLayer(61), makeLayer(97)
    local floor, sin = math.floor, math.sin
    local function sample(layer, x, y)
        local xi, yi = floor(x), floor(y)
        local fx, fy = x - xi, y - yi
        fx = fx * fx * (3 - 2 * fx)
        fy = fy * fy * (3 - 2 * fy)
        local x0, y0 = xi % GRID, yi % GRID
        local x1, y1 = (x0 + 1) % GRID, (y0 + 1) % GRID
        local a, b = layer[y0 * GRID + x0 + 1], layer[y0 * GRID + x1 + 1]
        local c, d = layer[y1 * GRID + x0 + 1], layer[y1 * GRID + x1 + 1]
        local top = a + (b - a) * fx
        return top + (c + (d - c) * fx - top) * fy
    end

    local hasBuffer = type(buffer) == "table" and type(buffer.create) == "function"
    local buf = hasBuffer and buffer.create(W * rowsPer * 4) or nil
    local floats = table.create(W * rowsPer * 4, 0)
    local aR, aG, aB = accent.R * 255, accent.G * 255, accent.B * 255
    local hR, hG, hB = highlight.R * 255, highlight.G * 255, highlight.B * 255

    local function renderRows(y0, rows, t)
        local o, n = 0, 0
        local t1x, t1y, t2x, t2y = t * 0.030, t * 0.020, -t * 0.025, t * 0.034
        local t3x, t3y, t4x, t4y = t * 0.040, -t * 0.027, -t * 0.012, t * 0.016
        for j = 0, rows - 1 do
            local py = (y0 + j) / H * 5.5
            for i = 0, W - 1 do
                local px = i / W * 3.0
                local f = 0.58 * sample(L1, px * 0.9 + t1x, py * 0.9 + t1y)
                    + 0.30 * sample(L2, px * 1.9 + t2x, py * 1.9 + t2y)
                    + 0.14 * sample(L3, px * 3.7 + t3x, py * 3.7 + t3y)
                local h = (sample(L4, px * 0.8 + t4x, py * 0.8 + t4y) - 0.42) / 0.3
                if h < 0 then h = 0 elseif h > 1 then h = 1 end
                f = (f - 0.5) * 2.6 + 0.5
                local s = f * LEVELS
                local fr = s - floor(s)
                local d = fr < 0.5 and fr or 1 - fr
                local w = 0.14 + 0.16 * h
                local a = 0
                if d < w then
                    local k = 1 - d / w
                    a = k ^ 1.5 * (0.45 + 0.55 * h)
                end
                if hasBuffer then
                    if a > 0.01 then
                        local r = floor(aR + (hR - aR) * h * 0.6 + 0.5)
                        local g = floor(aG + (hG - aG) * h * 0.6 + 0.5)
                        local b = floor(aB + (hB - aB) * h * 0.6 + 0.5)
                        buffer.writeu32(buf, o, r + g * 256 + b * 65536 + floor(a * 255) * 16777216)
                    else
                        buffer.writeu32(buf, o, 0)
                    end
                    o += 4
                else
                    floats[n + 1] = (aR + (hR - aR) * h * 0.6) / 255
                    floats[n + 2] = (aG + (hG - aG) * h * 0.6) / 255
                    floats[n + 3] = (aB + (hB - aB) * h * 0.6) / 255
                    floats[n + 4] = a
                    n += 4
                end
            end
        end
        if hasBuffer then
            image:WritePixelsBuffer(Vector2.new(0, y0), Vector2.new(W, rows), buf)
        else
            image:WritePixels(Vector2.new(0, y0), Vector2.new(W, rows), floats)
        end
    end

    local chunk, sweepT, failures = 0, 0, 0
    local clock0 = os.clock() - Random.new():NextNumber() * 200
    local conn
    conn = connect(RunService.Heartbeat, function()
        if not state.alive or not label.Parent then return end
        local still = (state.fps and state.fps.enabled) or state.collapsed or not gui.Enabled or not panel.Visible
        label.Visible = not (state.fps and state.fps.enabled)
        if still then return end
        if chunk == 0 then sweepT = (os.clock() - clock0) * SPEED end
        if pcall(renderRows, chunk * rowsPer, rowsPer, sweepT) then
            chunk = (chunk + 1) % CHUNKS
        else
            failures += 1
            if hasBuffer and failures == 1 then
                hasBuffer = false -- try the older WritePixels path
            elseif failures >= 3 then
                conn:Disconnect()
                label:Destroy()
                buildLite()
            end
        end
    end)
end)
local scale = make("UIScale", panel, {Name = "ui_scale", Scale = 1})
local sheen = make("Frame", panel, {Name = "sheen", Size = UDim2.new(1, -50, 0, 1),
    Position = UDim2.fromOffset(25, 0), BackgroundColor3 = highlight, BackgroundTransparency = 0.4, BorderSizePixel = 0})
make("UIGradient", sheen, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
-- ── XV header ──────────────────────────────────────────────────────────────────
local header = make("Frame", panel, {Name = "header", Size = UDim2.new(1, 0, 0, 52),
    BackgroundColor3 = Color3.fromRGB(14,14,18), BackgroundTransparency = 0.18,
    BorderSizePixel = 0, Active = true})
round(header, 14)
make("UICorner", header, {CornerRadius = UDim.new(0, 14)})

-- Round logo badge with a live status dot
local badge = make("Frame", header, {Name = "badge", Position = UDim2.fromOffset(10, 12),
    Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(10,10,12), BorderSizePixel = 0})
round(badge, 14)
stroke(badge, accent, 0.1).Thickness = 1.5
make("TextLabel", badge, {Name = "mark", Text = "XV", Font = Enum.Font.GothamBlack, TextSize = 11,
    TextColor3 = highlight, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
local dot = make("Frame", header, {Name = "dot", Position = UDim2.fromOffset(31, 32),
    Size = UDim2.fromOffset(9, 9), BackgroundColor3 = muted, BorderSizePixel = 0, ZIndex = 3})
round(dot, 5)
stroke(dot, Color3.fromRGB(14,14,18), 0).Thickness = 2
state.headerDot = dot
do -- thin pink fade line under the header
    local rule = make("Frame", header, {Name = "header_rule", Position = UDim2.new(0, 14, 1, -1),
        Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = accent, BackgroundTransparency = 0.35, BorderSizePixel = 0})
    make("UIGradient", rule, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
end

local title = text(header, "title", "REDEEMER", UDim2.fromOffset(46, 16),
    UDim2.new(1, -(3 * 41 + 2 * 3 + 64 + 46 + 4), 0, 20), 12, white, true)
title.Font = Enum.Font.GothamBold
title.TextColor3 = white

-- Tab pills: AUTO · PARTS · STATUS
local TAB_NAMES = {"AUTO", "PARTS", "STATUS"}
local TAB_W, TAB_H, TAB_GAP = 41, 22, 3
local tabsFrame = make("Frame", header, {Name = "tabs",
    Position = UDim2.new(1, -(#TAB_NAMES * (TAB_W + TAB_GAP) - TAB_GAP + 64), 0, 15),
    Size = UDim2.fromOffset(#TAB_NAMES * (TAB_W + TAB_GAP) - TAB_GAP, TAB_H),
    BackgroundTransparency = 1, BorderSizePixel = 0})
local tabButtons = {}
for i, name in ipairs(TAB_NAMES) do
    local tb = make("TextButton", tabsFrame, {Name = "tab_" .. name:lower(),
        Text = name, Position = UDim2.fromOffset((i-1)*(TAB_W+TAB_GAP), 0),
        Size = UDim2.fromOffset(TAB_W, TAB_H),
        Font = Enum.Font.GothamBold, TextSize = 9,
        TextColor3 = Color3.fromRGB(160,160,170),
        BackgroundColor3 = Color3.fromRGB(28,28,34),
        BackgroundTransparency = 0, AutoButtonColor = false, BorderSizePixel = 0})
    round(tb, 6)
    stroke(tb, Color3.fromRGB(50,50,62), 0.2)
    tabButtons[i] = tb
end

-- Close button
local close = make("TextButton", header, {Name = "close", Text = "×",
    Position = UDim2.new(1, -34, 0, 14), Size = UDim2.fromOffset(22, 22),
    Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.fromRGB(160,160,170),
    BackgroundColor3 = Color3.fromRGB(28,28,34), AutoButtonColor = false, BorderSizePixel = 0})
round(close, 6)
stroke(close, Color3.fromRGB(50,50,62), 0.2)

-- Expand stub — referenced later; hidden, same position as close
local expand = make("TextButton", header, {Name = "expand", Text = "−",
    Position = UDim2.new(1, -60, 0, 14), Size = UDim2.fromOffset(22, 22),
    Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.fromRGB(160,160,170),
    BackgroundColor3 = Color3.fromRGB(28,28,34), AutoButtonColor = false, BorderSizePixel = 0})
round(expand, 6)
stroke(expand, Color3.fromRGB(50,50,62), 0.2)

-- Profile row (player name + avatar, bottom of panel)
local profile = make("CanvasGroup", panel, {Name = "profile", Position = UDim2.new(0, 14, 1, -48),
    Size = UDim2.new(1, -28, 0, 36), BackgroundTransparency = 1})
make("Frame", profile, {Position = UDim2.fromOffset(0, -6), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Color3.fromRGB(40,40,50), BackgroundTransparency = 0, BorderSizePixel = 0})
local avatar = make("ImageLabel", profile, {Name = "avatar", Position = UDim2.fromOffset(0, 6),
    Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(30,30,34),
    BackgroundTransparency = 0.35, Image = "", BorderSizePixel = 0})
round(avatar, 8) stroke(avatar, accent, 0.6)
local display = text(profile, "display_name", player.DisplayName, UDim2.fromOffset(36, 7),
    UDim2.new(1, -40, 0, 20), 12, white, true)

-- Content canvas — sits below header, above profile row
local content = make("CanvasGroup", panel, {Name = "content", Position = UDim2.fromOffset(14, 60),
    Size = UDim2.new(1, -28, 1, -110), BackgroundTransparency = 1})

-- Tab pages: each wraps a slice of content; only one visible at a time
local tabPages = {}
for i = 1, #TAB_NAMES do
    local page = make("Frame", content, {Name = "page_" .. TAB_NAMES[i]:lower(),
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = i == 1})
    tabPages[i] = page
end

local activeTab = 1
local function selectTab(index)
    activeTab = index
    for i, page in ipairs(tabPages) do
        page.Visible = i == index
    end
    for i, tb in ipairs(tabButtons) do
        local on = i == index
        tb.TextColor3 = on and white or Color3.fromRGB(160,160,170)
        tb.BackgroundColor3 = on and accent or Color3.fromRGB(28,28,34)
    end
end
for i, tb in ipairs(tabButtons) do
    connect(tb.Activated, function() selectTab(i) end)
end
selectTab(1)


local function card(name, y, h, label, parentOverride)
    local parent = parentOverride or content
    local frame = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.fromRGB(12,12,16),
        BackgroundTransparency = 0.22, BorderSizePixel = 0})
    round(frame, 10)
    stroke(frame, accent, 0.5)
    if label then
        make("TextLabel", frame, {Text = label:upper(), Font = Enum.Font.GothamBold,
            TextSize = 9, TextColor3 = accent, BackgroundTransparency = 1,
            Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1,-28,0,12),
            TextXAlignment = Enum.TextXAlignment.Left})
    end
    return frame
end
local toggles = {}
local function toggle(parent, name, label, hint, y, getter, setter)
    local ROW_H = 38
    local row = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, 0, 0, ROW_H), BackgroundTransparency = 1})
    -- uppercase label, XV style
    local lbl = make("TextLabel", row, {Text = label:upper(), Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = white, BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -80, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left})
    -- pill toggle
    local switch = make("TextButton", row, {Name = "switch", Text = "", Position = UDim2.new(1, -58, 0, 7),
        Size = UDim2.fromOffset(44, 24), BackgroundColor3 = Color3.fromRGB(40,40,50),
        BackgroundTransparency = 0, AutoButtonColor = false, BorderSizePixel = 0})
    round(switch, 12)
    local switchRing = stroke(switch, highlight, 1)
    local knob = make("Frame", switch, {Name = "knob", Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.fromRGB(120,120,130), BorderSizePixel = 0})
    round(knob, 9)
    local last
    local function update()
        local on = getter()
        if last == on then return end
        last = on
        switch:SetAttribute("on", on)
        switchRing.Transparency = on and 0.55 or 1
        animate(switch, {BackgroundColor3 = on and accent or Color3.fromRGB(40,40,50)})
        animate(knob, {Position = UDim2.fromOffset(on and 23 or 3, 3), BackgroundColor3 = on and white or Color3.fromRGB(120,120,130)})
    end
    connect(switch.Activated, function()
        setter(not getter())
        if state.persistSettings then state.persistSettings() end
    end)
    table.insert(toggles, update)
    return row
end
local switches = card("automation", 0, 162, nil, tabPages[1])
toggle(switches, "auto_redeem", "Auto Redeem", "listen for Sammy's code parts", 0,
    function() return engine and engine.enabled or false end,
    function(v) engine:setEnabled(v) if v then ensureSetup() end end)
make("Frame", switches, {Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 1),
    BackgroundColor3 = Color3.fromRGB(40,40,50), BackgroundTransparency = 0, BorderSizePixel = 0})
toggle(switches, "auto_part_guesser", "Auto Part Guesser", "", 46,
    function() return engine and engine.guess or false end, function(v) engine:setGuess(v) end)
make("Frame", switches, {Position = UDim2.fromOffset(14, 92), Size = UDim2.new(1, -28, 0, 1),
    BackgroundColor3 = Color3.fromRGB(40,40,50), BackgroundTransparency = 0, BorderSizePixel = 0})
make("Frame", switches, {Position = UDim2.fromOffset(14, 138), Size = UDim2.new(1, -28, 0, 1),
    BackgroundColor3 = Color3.fromRGB(40,40,50), BackgroundTransparency = 0, BorderSizePixel = 0})
toggle(switches, "auto_mode", "Auto Mode", "", 138,
    function() return engine and engine.autoMode or false end,
    function(v)
        engine:setAutoMode(v)
            if v then ensureSetup() end
    end)
local partsCard = card("parts", 0, 74, nil, tabPages[2])
toggle(partsCard, "parts_mode", "Parts Mode", "wait for an exact number of parts", 0,
    function() return engine and engine.partsMode or false end, function(v) engine:setPartsMode(v) end)
local countHint = text(partsCard, "parts_label", "PARTS", UDim2.fromOffset(14, 44),
    UDim2.new(1, -180, 0, 22), 11, muted)
local minus = button(partsCard, "minus", "−", UDim2.new(1, -128, 0, 42), UDim2.fromOffset(26, 24))
local amount = text(partsCard, "amount", "3", UDim2.new(1, -98, 0, 42), UDim2.fromOffset(40, 24), 15, accent, true)
amount.TextXAlignment = Enum.TextXAlignment.Center
local plus = button(partsCard, "plus", "+", UDim2.new(1, -50, 0, 42), UDim2.fromOffset(26, 24))
connect(minus.Activated, function() engine:setAmount(engine.amount - 1) end)
connect(plus.Activated, function() engine:setAmount(engine.amount + 1) end)
-- status ("Waiting For..." + typed/collected text) lives on the main page, clear of the buttons
local statusCard = card("status", 172, 96, nil, tabPages[1])
statusCard.Size = UDim2.new(1, 0, 0, 96)
local dot = make("Frame", statusCard, {Name = "dot", Position = UDim2.fromOffset(14, 22), Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = muted, BorderSizePixel = 0})
round(dot, 3)
local statusLabel = text(statusCard, "message", "Connecting To Game...", UDim2.fromOffset(28, 14),
    UDim2.new(1, -140, 0, 20), 11, white)
local progressCount = text(statusCard, "progress_count", "0 / 3 Parts", UDim2.new(1, -118, 0, 14),
    UDim2.fromOffset(108, 20), 10, accent, true)
progressCount.TextXAlignment = Enum.TextXAlignment.Right
local codePreview = make("Frame", statusCard, {Name = "collected_preview", Position = UDim2.fromOffset(14, 38),
    Size = UDim2.new(1, -28, 0, 28), BackgroundColor3 = Color3.fromRGB(10,10,12),
    BackgroundTransparency = 0, BorderSizePixel = 0})
round(codePreview, 6)
stroke(codePreview, accent, 0.72)
local preview = text(codePreview, "preview", "Waiting For Parts...", UDim2.fromOffset(10, 0),
    UDim2.new(1, -20, 1, 0), 12, accent, true)
preview.Font = Enum.Font.Code
local progressTrack = make("Frame", statusCard, {Name = "progress_track", Position = UDim2.fromOffset(14, 80),
    Size = UDim2.new(1, -28, 0, 4), BackgroundColor3 = Color3.fromRGB(30,30,36),
    BackgroundTransparency = 0, BorderSizePixel = 0, ClipsDescendants = true})
round(progressTrack, 2)
local progressFill = make("Frame", progressTrack, {Name = "fill", Size = UDim2.fromScale(0, 1),
    BackgroundColor3 = Halloween.accent, BackgroundTransparency = 0.18, BorderSizePixel = 0})
round(progressFill, 2)
progressFill.BackgroundColor3 = accent
local lastProgress, lastPartsRevision, lastProgressMode = -1, -1, nil
local clear = button(tabPages[1], "clear", "CLEAR", UDim2.new(0, 0, 1, -62), UDim2.new(1/3, -4, 0, 28))
connect(clear.Activated, function()
    state.submissionLedger, state.retypeSafety = {}, false
    engine:clear(true)
end)
local senderButton = button(tabPages[1], "sender", "SENDER", UDim2.new(1/3, 4, 1, -62), UDim2.new(1/3, -8, 0, 28))
local fpsButton = button(tabPages[1], "fps_boost", "FPS", UDim2.new(2/3, 4, 1, -62), UDim2.new(1/3, 0, 0, 28))
fpsButton.TextSize = 12

-- Local announcement testing.
local senderShadow = make("Frame", root, {Name = "sender_shadow", Visible = false,
    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65,
    BorderSizePixel = 0, ZIndex = 99})
round(senderShadow, 22)
local senderShadowScale = make("UIScale", senderShadow, {Scale = 1})
local senderWindow = make("CanvasGroup", root, {Name = "announcement_sender", Visible = false,
    Size = UDim2.fromOffset(370, 300), BackgroundColor3 = Halloween.background,
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 100})
round(senderWindow, 22) stroke(senderWindow, Color3.fromRGB(62, 62, 70), 0)
local senderSurface = make("Frame", senderWindow, {Name = "surface", Size = UDim2.fromScale(1, 1), ZIndex = 0,
    BackgroundColor3 = Halloween.background, BackgroundTransparency = 0, BorderSizePixel = 0})
round(senderSurface, 22)
-- xv: flat sender surface
senderWindow:SetAttribute("theme", "XV")
local senderScale = make("UIScale", senderWindow, {Scale = 1})
local senderHeader = make("Frame", senderWindow, {Name = "header", Size = UDim2.new(1, -108, 0, 66),
    BackgroundTransparency = 1, Active = true})
text(senderHeader, "title", "Announcement Sender", UDim2.fromOffset(22, 22), UDim2.new(1, -24, 0, 24), 16, white, true)
local senderExpand = button(senderWindow, "expand", "−", UDim2.new(1, -94, 0, 20), UDim2.fromOffset(32, 32))
senderExpand.TextSize = 22
local senderClose = button(senderWindow, "close", "×", UDim2.new(1, -54, 0, 20), UDim2.fromOffset(32, 32))
senderClose.TextSize = 23
local senderBody = make("CanvasGroup", senderWindow, {Name = "body", Position = UDim2.fromOffset(0, 66),
    Size = UDim2.new(1, 0, 1, -66), BackgroundTransparency = 1})
local announcementBox = make("TextBox", senderBody, {Name = "message", Position = UDim2.fromOffset(22, 10),
    Size = UDim2.new(1, -44, 0, 130), BackgroundColor3 = fieldColor,
    BackgroundTransparency = 0.24, Text = "", PlaceholderText = "Type An Announcement...",
    PlaceholderColor3 = muted, TextColor3 = white, TextSize = 15, Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, BorderSizePixel = 0})
round(announcementBox, 14)
do
    local outline = stroke(announcementBox, Halloween.purple, 0.5)
    connect(announcementBox.Focused, function() animate(outline, {Color = accent, Transparency = 0.18}) end)
    connect(announcementBox.FocusLost, function() animate(outline, {Color = Halloween.purple, Transparency = 0.5}) end)
end
make("UIPadding", announcementBox, {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})
local senderStatus = text(senderBody, "status", "Shown Only On Your Screen", UDim2.fromOffset(23, 149),
    UDim2.new(1, -46, 0, 20), 11, muted)
local send = button(senderBody, "send", "Send", UDim2.new(1, -110, 1, -52), UDim2.fromOffset(88, 32))
for _, item in ipairs({senderWindow, senderShadow, senderBody}) do item:SetAttribute("xv_window_animation", true) end
local senderPosition = saved.senderPosition
local senderPointer, senderClosing = nil, false
local senderCollapsed, senderEpoch = saved.senderCollapsed == true, 0
local function fitSender(smooth, duration)
    if state.closing or senderClosing then return end
    local usable = root.AbsoluteSize
    if usable.X < 10 or usable.Y < 10 then return end
    local height = senderCollapsed and 66 or 300
    local factor = fitScale(370, height, usable)
    senderScale.Scale, senderShadowScale.Scale = factor, factor
    if not senderPosition then
        local proposedX = (state.x or 12) + state.width * scale.Scale + 18
        local x = proposedX + 370 * factor + 12 <= usable.X and proposedX or (usable.X - 370 * factor) / 2
        senderPosition = Vector2.new(x, state.y or (usable.Y - 300 * factor) / 2)
    end
    senderPosition = Vector2.new(
        math.clamp(senderPosition.X, -(370 * factor - 40), usable.X - 40),
        math.clamp(senderPosition.Y, -(height * factor - 40), usable.Y - 40))
    local position = UDim2.fromOffset(senderPosition.X, senderPosition.Y)
    local size = UDim2.fromOffset(370, height)
    if smooth then animate(senderWindow, {Position = position, Size = size}, duration or 0.12)
    else senderWindow.Position, senderWindow.Size = position, size end
    senderShadow.Visible = senderWindow.Visible
    local shadowPosition = position + UDim2.fromOffset(0, 5)
    if smooth then animate(senderShadow, {Position = shadowPosition, Size = size}, duration or 0.12)
    else senderShadow.Position, senderShadow.Size = shadowPosition, size end
    senderExpand.Text = senderCollapsed and "+" or "−"
    senderWindow:SetAttribute("collapsed", senderCollapsed)
end
connect(senderButton.Activated, function()
    if state.closing then return end
    ensureSetup()
    senderEpoch += 1
    senderClosing = false
    senderWindow.Visible = true
    senderWindow.GroupTransparency = 1
    senderShadow.BackgroundTransparency = 1
    senderBody.Visible, senderBody.GroupTransparency = not senderCollapsed, 0
    fitSender(false)
    animate(senderWindow, {GroupTransparency = 0}, 0.22)
    animate(senderShadow, {BackgroundTransparency = 0.65}, 0.22)
end)
connect(senderClose.Activated, function()
    if senderClosing or state.closing then return end
    senderEpoch += 1
    local version = senderEpoch
    senderClosing = true
    announcementBox:ReleaseFocus()
    senderPointer = nil
    animate(senderWindow, {GroupTransparency = 1, Size = senderWindow.Size - UDim2.fromOffset(12, 12),
        Position = senderWindow.Position + UDim2.fromOffset(6 * senderScale.Scale, 6 * senderScale.Scale)}, 0.22)
    animate(senderShadow, {BackgroundTransparency = 1, Size = senderWindow.Size - UDim2.fromOffset(12, 12),
        Position = senderWindow.Position + UDim2.fromOffset(6 * senderScale.Scale, 6 * senderScale.Scale + 5)}, 0.22)
    after(0.24, function()
        if senderEpoch ~= version then return end
        senderWindow.Visible = false
        senderShadow.Visible = false
        senderClosing = false
        fitSender(false)
    end)
end)
connect(senderExpand.Activated, function()
    if senderClosing or state.closing then return end
    senderEpoch += 1
    local version = senderEpoch
    senderCollapsed = not senderCollapsed
    announcementBox:ReleaseFocus()
    if senderCollapsed then
        animate(senderBody, {GroupTransparency = 1}, 0.12)
        after(0.13, function() if senderEpoch == version then senderBody.Visible = false end end)
    else
        senderBody.Visible, senderBody.GroupTransparency = true, 1
        after(0.12, function()
            if senderEpoch == version then animate(senderBody, {GroupTransparency = 0}, 0.24) end
        end)
    end
    fitSender(true, 0.36)
end)
connect(senderHeader.InputBegan, function(input)
    if senderClosing or state.closing then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        senderPointer = {input = input, start = input.Position, position = senderPosition}
    end
end)
connect(Input.InputChanged, function(input)
    if not senderPointer then return end
    local mouse = senderPointer.input.UserInputType == Enum.UserInputType.MouseButton1
    if (mouse and input.UserInputType ~= Enum.UserInputType.MouseMovement) or (not mouse and input ~= senderPointer.input) then return end
    local delta = input.Position - senderPointer.start
    senderPosition = senderPointer.position + Vector2.new(delta.X, delta.Y)
    fitSender(true)
end)
connect(Input.InputEnded, function(input) if senderPointer and senderPointer.input == input then senderPointer = nil end end)
connect(Input.WindowFocusReleased, function() senderPointer = nil end)
connect(root:GetPropertyChangedSignal("AbsoluteSize"), function() if senderWindow.Visible then fitSender(false) end end)
local sendNumber = 0
connect(send.Activated, function()
    if senderClosing or state.closing then return end
    local message = announcementBox.Text:match("^%s*(.-)%s*$")
    if message == "" then senderStatus.Text = "Type A Message First" return end
    if not notificationRemote or not notificationRemote:IsDescendantOf(ReplicatedStorage) then
        senderStatus.Text = "Announcement Event Unavailable" return
    end
    if type(firesignal) ~= "function" then senderStatus.Text = "Firesignal Is Required" return end
    sendNumber += 1
    local id = "xv-local-test:" .. tostring(os.clock()) .. ":" .. sendNumber
    local ok = pcall(firesignal, notificationRemote.OnClientEvent, message, 4, nil, "Top", Config.SammyUserId, id, false)
    senderStatus.Text = ok and "Sent Locally" or "Could Not Send The Local Test"
    if ok then announcementBox.Text = "" end
end)

local toolRows = {}
local updateToolRows
local toolWindows = {}
local function makeToolWindow(name, title, size)
    local windowShadow = make("Frame", root, {Name = name .. "_shadow", Visible = false,
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65,
        BorderSizePixel = 0, ZIndex = 119})
    round(windowShadow, 24)
    local shadowScale = make("UIScale", windowShadow, {Scale = 1})
    local window = make("CanvasGroup", root, {Name = name, Visible = false,
        Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Halloween.background,
        BackgroundTransparency = 1, GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 120})
    round(window, 24) stroke(window, accent, 0.38)
    local surface = make("Frame", window, {Name = "surface", Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0,
        BorderSizePixel = 0, ZIndex = 0})
    round(surface, 24)
    -- xv: flat surface
    window:SetAttribute("theme", "XV")
    local header = make("Frame", window, {Name = "header", Size = UDim2.new(1, -108, 0, 62),
        BackgroundTransparency = 1, Active = true, ZIndex = 121})
    text(header, "title", title, UDim2.fromOffset(30, 19), UDim2.new(1, -40, 0, 24), 16, white, true)
    local collapseButton = button(window, "expand", "−", UDim2.new(1, -90, 0, 15), UDim2.fromOffset(32, 32))
    collapseButton.ZIndex = 122 collapseButton.TextSize = 22
    local closeButton = button(window, "close", "×", UDim2.new(1, -50, 0, 15), UDim2.fromOffset(32, 32))
    closeButton.ZIndex = 122 closeButton.TextSize = 22
    local body = make("CanvasGroup", window, {Name = "body", Position = UDim2.fromOffset(18, 62),
        Size = UDim2.new(1, -36, 1, -74), BackgroundTransparency = 1, ZIndex = 121})
    for _, item in ipairs({window, windowShadow, body}) do item:SetAttribute("xv_window_animation", true) end
    local windowScale = make("UIScale", window, {Scale = 1})
    local position, pointer, closing, collapsed, epoch = nil, nil, false, false, 0
    local function hide()
        epoch += 1
        closing, pointer = false, nil
        window.Visible, windowShadow.Visible = false, false
    end
    toolWindows[#toolWindows + 1] = {window = window, shadow = windowShadow, hide = hide}
    local function place(smooth, duration)
        local area = root.AbsoluteSize
        if area.X < 10 or area.Y < 10 then return end
        local height = collapsed and 62 or size.Y
        local factor = fitScale(size.X, height, area)
        windowScale.Scale, shadowScale.Scale = factor, factor
        position = position or Vector2.new((area.X - size.X * factor) / 2, (area.Y - size.Y * factor) / 2)
        position = Vector2.new(math.clamp(position.X, 12, math.max(12, area.X - size.X * factor - 12)),
            math.clamp(position.Y, 12, math.max(12, area.Y - height * factor - 12)))
        local at, dimensions = UDim2.fromOffset(position.X, position.Y), UDim2.fromOffset(size.X, height)
        if smooth then
            animate(window, {Position = at, Size = dimensions}, duration or 0.12)
            animate(windowShadow, {Position = at + UDim2.fromOffset(0, 5), Size = dimensions}, duration or 0.12)
        else
            window.Position, window.Size = at, dimensions
            windowShadow.Position, windowShadow.Size = at + UDim2.fromOffset(0, 5), dimensions
        end
        collapseButton.Text = collapsed and "+" or "−"
        window:SetAttribute("collapsed", collapsed)
    end
    local function open()
        if state.closing then return end
        for _, other in ipairs(toolWindows) do
            if other.window ~= window then other.hide() end
        end
        epoch += 1 closing, pointer = false, nil
        local bodyTween = state.tweens[body]
        if bodyTween then bodyTween:Cancel() state.tweens[body] = nil end
        window.Visible, windowShadow.Visible = true, true
        body.Visible, body.GroupTransparency = not collapsed, 0
        place(false)
        local dimensions, at = window.Size, window.Position
        window.Size, window.Position = dimensions - UDim2.fromOffset(12, 12), at + UDim2.fromOffset(6 * windowScale.Scale, 6 * windowScale.Scale)
        window.GroupTransparency, windowShadow.BackgroundTransparency = 1, 1
        animate(window, {GroupTransparency = 0, Position = at, Size = dimensions}, 0.24)
        animate(windowShadow, {BackgroundTransparency = 0.65}, 0.24)
        updateToolRows()
    end
    local function close()
        if closing or not window.Visible then return end
        epoch += 1 local version = epoch closing, pointer = true, nil
        for _, box in ipairs(body:QueryDescendants("TextBox")) do box:ReleaseFocus() end
        animate(window, {GroupTransparency = 1, Size = window.Size - UDim2.fromOffset(12, 12),
            Position = window.Position + UDim2.fromOffset(6 * windowScale.Scale, 6 * windowScale.Scale)}, 0.22)
        animate(windowShadow, {BackgroundTransparency = 1}, 0.22)
        after(0.24, function()
            if version ~= epoch then return end
            window.Visible, windowShadow.Visible, closing = false, false, false
            place(false)
        end)
    end
    connect(closeButton.Activated, close)
    connect(collapseButton.Activated, function()
        if closing or state.closing then return end
        window.GroupTransparency, windowShadow.BackgroundTransparency = 0, 0.65
        epoch += 1 local version = epoch collapsed = not collapsed
        if collapsed then
            animate(body, {GroupTransparency = 1}, 0.12)
            after(0.13, function() if version == epoch then body.Visible = false end end)
        else
            body.Visible, body.GroupTransparency = true, 1
            after(0.12, function() if version == epoch then animate(body, {GroupTransparency = 0}, 0.24) end end)
        end
        place(true, 0.36)
    end)
    connect(header.InputBegan, function(input)
        if closing or state.closing then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            window.GroupTransparency, windowShadow.BackgroundTransparency = 0, 0.65
            pointer = {input = input, start = input.Position, position = position or Vector2.zero}
        end
    end)
    connect(Input.InputChanged, function(input)
        if not pointer then return end
        local mouse = pointer.input.UserInputType == Enum.UserInputType.MouseButton1
        if (mouse and input.UserInputType ~= Enum.UserInputType.MouseMovement) or (not mouse and input ~= pointer.input) then return end
        local delta = input.Position - pointer.start
        position = pointer.position + Vector2.new(delta.X, delta.Y) place(true)
    end)
    connect(Input.InputEnded, function(input) if pointer and pointer.input == input then pointer = nil end end)
    connect(Input.WindowFocusReleased, function() pointer = nil end)
    connect(root:GetPropertyChangedSignal("AbsoluteSize"), function() if window.Visible and not closing then place(false) end end)
    return window, body, open
end
local function toolToggle(parent, name, label, y, getter, setter)
    local row = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, ZIndex = 122})
    text(row, "label", label, UDim2.fromOffset(24, 9), UDim2.new(1, -108, 0, 24), 13, white, true)
    local switch = make("TextButton", row, {Name = "switch", Text = "", Position = UDim2.new(1, -68, 0, 8),
        Size = UDim2.fromOffset(44, 24), BackgroundColor3 = Halloween.off,
        BackgroundTransparency = 0.15, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 123})
    round(switch, 12)
    local switchRing = stroke(switch, highlight, 1)
    local knob = make("Frame", switch, {Name = "knob", Position = UDim2.fromOffset(4, 4),
        Size = UDim2.fromOffset(16, 16), BackgroundColor3 = muted, BorderSizePixel = 0, ZIndex = 124})
    round(knob, 8)
        switch:SetAttribute("xv_window_animation", true)
    knob:SetAttribute("xv_window_animation", true)
    local lastOn
    local function update()
        local on = getter() == true
        if on == lastOn then return end
        switch:SetAttribute("on", on)
        switchRing.Transparency = on and 0.55 or 1
        local trackColor = on and accent or Halloween.off
        local knobProperties = {Position = UDim2.fromOffset(on and 24 or 4, 4),
            BackgroundColor3 = on and white or muted}
        if lastOn == nil then
            switch.BackgroundColor3 = trackColor
            knob.Position, knob.BackgroundColor3 = knobProperties.Position, knobProperties.BackgroundColor3
        else
            animate(switch, {BackgroundColor3 = trackColor}, 0.18)
            animate(knob, knobProperties, 0.18)
        end
        lastOn = on
    end
    update()
    connect(switch.Activated, function()
        setter(not (getter() == true)) update()
        if state.persistSettings then state.persistSettings() end
    end)
    toolRows[#toolRows + 1] = update
    return row
end
local function toolSection(parent, name, y, height)
    local section = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(12, y),
        Size = UDim2.new(1, -24, 0, height), BackgroundColor3 = cardColor,
        BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 0})
    round(section, 16) stroke(section, accent, 0.6)
    return section
end
local function toolDivider(parent, name, y, inset)
    inset = inset or 24
    return make("Frame", parent, {Name = name, Position = UDim2.fromOffset(inset, y),
        Size = UDim2.new(1, -inset * 2, 0, 1), BackgroundColor3 = accent,
        BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 1})
end
updateToolRows = function()
    for _, update in ipairs(toolRows) do pcall(update) end
end
local retypeButton = button(tabPages[1], "retype", "RETYPE", UDim2.new(0, 0, 1, -30), UDim2.new(1/2, -4, 0, 26))
local adminButton = button(tabPages[1], "admin_abuse_helper", "ADMIN", UDim2.new(1/2, 4, 1, -30), UDim2.new(1/2, -4, 0, 26))
for _, footerButton in ipairs({clear, senderButton, fpsButton, retypeButton, adminButton}) do
    footerButton.TextSize = 13
    footerButton.TextScaled = true
    make("UITextSizeConstraint", footerButton, {MinTextSize = 10, MaxTextSize = 13})
    footerButton:SetAttribute("xv_window_animation", true)
    make("UIPadding", footerButton, {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3)})
end
local adminWindow, adminBody, openAdminWindow = makeToolWindow("admin_abuse_helper_window", "Admin Abuse Helper", Vector2.new(390, 270))
local adminStatus = text(adminBody, "status", "Local Helper Off", UDim2.fromOffset(12, 0), UDim2.new(1, -24, 0, 24), 12, highlight, true)
toolDivider(adminBody, "status_divider", 26, 12)
toolSection(adminBody, "helper_options_panel", 30, 126)
toolDivider(adminBody, "auto_buy_divider", 72)
toolDivider(adminBody, "anti_ragdoll_divider", 114)
toolDivider(adminBody, "footer_divider", 160, 12)
local helperRuntimeLoaded = false
local function loadHelperRuntime()
    if helperRuntimeLoaded then return end
    local controls, authority, impactSignal
    local ok = pcall(function()
        local controllers = ReplicatedStorage:FindFirstChild("Controllers")
        local controller = controllers and controllers:FindFirstChild("CharacterController")
        if controller then controls = require(controller).Controls end
        local shared = ReplicatedStorage:FindFirstChild("Shared")
        local module = shared and shared:FindFirstChild("ServerAuthority")
        if module then authority = require(module).isEnabled end
    end)
    if not ok then return end
    helperRuntimeLoaded = true
    -- Observe the existing combat remote. Reading Start's upvalues avoids
    -- creating or guessing an obfuscated remote name through Net.
    pcall(function()
        local read = (type(getupvalues) == "function" and getupvalues) or (debug and debug.getupvalues)
        local controllers = ReplicatedStorage:FindFirstChild("Controllers")
        local module = controllers and controllers:FindFirstChild("CombatController")
        if not read or not module then return end
        local combat = require(module)
        if type(combat.Start) ~= "function" then return end
        local values = read(combat.Start)
        if type(values) ~= "table" then return end
        local remote
        for _, value in pairs(values) do
            if typeof(value) == "Instance" and value:IsA("RemoteEvent") then
                if remote then return end -- Never guess between unrelated events.
                remote = value
            end
        end
        if remote then impactSignal = remote.OnClientEvent end
    end)
    if adminHelper then adminHelper:setRuntime(controls, authority, impactSignal) end
end
adminHelper = createAdminHelper(player, RunService, saved.adminAbuse, function(h)
    if adminStatus then adminStatus.Text = h.status end
    if state.persistSettings then state.persistSettings() end
end,
    {camera = workspace.CurrentCamera})
toolToggle(adminBody, "auto_buy", "Auto Buy Brainrots", 30,
    function() return adminHelper and adminHelper.autoBuy end,
    function(v) if adminHelper then adminHelper:setAutoBuy(v) end end)
toolToggle(adminBody, "anti_ragdoll", "Anti-Ragdoll", 72,
    function() return adminHelper and adminHelper.antiRagdoll end,
    function(v) if adminHelper then if v then loadHelperRuntime() end adminHelper:setAntiRagdoll(v) end end)
toolToggle(adminBody, "lock_position", "Lock Position (Input)", 114,
    function() return adminHelper and adminHelper.lockPosition end,
    function(v) if adminHelper then if v then loadHelperRuntime() end adminHelper:setLockPosition(v) end end)
local adminInfo = text(adminBody, "info", "Locks Your Movement. Hits Can Still Push You.", UDim2.fromOffset(12, 166),
    UDim2.new(1, -24, 0, 24), 11, muted)
adminInfo.Size = UDim2.new(1, -68, 0, 24)
Halloween.ornamentRow(adminBody, "halloween_footer_ornaments", UDim2.new(1, -12, 0, 166), 24, {"spider"}, true, 123)
connect(adminButton.Activated, openAdminWindow)

-- Drag, resize and collapse.
local handles = {}
for _, corner in ipairs({"top_right", "bottom_right"}) do
    local h = make("TextButton", panel, {Name = "resize_" .. corner, Text = corner == "bottom_right" and "◢" or "",
        Position = corner == "top_right" and UDim2.new(1, -18, 0, 0) or UDim2.new(1, -18, 1, -18),
        Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, TextColor3 = accent,
        TextTransparency = 0.3, TextSize = 12, AutoButtonColor = false, ZIndex = 20})
    handles[corner] = h
end
fit = function(smooth, duration)
    if not state.alive or state.closing then return end
    local usable = root.AbsoluteSize
    if usable.X < 10 or usable.Y < 10 then return end
    local mobile = mobileLayout()
    if not mobile then
        state.width = math.clamp(state.width, 300, math.max(300, math.min(600, usable.X - 24)))
        state.height = math.clamp(state.height, 560, math.max(560, math.min(700, usable.Y - 24)))
    end
    local w = state.collapsed and 300 or (mobile and math.min(state.width, 300) or state.width)
    local h = state.collapsed and 86 or (mobile and math.min(state.height, 704) or state.height)
    local factor = fitScale(w, h, usable)
    scale.Scale, shadowScale.Scale = factor, factor
    state.x = math.clamp(state.x or (usable.X - w * factor) / 2, -(w * factor - 40), usable.X - 40)
    state.y = math.clamp(state.y or (usable.Y - h * factor) / 2, -(h * factor - 40), usable.Y - 40)
    local props = {Position = UDim2.fromOffset(state.x, state.y), Size = UDim2.fromOffset(w, h)}
    if smooth then animate(panel, props, duration or 0.12)
    else for key, value in pairs(props) do panel[key] = value end end
    local shadowProps = {Position = props.Position + UDim2.fromOffset(0, 5), Size = props.Size}
    if smooth then animate(shadow, shadowProps, duration or 0.12)
    else for key, value in pairs(shadowProps) do shadow[key] = value end end
    for _, handle in pairs(handles) do handle.Visible = not state.collapsed and not mobile end
    expand.Text = state.collapsed and "+" or "−"
    gui:SetAttribute("collapsed", state.collapsed)
    gui:SetAttribute("mobile_layout", mobile)
end
local pointer
local function beginPointer(input, mode)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
    pointer = {input = input, mode = mode, start = input.Position, x = state.x, y = state.y,
        width = state.width, height = state.height, factor = scale.Scale}
    animate(panelStroke, {Transparency = 0.14})
end
connect(header.InputBegan, function(input) beginPointer(input, "move") end)
for mode, handle in pairs(handles) do connect(handle.InputBegan, function(input) beginPointer(input, mode) end) end
connect(Input.InputChanged, function(input)
    if not pointer then return end
    local mouse = pointer.input.UserInputType == Enum.UserInputType.MouseButton1
    if (mouse and input.UserInputType ~= Enum.UserInputType.MouseMovement) or (not mouse and input ~= pointer.input) then return end
    local delta = input.Position - pointer.start
    if pointer.mode == "move" then state.x, state.y = pointer.x + delta.X, pointer.y + delta.Y
    else
        state.width = pointer.width + delta.X / pointer.factor
        if pointer.mode == "top_right" then
            state.height = math.clamp(pointer.height - delta.Y / pointer.factor, 560, 700)
            state.y = pointer.y + (pointer.height - state.height) * pointer.factor
        else state.height = pointer.height + delta.Y / pointer.factor end
    end
    fit(true)
end)
local function endPointer() pointer = nil animate(panelStroke, {Transparency = 0.38}) end
connect(Input.InputEnded, function(input) if pointer and pointer.input == input then endPointer() end end)
connect(Input.WindowFocusReleased, endPointer)
connect(root:GetPropertyChangedSignal("AbsoluteSize"), function() fit(false) end)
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
connect(expand.Activated, function() setCollapsed(not state.collapsed) end)
connect(player:GetPropertyChangedSignal("DisplayName"), function() display.Text = player.DisplayName end)
after(0, function()
    local ok, url = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    if state.alive and ok then avatar.Image = url end
end)

local function resolve(rootObject, names)
    local current = rootObject
    for _, name in ipairs(names) do
        current = current and current:FindFirstChild(name)
        if not current then return nil end
    end
    return current
end

local boxActiveConnection
local function refreshCodeObjects()
    local box = resolve(playerGui, {"Codes", "Codes", "CodeRedeem", "TextBox"})
    local confirm = resolve(playerGui, {"Codes", "Codes", "Confirm"})
    if not box or not box:IsA("TextBox") or not confirm or not confirm:IsA("GuiButton") then
        if boxActiveConnection then boxActiveConnection:Disconnect() boxActiveConnection = nil end
        codeBox, codeButton, buttonConnected, codeBoxReady = nil, nil, false, false
        return
    end
    if confirm ~= codeButton then buttonConnected = false end
    if box ~= codeBox then
        if boxActiveConnection then boxActiveConnection:Disconnect() end
        codeBox = box
        codeBoxReady = box.Active
        boxActiveConnection = connect(box:GetPropertyChangedSignal("Active"), function()
            if box ~= codeBox then return end
            codeBoxReady = false
            if not box.Active then return end
            defer(function()
                if box ~= codeBox or not box.Active then return end
                codeBoxReady = true
                if flight and flight.box == box then
                    local missed = flight
                    flight = nil
                    local ok, err = pcall(missed.callback, false, "Game Reply Not Captured")
                    if not ok then warn("XV Redeemer: " .. tostring(err)) end
                end
                if engine then engine:wake() end
            end)
        end)
    end
    codeButton = confirm
end
local function adapterReady()
    if state.retypeBatch then return false, "Retyping Recent Announcements..." end
    if not notificationRemote or not notificationRemote:IsDescendantOf(ReplicatedStorage) then
        return false, readyReason or "Waiting For The Announcement Event"
    end
    if not notification or not state.responsesConnected then return false, "Response Listener Unavailable" end
    if type(firesignal) ~= "function" or type(getconnections) ~= "function" then return false, "Executor Needs Firesignal And Getconnections" end
    if not codesEnabled then return false, "Codes Are Disabled By The Game" end
    if flight or (engine and engine.pending) then return false, "Waiting For The Game To Finish" end
    if not codeBox or not codeBox.Parent or not codeButton or not codeButton.Parent then refreshCodeObjects() end
    if not codeBox or not codeButton then return false, "Waiting For The Game's Code Box" end
    if not codeBox.Active or not codeBoxReady then return false, "Waiting For The Game To Finish" end
    if not buttonConnected then
        buttonConnected = #getconnections(codeButton.Activated) > 0
        if not buttonConnected then return false, "Waiting For The Confirm Button" end
    end
    return true
end
refresh = function()
    if not engine or not state.alive then return end
    if updateToolRows then updateToolRows() end
    for _, update in ipairs(toggles) do update() end
    amount.Text = tostring(engine.amount)
    amount.TextTransparency = engine.partsMode and 0 or 0.55
    countHint.Text = engine.partsMode and "Parts Required"
        or (engine.guess and "Guess Each Part" or "Single Code")
    statusLabel.Text = titleCase(engine.status)
    local collected = #engine.parts
    local target = engine.partsMode and engine.amount or 1
    local shown = math.min(collected, target)
    local fraction = math.clamp(shown / target, 0, 1)
    local unknownTotal = engine.guess or engine.autoWaiting
    progressCount.Text = engine.autoWaiting and "Armed" or (engine.guess
        and (collected .. (collected == 1 and " Part" or " Parts"))
        or (engine.partsMode and (shown .. " / " .. target .. " Parts")
        or (shown .. " / 1 Code")))
    if lastPartsRevision ~= engine.partsRevision then
        lastPartsRevision = engine.partsRevision
        preview.Text = collected > 0 and table.concat(engine.parts, " + ")
            or (engine.autoWaiting and "Waiting For Sammy..." or "Waiting For Parts...")
        preview.TextColor3 = collected > 0 and highlight or muted
    end
    local mode = unknownTotal and ((engine.pending and not engine.halted) and "Checking" or "Waiting") or "Parts"
    local static = state.fps and state.fps.enabled
    local modeKey = mode .. (static and "Static" or "Animated")
    if lastProgressMode ~= modeKey then
        lastProgressMode, lastProgress = modeKey, -1
        local old = state.tweens[progressFill]
        if old then old:Cancel() state.tweens[progressFill] = nil end
        progressFill.Position = UDim2.fromScale(0, 0)
        progressFill.Visible = mode ~= "Waiting"
        if mode == "Checking" then
            progressFill.Size = UDim2.fromScale(0.22, 1)
            if not static then
                local sweep = Tween:Create(progressFill, TweenInfo.new(0.65, Enum.EasingStyle.Sine,
                    Enum.EasingDirection.InOut, -1, true), {Position = UDim2.fromScale(0.78, 0)})
                state.tweens[progressFill] = sweep
                sweep:Play()
            end
        else progressFill.Size = UDim2.fromScale(0, 1) end
    end
    if mode == "Parts" and lastProgress ~= fraction then
        lastProgress = fraction
        if fraction == 0 then
            if state.tweens[progressFill] then state.tweens[progressFill]:Cancel() end
            progressFill.Size = UDim2.fromScale(0, 1)
        else animate(progressFill, {Size = UDim2.fromScale(fraction, 1)}, 0.14) end
    end
    progressTrack:SetAttribute("collected", collected)
    progressTrack:SetAttribute("target", unknownTotal and -1 or target)
    progressTrack:SetAttribute("fraction", unknownTotal and -1 or fraction)
    progressTrack:SetAttribute("activity", mode)
    dot.BackgroundColor3 = (engine.enabled or engine.autoMode) and Halloween.green or muted
    if state.headerDot then state.headerDot.BackgroundColor3 = dot.BackgroundColor3 end
    gui:SetAttribute("enabled", engine.enabled)
    gui:SetAttribute("auto_mode", engine.autoMode)
    gui:SetAttribute("auto_waiting", engine.autoWaiting)
    gui:SetAttribute("parts_collected", #engine.parts)
    gui:SetAttribute("status", engine.status)
    gui:SetAttribute("last_response", engine.lastResponse)
    gui:SetAttribute("last_submitted", engine.lastSubmitted)
    gui:SetAttribute("submissions", engine.submissions or 0)
    gui:SetAttribute("ready", notificationRemote ~= nil and state.responsesConnected == true)
    gui:SetAttribute("submission_method", "Button")
    gui:SetAttribute("collection_latency_ms", (engine.lastLatency or 0) * 1000)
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
local webhookHttp = game:GetService("HttpService")
local webhookRequest = type(request) == "function" and request
    or (type(http_request) == "function" and http_request)
    or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
local webhookRecognizer
local function recognizeWebhookReward(message)
    if not webhookRecognizer then
        local animalsData
        pcall(function()
            local datas = ReplicatedStorage:FindFirstChild("Datas")
            local animals = datas and datas:FindFirstChild("Animals")
            if animals then animalsData = require(animals) end
        end)
        webhookRecognizer = createWebhookRewardRecognizer(animalsData)
    end
    return webhookRecognizer(message)
end
redemptionWebhook = createRedemptionWebhook(Config, {
    defer = defer, cancel = cancelJob, now = os.clock, request = webhookRequest,
    encode = function(payload) return webhookHttp:JSONEncode(payload) end,
    recognizeReward = recognizeWebhookReward,
    changed = function(w)
        gui:SetAttribute("webhook_status", w.status)
        gui:SetAttribute("webhook_enabled", Config.WebhookEnabled == true)
        gui:SetAttribute("webhook_posts", w.postedCount)
        gui:SetAttribute("webhook_failures", w.failedCount)
    end,
}, saved.webhook)
state.webhook = redemptionWebhook
gui:SetAttribute("webhook_status", redemptionWebhook.status)
gui:SetAttribute("webhook_enabled", Config.WebhookEnabled == true)
local function submitCode(code, callback)
    local box, confirm = codeBox, codeButton
    local record = {at = os.clock(), outcome = "pending",
        replay = state.retypeSafety and state.retypeReplay and state.retypeReplay.generation or nil}
    state.submissionLedger[code] = record
    local function completed(success, message)
        local lower = tostring(message or ""):lower()
        if success then record.outcome = "success"
        elseif lower == "textbox rejected the code" or lower == "confirm button could not be activated" then record.outcome = "local"
        elseif lower:find("invalid code", 1, true) or lower:find("code is invalid", 1, true)
            or (lower:find("already", 1, true) and lower:find("redeem", 1, true))
            or lower:find("expired", 1, true) or lower:find("sold out", 1, true)
            or lower:find("please wait", 1, true) or lower:find("cooldown", 1, true)
            or lower:find("too fast", 1, true) or lower:find("try again later", 1, true) then record.outcome = "definite"
        else record.outcome = "uncertain" end
        callback(success, message)
    end
    flight = {callback = completed, box = box, code = code}
    box.Text = code
    if box.Text ~= code then flight = nil completed(false, "Textbox Rejected The Code") return end
    local ok = pcall(firesignal, confirm.Activated)
    if not ok then flight = nil completed(false, "Confirm Button Could Not Be Activated") end
end
engine = createEngine(Config, {
    now = os.clock, after = after, defer = defer, cancel = cancelJob,
    changed = requestRefresh, ready = adapterReady,
    ensureSetup = function() if ensureSetup then ensureSetup() end end,
    clearTextbox = function()
        if codeBox and codeBox.Parent and codeBox.Active and not flight then codeBox.Text = "" end
    end,
    submit = submitCode,
    skipReplayCode = function(code) return state.skipReplayCode and state.skipReplayCode(code) end,
}, saved)
state.engine = engine
state.fps = createFPSController(function(f)
    if not state.alive then return end
    fpsButton.Text = f.busy and "Boosting..." or (f.enabled and "FPS Boost On" or "FPS Boost")
    fpsButton:SetAttribute("on", f.enabled)
    gui:SetAttribute("fps_boost", f.enabled)
    gui:SetAttribute("fps_boost_busy", f.busy)
    gui:SetAttribute("fps_textures_removed", f.textures)
    gui:SetAttribute("fps_properties_changed", f.changedProperties)
    gui:SetAttribute("fps_tracks_stopped", f.stoppedTracks)
    refresh()
    if state.persistSettings then state.persistSettings() end
end)
connect(fpsButton.Activated, function() state.fps:setEnabled(not state.fps.enabled) end)
state.config = Config
state.snapshot = function()
    local snapshot = engine:snapshot()
    snapshot.fpsBoost = state.fps.enabled
    snapshot.webhook = redemptionWebhook and redemptionWebhook:snapshot() or {}
    snapshot.submissionLedger = state.submissionLedger
    snapshot.adminAbuse = adminHelper and adminHelper:snapshot() or {}
    snapshot.width, snapshot.height, snapshot.x, snapshot.y = state.width, state.height, state.x, state.y
    snapshot.collapsed = state.collapsed
    snapshot.senderPosition, snapshot.senderCollapsed = senderPosition, senderCollapsed
    snapshot.senderOpen = senderWindow.Visible and not senderClosing
    return snapshot
end
connect(close.Activated, function()
    if state.closing then return end
    if state.persistSettings then state.persistSettings(true) end
    state.closing = true
    engine:stop()
    if adminHelper then adminHelper:stop() end
    pointer, senderPointer = nil, nil
    announcementBox:ReleaseFocus()
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    local targetSize = panel.Size - UDim2.fromOffset(12, 12)
    local targetPosition = panel.Position + UDim2.fromOffset(6 * scale.Scale, 6 * scale.Scale)
    animate(panel, {GroupTransparency = 1, Size = targetSize, Position = targetPosition}, 0.22)
    animate(shadow, {BackgroundTransparency = 1, Size = targetSize,
        Position = targetPosition + UDim2.fromOffset(0, 5)}, 0.22)
    if senderWindow.Visible then animate(senderWindow, {GroupTransparency = 1}, 0.18) end
    if senderShadow.Visible then animate(senderShadow, {BackgroundTransparency = 1}, 0.18) end
    for _, tool in ipairs(toolWindows) do
        if tool.window.Visible then animate(tool.window, {GroupTransparency = 1}, 0.18) end
        if tool.shadow.Visible then animate(tool.shadow, {BackgroundTransparency = 1}, 0.18) end
    end
    after(0.24, state.stop)
end)
connect(gui.Destroying, function() if state.alive then state.stop() end end)
local objectRefreshQueued = false
connect(playerGui.DescendantAdded, function(child)
    if child.Name == "Codes" or child.Name == "TextBox" or child.Name == "Confirm" then
        if objectRefreshQueued then return end
        objectRefreshQueued = true
        defer(function()
            objectRefreshQueued = false
            if state.alive then refreshCodeObjects() engine:wake() end
        end)
    end
end)

state.settingsRestoring = true
state.skipReplayCode = function(code)
    local record = state.submissionLedger[code]
    if not record then return false end
    if record.outcome == "pending" or record.outcome == "uncertain" then return true end
    local generation = state.retypeReplay and state.retypeReplay.generation
    return state.retypeSafety and record.outcome ~= "local" and record.replay ~= generation
end
state.persistSettings = function(immediate)
    if not state.alive or state.closing or state.settingsRestoring or not engine then return end
    local function writePreferences()
        state.settingsJob = nil
        if not state.alive or state.closing then return end
        local value = engine:snapshot()
        if engine.autoMode and engine.manualBeforeAuto then
            local manual = engine.manualBeforeAuto
            value.enabled, value.guess, value.partsMode = manual.enabled, manual.guess, manual.partsMode
            value.partsModeBeforeGuess = manual.partsModeBeforeGuess
        end
        value.fpsBoost = state.fps and state.fps.enabled or false
        value.adminAbuse = adminHelper and adminHelper:snapshot() or {}
        local ok, reason = env.__xv_settings_store:save(value)
        if gui and gui.Parent then
            gui:SetAttribute("settings_saved", ok)
            gui:SetAttribute("settings_save_status", reason)
        end
    end
    if immediate then
        if state.settingsJob then cancelJob(state.settingsJob) state.settingsJob = nil end
        writePreferences()
    elseif not state.settingsJob then state.settingsJob = after(0.2, writePreferences) end
end
state.routeAnnouncement = function(replayed, ...)
    if not state.alive or not engine then return false end
    local message, _, _, location, sender, _, remove = ...
    if remove or location ~= "Top" or type(message) ~= "string" or tonumber(sender) ~= Config.SammyUserId then return false end
    if not replayed then state.retypeSafety = false end
    local plain = message:gsub("<[^>]*>", ""):gsub("&apos;", "'"):gsub("&amp;", "&")
    local _xvPlainRA = plain:gsub("%.+", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local codeMarker = xvExtractCodeAfterTrigger(_xvPlainRA) ~= nil
    if engine.autoMode and codeMarker then
        local accepted = engine:receive(...)
        return accepted
    end
    if codeMarker and not engine.enabled then
        engine:setEnabled(true)
        if ensureSetup then pcall(ensureSetup) end
    end
    return engine:receive(...)
end
state.retypeReplay = createRetypeReplay(Config, {
    now = os.clock,
    blocked = function()
        return flight ~= nil or engine.pending ~= nil,
            "A Game Request Is Still Pending"
    end,
    modeEnabled = function() return engine.enabled or engine.autoMode end,
    beginBatch = function() state.retypeBatch, state.retypeSafety = true, true end,
    resetCollections = function()
        engine:clear(false)
    end,
    dispatch = function(...) state.routeAnnouncement(true, ...) end,
    endBatch = function(ok)
        state.retypeBatch = false
        if ok then engine:wake() end
        requestRefresh()
    end,
})
connect(retypeButton.Activated, function()
    ensureSetup()
    local ok, reason = state.retypeReplay:run()
    if not ok then engine.status = reason requestRefresh() end
end)

local announcementConnection
local function bindNotificationRemote()
    if not notification or type(notification.Start) ~= "function" then return false end
    local getupv = (type(getupvalues) == "function" and getupvalues)
        or (debug and type(debug.getupvalues) == "function" and debug.getupvalues)
    if not getupv then return false end
    local ok, upvalues = pcall(getupv, notification.Start)
    if not ok then return false end
    local found
    for _, value in pairs(upvalues) do
        if typeof(value) == "Instance" and value:IsA("RemoteEvent") and value:IsDescendantOf(ReplicatedStorage) then
            if found and found ~= value then readyReason = "announcement event is ambiguous" return false end
            found = value
        end
    end
    if not found then return false end
    if notificationRemote == found and announcementConnection and announcementConnection.Connected then return true end
    if announcementConnection then announcementConnection:Disconnect() end
    notificationRemote = found
    announcementConnection = connect(found.OnClientEvent, function(...)
        state.retypeReplay:capture(...)
        state.routeAnnouncement(false, ...)
    end)
    gui:SetAttribute("announcement_remote", found:GetFullName())
    connect(found.AncestryChanged, function()
        if state.alive and not found:IsDescendantOf(ReplicatedStorage) and notificationRemote == found then
            announcementConnection:Disconnect()
            notificationRemote = nil
            readyReason = "announcement event changed · reconnecting"
            defer(function() bindNotificationRemote() engine:wake() end)
        end
    end)
    return true
end
local function installResponses()
    if state.responsesConnected then return end
    local expectedSource = codesScript:GetFullName()
    for _, name in ipairs({"Success", "Error"}) do
        local original = notification[name]
        if type(original) ~= "function" then error("notification response methods changed") end
        local wrapper
        wrapper = function(self, message, ...)
            local caller = debug.info(2, "s")
            local pending = flight
            -- Only the actual CodesController response belongs to this attempt.
            -- Normal notifications and other controllers are forwarded without collection.
            if state.alive and pending and caller == expectedSource and not pending.box.Active then
                local code, nativeMessage = pending.code, tostring(message or "")
                local reporter, isSuccess = redemptionWebhook, name == "Success"
                flight = nil
                local ok, err = pcall(pending.callback, isSuccess, nativeMessage)
                if not ok then warn("XV Redeemer: " .. tostring(err)) end
                if isSuccess and reporter then
                    local reported = pcall(reporter.successful, reporter, code, nativeMessage)
                    if not reported then warn("XV Redeemer: Webhook Reporting Failed") end
                end
            end
            return original(self, message, ...)
        end
        notification[name] = wrapper
        table.insert(state.restore, function() if notification[name] == wrapper then notification[name] = original end end)
    end
    state.responsesConnected = true
end
state.lifecycle = {
    state = state, engine = engine, rep = ReplicatedStorage, refresh = refresh,
    resolve = resolve, connect = connect, after = after, defer = defer,
    bind = bindNotificationRemote, installResponses = installResponses,
    refreshCodeObjects = refreshCodeObjects,
}
state.lifecycle.capable = function(c)
    -- Soft-fail: firesignal + getconnections required for response interception;
    -- debug.getupvalues is optional — GUI and auto-redeem still work without it.
    return type(firesignal) == "function" and type(getconnections) == "function"
end
state.lifecycle.applyControllers = function(c)
    codesScript, notification = c.codesScript, c.notification
end
state.lifecycle.applyFlags = function(c)
    codesFlags = c.codesFlags
end
state.lifecycle.failCapability = function(c)
    readyReason = "Executor Needs Firesignal, Getconnections And Debug.getupvalues"
    c.engine.status = readyReason c.refresh()
end
state.lifecycle.failResponses = function(c, err)
    c.engine.status = "Response Listener Unavailable"
    gui:SetAttribute("error", tostring(err)) c.refresh()
end
state.lifecycle.finish = function(c)
    if notificationRemote then readyReason = nil end
    c.engine:wake() c.refresh()
end
state.lifecycle.controllers = function(c)
    local controllers = c.rep:WaitForChild("Controllers", 15)
    local noticeScript = controllers and controllers:WaitForChild("NotificationController", 15)
    c.codesScript = controllers and controllers:WaitForChild("CodesController", 15)
    if not c.state.alive then return false end
    if not noticeScript or not c.codesScript then
        c.engine.status = "Game Controllers Unavailable" c.refresh() return false
    end
    local ok, result = pcall(require, noticeScript)
    if not c.state.alive then return false end
    if not ok or type(result) ~= "table" then
        c.engine.status = "Notification Controller Unavailable" c.refresh() return false
    end
    c.notification = result c.applyControllers(c)
    return true
end
state.lifecycle.flags = function(c)
    local flagsScript = c.resolve(c.rep, {"Shared", "Flags", "CodesFlags"})
    if flagsScript then pcall(function() c.codesFlags = require(flagsScript) end) end
    c.applyFlags(c)
    if not c.codesFlags or not c.codesFlags.Enabled or not c.codesFlags.Enabled.Changed then return end
    local function updateCodesEnabled()
        local ok, value = pcall(function() return c.codesFlags.Enabled:Get() end)
        codesEnabled = ok and value == true c.engine:wake()
    end
    c.connect(c.codesFlags.Enabled.Changed, updateCodesEnabled)
    updateCodesEnabled()
end
state.lifecycle.announcement = function(c)
    if c.bind() then return end
    c.engine.status = "Waiting For The Announcement Event"
    for retry = 1, 5 do
        c.after(retry * 2, function()
            if c.bind() then
                c.engine.status = c.engine.enabled and "waiting for announcement..." or "auto redeem off"
                c.refresh() c.engine:wake()
            end
        end)
    end
end
state.lifecycle.network = function(c)
    local netContainer = c.resolve(c.rep, {"Packages", "Net"})
    if not netContainer then return end
    c.connect(netContainer.ChildAdded, function(child)
        if child:IsA("RemoteEvent") then c.defer(function() c.bind() c.engine:wake() end) end
    end)
end
state.lifecycle.run = function(c)
    if not c.capable(c) then c.failCapability(c) return end
    if not c.controllers(c) then return end
    c.flags(c)
    local connected, err = pcall(c.installResponses)
    if not connected then c.failResponses(c, err) return end
    c.refreshCodeObjects()
    c.announcement(c)
    c.network(c)
    c.finish(c)
end
local function setup()
    return state.lifecycle.run(state.lifecycle)
end
local setupStarted = false
ensureSetup = function()
    if setupStarted or not state.alive then return end
    setupStarted = true
    defer(function()
        local ok, err = pcall(setup)
        if not ok then
            gui:SetAttribute("error", tostring(err))
            engine.status = "Connection Setup Failed"
            refresh()
        end
        if not state.responsesConnected then setupStarted = false end
    end)
end
content.Visible, profile.Visible = not state.collapsed, not state.collapsed
senderBody.Visible = not senderCollapsed
fit(false)
refresh()
if saved.fpsBoost == true then state.fps:setEnabled(true) end
if saved.adminAbuse and (saved.adminAbuse.antiRagdoll or saved.adminAbuse.lockPosition) then loadHelperRuntime() end
if saved.adminAbuse and saved.adminAbuse.lockPosition then adminHelper:setLockPosition(true) end
state.settingsRestoring = false
state.persistSettings(true)
ensureSetup() -- Capture recent trusted announcements even while the switches are off.
animate(panel, {GroupTransparency = 0}, 0.28)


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
