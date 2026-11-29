-- XV Redeemer
local Config = {
    SammyUserId = 2678001507, -- Verified group owner: SpyderSammy.
    RequireSenderId = true,
    AcceptBareParts = true, -- Unlabelled Sammy messages; false = explicit "code:" / "part 1:" only.
    AcceptSentenceParts = true, -- Collect whole announcements using the native textbox cleanup.
    MinPartLength = 1,
    MaxCodeLength = 50, -- Native textbox limit after removing spaces/punctuation; longer parts stay visible.
    AutoSubmitBlacklist = {"FIRE", "Sammy", "FireDragon101", "taco"}, -- Skip complete guesses; keep every collected part.
    WebhookEnabled = true,
    WebhookDetail = "reward_and_code", -- Lowercase reward and code; no emojis.
    DefaultParts = 3,
    MaxParts = 12,
    BlacklistedMessages = {}, -- synonyms handled by trigger detection
    CacheSweepInterval = 2,
    ResponseTimeout = 18,
    SessionTimeout = 180,
    DuplicateWindow = 0, -- Optional text-only deduplication in seconds; 0 permits identical parts without IDs.
    MessageIdTTL = 600,
    AttemptTTL = 600,
    RedeemedTTL = 3600,
    CacheLimit = 256,
    -- Optional function(cleanText) -> part, partIndex. Source checks still apply.
    ExtractPart = nil,
    -- Optional function(errorText) -> "invalid", "rate", "used", "terminal", "unknown".
    ClassifyError = nil,
}

-- ════════════════════════════════════════════════════════
--  XV REDEEMER — CUSTOMISE EVERYTHING HERE
--  All changes take effect on next execute.
-- ════════════════════════════════════════════════════════
local XV = {}

-- ── IDENTITY ─────────────────────────────────────────────
XV.SammyUserId     = 2678001507   -- Roblox user ID of the code sender (SpyderSammy by default)
XV.RequireSenderId = true         -- true = only accept messages from SammyUserId

-- ── CODE COLLECTION ──────────────────────────────────────
XV.AcceptBareParts      = true    -- true = grab unlabelled Sammy messages as parts
XV.AcceptSentenceParts  = true    -- true = collect full announcements and clean them up
XV.MinPartLength        = 1       -- ignore parts shorter than this
XV.MaxCodeLength        = 50      -- discard codes longer than this after cleanup
XV.DefaultParts         = 3       -- default number of parts to wait for
XV.MaxParts             = 12      -- absolute ceiling on parts

-- Words/phrases that should NEVER be treated as a code part:
XV.AutoSubmitBlacklist  = {"FIRE", "Sammy", "FireDragon101", "taco"}

-- Words/phrases in a message that mark it as a control announcement, not a code:
XV.BlacklistedMessages  = {} -- synonyms now handled by trigger detection above

-- ── WEBHOOK ───────────────────────────────────────────────
XV.WebhookEnabled = true
XV.WebhookUrl     = "https://discord.com/api/webhooks/1576018974880047227/DVh3_G4rZPzutaQD9ubTNQ16W6W7dJoD0MHakDpxf920Ma5ldcJg68IYDPl83oS2NCLu"            -- paste your Discord webhook URL here
XV.WebhookDetail  = "reward_and_code"  -- "reward_and_code" | "code_only" | "reward_only"

-- ── TIMINGS & CACHE ───────────────────────────────────────
XV.ResponseTimeout    = 18    -- seconds to wait for a code redemption response
XV.SessionTimeout     = 180   -- seconds before an idle session is abandoned
XV.DuplicateWindow    = 0     -- seconds: 0 = allow identical parts; >0 = deduplicate by text
XV.CacheSweepInterval = 2     -- seconds between cache cleanup runs
XV.MessageIdTTL       = 600   -- seconds to remember a message ID (deduplication)
XV.AttemptTTL         = 600   -- seconds to remember a code attempt
XV.RedeemedTTL        = 3600  -- seconds to remember a successfully redeemed code
XV.CacheLimit         = 256   -- max entries per cache before pruning

-- ── UI ────────────────────────────────────────────────────
XV.PanelWidth  = 329   -- pixels wide  (original 470, 329 = 70%)
XV.PanelHeight = 600   -- pixels tall

-- Animated contour background (flowing pink lines on black)
XV.ContourBackground = false  -- animated background OFF (set true to bring it back)
XV.ContourSpeed      = 1      -- drift speed multiplier
XV.ContourLevels     = 14     -- how many contour lines (higher = denser)
XV.ContourOpacity    = 0.85   -- 0..1 brightness of the lines
XV.ContourDetail     = 3.4    -- screen pixels per contour sample (higher = faster, blurrier)
XV.LogoData = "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"  -- logo shown in every window header (base64 PNG)

-- Accent colour (the pink): R, G, B
XV.AccentR, XV.AccentG, XV.AccentB         = 255, 46, 147
-- Highlight colour (lighter pink on text/buttons):
XV.HighlightR, XV.HighlightG, XV.HighlightB = 255, 130, 190
-- Panel background (very dark):
XV.BgR, XV.BgG, XV.BgB                    = 11, 11, 13
-- Card background:
XV.CardR, XV.CardG, XV.CardB              = 22, 22, 26
-- ════════════════════════════════════════════════════════

-- Apply XV config into the existing Config table and palette
Config.SammyUserId             = XV.SammyUserId
Config.RequireSenderId         = XV.RequireSenderId
Config.AcceptBareParts         = XV.AcceptBareParts
Config.AcceptSentenceParts     = XV.AcceptSentenceParts
Config.MinPartLength           = XV.MinPartLength
Config.MaxCodeLength           = XV.MaxCodeLength
Config.DefaultParts            = XV.DefaultParts
Config.MaxParts                = XV.MaxParts
Config.AutoSubmitBlacklist     = XV.AutoSubmitBlacklist
Config.BlacklistedMessages     = XV.BlacklistedMessages
Config.WebhookEnabled          = XV.WebhookEnabled
Config.WebhookUrl              = XV.WebhookUrl ~= "" and XV.WebhookUrl or nil
Config.WebhookDetail           = XV.WebhookDetail
Config.ResponseTimeout         = XV.ResponseTimeout
Config.SessionTimeout          = XV.SessionTimeout
Config.DuplicateWindow         = XV.DuplicateWindow
Config.CacheSweepInterval      = XV.CacheSweepInterval
Config.MessageIdTTL            = XV.MessageIdTTL
Config.AttemptTTL              = XV.AttemptTTL
Config.RedeemedTTL             = XV.RedeemedTTL
Config.CacheLimit              = XV.CacheLimit

-- Quiet preference storage; dependencies are optional executor/JSON adapters.
function createSettingsStore(config, deps)
    config, deps = config or {}, deps or {}
    local path = "XVRedeemer.settings.json"
    local maxBytes = 16 * 1024
    local lastCanonical
    local function finite(value)
        return type(value) == "number" and value == value and value > -math.huge and value < math.huge
    end
    local maxParts = finite(config.MaxParts) and math.max(1, math.floor(config.MaxParts)) or 12
    local defaultParts = finite(config.DefaultParts) and math.clamp(math.floor(config.DefaultParts), 1, maxParts) or math.min(3, maxParts)
    local function options(value)
        return type(value) == "table" and value or {}
    end
    local function bounded(value, minimum, maximum, fallback, integral)
        if not finite(value) then return fallback end
        if integral then value = math.floor(value) end
        return math.clamp(value, minimum, maximum)
    end
    local function sanitize(value)
        value = options(value)
        local admin = type(value.adminAbuse) == "table" and value.adminAbuse or {}
        local clean = {
            enabled = value.enabled == true,
            guess = value.guess == true,
            partsMode = value.partsMode == true,
            autoMode = value.autoMode == true,
            amount = bounded(tonumber(value.amount), 1, maxParts, defaultParts, true),
            redeemed = options(value.redeemed),
            attempts = options(value.attempts),
            fpsBoost = value.fpsBoost == true,
            adminAbuse = {
                autoBuy = admin.autoBuy == true,
            },
        }
        if type(value.manualBeforeAuto) == "table" then
            local manual = value.manualBeforeAuto
            clean.manualBeforeAuto = {
                enabled = manual.enabled == true,
                guess = manual.guess == true,
                partsMode = manual.partsMode == true,
                partsModeBeforeGuess = manual.partsModeBeforeGuess == true,
            }
        end
        return clean
    end
    -- All data values are booleans/numbers; keys come only from the allowlist.
    -- This remains stable even if the supplied JSON encoder varies key order.
    local function canonical(value)
        if type(value) ~= "table" then return tostring(value) end
        local keys, result = {}, {}
        for key in pairs(value) do table.insert(keys, key) end
        table.sort(keys)
        for _, key in ipairs(keys) do
            table.insert(result, '"' .. key .. '":' .. canonical(value[key]))
        end
        return "{" .. table.concat(result, ",") .. "}"
    end
    local store = {path = path}
    function store:sanitize(value)
        return sanitize(value)
    end
    function store:load()
        lastCanonical = nil
        if type(deps.read) ~= "function" or type(deps.decode) ~= "function" then
            return nil, "unavailable"
        end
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
    function store:save(value)
        if type(deps.write) ~= "function" or type(deps.encode) ~= "function" then
            return false, "unavailable"
        end
        local clean = sanitize(value)
        local normalized = canonical(clean)
        if normalized == lastCanonical then return true, "unchanged" end
        local ok, raw = pcall(deps.encode, clean)
        if not ok or type(raw) ~= "string" or #raw == 0 or #raw > maxBytes then
            return false, "encode_failed"
        end
        local written, result = pcall(deps.write, path, raw)
        if not written or result == false then return false, "write_failed" end
        lastCanonical = normalized
        return true, "saved"
    end
    return store
end

-- Bounded local history of trusted announcements; explicit replay uses the shared router.
function createRetypeReplay(config, deps)
    local replay = {alive = true, busy = false, records = {}, serial = 0, generation = 0}
    local maxRecords = math.clamp(math.floor(tonumber(config.RetypeBufferLimit) or 32), 1, 128)
    local ttl = math.max(1, tonumber(config.RetypeBufferTTL) or 180)
    local maxLength = math.max(1, math.floor(tonumber(config.RetypeMessageLimit) or 1024))
    local seen = {}
    local function clean(value)
        return (value:gsub("<[^>]*>", ""):gsub("&lt;", "<"):gsub("&gt;", ">")
            :gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")):match("^%s*(.-)%s*$")
    end
    local function marker(value)
        local plain = clean(value):lower():gsub("[%.!,:;%s]+$", ""):gsub("%s+", " ")
        if plain:find("%f[%a]use%s+code%f[%A]") or plain:find("%f[%a]code%s+is%f[%A]") then return "code" end
        plain = plain:gsub("^the%s+riddle", "riddle")
        if plain:find("%f[%w_]riddle%f[^%w_]") then return "riddle" end
    end
    local function prune(now)
        local fresh = {}
        for _, record in ipairs(replay.records) do if now - record.at <= ttl then fresh[#fresh + 1] = record end end
        while #fresh > maxRecords do table.remove(fresh, 1) end
        replay.records = fresh
        seen = {}
        for _, record in ipairs(fresh) do if record.key then seen[record.key] = record end end
    end
    function replay:capture(message, duration, sound, location, sender, id, remove)
        if not self.alive or remove or location ~= "Top" or type(message) ~= "string"
            or tonumber(sender) ~= config.SammyUserId or #message == 0 or #message > maxLength then return false end
        local now, plain = deps.now(), clean(message)
        prune(now)
        local identity = id ~= nil and tostring(id) ~= "" and tostring(id) or nil
        local key = identity and (tostring(config.SammyUserId) .. ":" .. identity .. ":" .. plain) or nil
        if key and seen[key] then return false end
        -- Identical no-ID text may be two legitimate code parts; retain both.
        self.serial += 1
        local record = {message = message, duration = type(duration) == "number" and duration or nil,
            sender = config.SammyUserId, id = identity, key = key, plain = plain,
            at = now, serial = self.serial, marker = marker(message)}
        self.records[#self.records + 1] = record
        if key then seen[key] = record end
        prune(now)
        return true
    end
    function replay:selection()
        prune(deps.now())
        -- Reconstruct one recent session rather than mixing old codes and later riddles.
        local first = 1
        for index, record in ipairs(self.records) do
            if record.marker then first = index
            elseif index > 1 and record.at - self.records[index - 1].at > 8 then first = index end
        end
        local selected = {}
        for index = first, #self.records do selected[#selected + 1] = self.records[index] end
        return selected
    end
    function replay:run()
        if not self.alive or self.busy then return false, "Retype Is Already Running" end
        local blocked, reason = deps.blocked()
        if blocked then return false, reason or "A Game Request Is Still Pending" end
        if not deps.modeEnabled() then return false, "Choose A Code Mode First" end
        local selected = self:selection()
        if #selected == 0 then return false, "No Recent Sammy Announcements" end
        self.busy = true self.generation += 1
        -- beginBatch must suppress candidate submissions while the complete session is rebuilt.
        -- resetCollections must keep successful codes and the code-keyed uncertainty ledger.
        local ok, problem = pcall(function()
            deps.beginBatch()
            deps.resetCollections()
            for _, record in ipairs(selected) do
                if not self.alive then break end
                local syntheticId = "xv-retype:" .. self.generation .. ":" .. record.serial
                deps.dispatch(record.message, record.duration, nil, "Top", record.sender, syntheticId, false)
            end
        end)
        self.busy = false
        -- endBatch releases the gate and wakes once; it must run after a routing exception too.
        deps.endBatch(ok)
        if not ok then return false, "Retype Failed · Please Try Again" end
        return true, "Retyped " .. #selected .. " Recent Announcements"
    end
    function replay:stop() self.alive = false self.records = {} seen = {} end
    return replay
end


-- ── Ported from Traced_redeemer: classify a drop as "code" or "riddle" ──────
function _G.__SabClassifyDrop(raw)
    local text  = tostring(raw or "")
    local lower = text:lower()
    local words = {}
    for w in text:gmatch("[%w']+") do words[#words + 1] = w end
    local wordCount = #words
    if wordCount == 0 then return nil end
    local padded = " " .. lower:gsub("[^%w]", " ") .. " "
    if lower:find("?", 1, true) then return "riddle" end
    for _, phrase in ipairs({
        " what ", " how ", " which ", " whose ", " when ", " who ",
        " whats ", " where ", " why ", " guess ", " riddle ", " answer ",
    }) do
        if padded:find(phrase, 1, true) then return "riddle" end
    end
    if padded:find(" my ", 1, true) then return "riddle" end
    local multiword = wordCount >= 2
    local hasPlus = multiword and (padded:find(" plus ", 1, true) or lower:find("+", 1, true))
    if hasPlus then return "riddle" end
    if wordCount >= 4 and padded:find(" and ", 1, true) then return "riddle" end
    if lower:find("code", 1, true) then return "code" end
    for _, phrase in ipairs({ " redeem ", " type ", " enter ", " claim " }) do
        if padded:find(phrase, 1, true) then return "code" end
    end
    if wordCount >= 7 then return "riddle" end
    if wordCount == 1 then return "code" end
    if wordCount <= 3 then
        local good = 0
        for _, w in ipairs(words) do
            if #w >= 3 and ((w == w:upper() and w:match("%a")) or w:match("%d")) then
                good = good + 1
            end
        end
        if good == wordCount then return "code" end
    end
    return nil
end

-- ── Ported from Traced_redeemer: extract code word after trigger phrase ──────
local function xvExtractCodeAfterTrigger(raw)
    local patterns_leads = {
        "use", "using", "redeem", "type", "enter", "claim",
        "with", "grab", "got", "here is", "heres", "here's",
        "there is", "theres", "there's",
    }
    local patterns_articles = {
        "", "the%s+", "a%s+", "an%s+", "this%s+", "your%s+", "new%s+",
    }
    local patterns_pats = {
        "code%s+is", "codes?%s+are", "code%s+for", "code%s+to%s+use",
        "code%s*[:%-]", "new%s+code", "free%s+code", "secret%s+code",
        "working%s+code", "another%s+code",
    }
    local names = { "sammy" }
    -- build lead × article × code combos
    for _, lead in ipairs(patterns_leads) do
        local esc = lead:gsub("%s+", "%%s+")
        for _, article in ipairs(patterns_articles) do
            patterns_pats[#patterns_pats + 1] = esc .. "%s+" .. article .. "code"
        end
    end
    local lower = raw:lower()
    local bestEnd, bestFlag
    local function scan(pat, plain, flag)
        local i = 1
        while true do
            local ok, s, e = pcall(string.find, lower, pat, i, plain)
            if not ok or not s then break end
            if not bestEnd or e > bestEnd then bestEnd = e; bestFlag = flag end
            i = e + 1
        end
    end
    for _, pat in ipairs(patterns_pats) do scan(pat, false, false) end
    if lower:find("code") then
        for _, name in ipairs(names) do scan(name:lower(), true, true) end
    end
    if not bestEnd then return nil end
    local tail = raw:sub(bestEnd + 1)
    for pos, word in tail:gmatch("()([%w_]+)") do
        if #word >= 4 and word:match("%a") and (word:match("%u") or word:match("%d")) then
            return tail:sub(pos)
        end
    end
    return bestFlag and nil or ""
end

-- ── Ported from Traced_redeemer: system phrases to ignore ───────────────────
local xvSystemPhrases = {
    "font color", "fontcolour", "fontcolor", "font colour",
    "sammy has activated bubblegum machine",
    "sammy activated 2x luck", "sammy activated 6x luck",
    "sammy activated 8x luck", "sammy activated 10x luck",
    "sammy activated 12x luck", "sammy activated 15x luck",
    "sammy activated 20x luck", "sammy activated 25x luck",
    "sammy activated 30x luck", "sammy activated 35x luck",
    "sammy activated", "coins shop", "brainrot trader",
    "robux shop", "robuxshop", "spin wheel", "spinwheel",
    "trade plaza", "tradeplaza", "event has started",
    "allowfriends", "setcreatorid", "to buy this",
    "your base is already locked", "your base is full",
    "request failed", "you locked your base for",
    "you got a free spin", "broke into your base",
    "someone is stealing", "trade has been completed",
    "event has been activated", "has been activated",
    "base is already locked", "brainrot express has arrived",
    "brainrot express leaving in",
}
local xvSystemPhrasesCompact = {}
do
    local seen = {}
    for _, phrase in ipairs(xvSystemPhrases) do
        local c = phrase:lower():gsub("[^%w]", "")
        if c ~= "" and not seen[c] then seen[c] = true; xvSystemPhrasesCompact[#xvSystemPhrasesCompact+1] = c end
    end
end
local function xvIsSystemPhrase(text)
    local c = text:lower():gsub("[^%w]", "")
    for _, sc in ipairs(xvSystemPhrasesCompact) do
        if c:find(sc, 1, true) then return true end
    end
    return false
end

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
        if self.autoMode and (self.autoWaiting) then
            if not a or self.pending then return false end
            self.autoWaiting = false, false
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


-- ── Optimizer panel (TracedOptimizer — replaces the old FPS controller) ──────
-- The Optimizer frame is injected into the XV panel; the FPS button opens it.
local function mountOptimizer(parentFrame)
-- TracedHalloween: Optimizer Panel
-- Runtime: Roblox LocalScript / executor loadstring
-- Usage:
--   local G = loadstring(game:HttpGet("...TracedOptimizer.lua"))()
--   G.Optimizer.Parent   = existingTracedHalloween  -- or Players.LocalPlayer.PlayerGui
--   G.Optimizer.Position = UDim2.new(...)
--
-- Wire your nav button: btn.MouseButton1Click:Connect(function()
--     G.Optimizer.Visible = not G.Optimizer.Visible
-- end)

local G = {}

-- ── services ──────────────────────────────────────────────────────────────────
local TweenService = game:GetService("TweenService")
local Lighting     = game:GetService("Lighting")
local Players      = game:GetService("Players")

-- ── palette / font (exact TracedHalloween values) ─────────────────────────────
local ACCENT     = Color3.fromRGB(214, 104, 36)
local ACCENT_HI  = Color3.fromRGB(236, 150, 84)
local ACCENT_DIM = Color3.fromRGB(48,  36,  54)
local BG_DARK    = Color3.fromRGB(19,  14,  23)
local TEXT_MAIN  = Color3.fromRGB(234, 226, 214)
local TEXT_DIM   = Color3.fromRGB(150, 138, 152)
local RED_DOT    = Color3.fromRGB(196, 64,  64)
local GREEN_DOT  = Color3.fromRGB(116, 186, 96)
local ICON_ASSET = "rbxthumb://type=Asset&id=129730513254619&w=150&h=150"

local F_HEAVY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy,  Enum.FontStyle.Normal)
local F_BOLD  = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold,   Enum.FontStyle.Normal)
local F_MED   = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)

-- ── toggle definitions ────────────────────────────────────────────────────────
local saved = {}

local TOGGLES = {
    {
        label = "REMOVE SHADOWS",
        desc  = "disables GlobalShadows — biggest single FPS gain",
        apply = function()
            saved.GlobalShadows    = Lighting.GlobalShadows
            Lighting.GlobalShadows = false
        end,
        revert = function()
            Lighting.GlobalShadows = saved.GlobalShadows ~= nil and saved.GlobalShadows or true
        end,
    },
    {
        label = "REMOVE POST FX",
        desc  = "kills Bloom, Blur, SunRays, ColorCorrection, DOF",
        apply = function()
            saved._postfx = {}
            for _, obj in ipairs(Lighting:GetChildren()) do
                if obj:IsA("BloomEffect") or obj:IsA("BlurEffect")
                or obj:IsA("SunRaysEffect") or obj:IsA("ColorCorrectionEffect")
                or obj:IsA("DepthOfFieldEffect") then
                    obj.Enabled = false
                    table.insert(saved._postfx, obj)
                end
            end
        end,
        revert = function()
            if saved._postfx then
                for _, obj in ipairs(saved._postfx) do
                    pcall(function() obj.Enabled = true end)
                end
            end
        end,
    },
    {
        label = "REMOVE PARTICLES",
        desc  = "disables ParticleEmitter / Trail / Beam on workspace",
        apply = function()
            saved._particles = {}
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
                    d.Enabled = false
                    table.insert(saved._particles, d)
                end
            end
        end,
        revert = function()
            if saved._particles then
                for _, d in ipairs(saved._particles) do
                    pcall(function() d.Enabled = true end)
                end
            end
        end,
    },
    {
        label = "LOW GRAPHICS",
        desc  = "QualityLevel 1, AutoFRM off — reduces texture + LOD cost",
        apply = function()
            saved._auto  = settings().Rendering.AutoFRMLevel
            saved._qual  = settings().Rendering.QualityLevel
            settings().Rendering.AutoFRMLevel = false
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end,
        revert = function()
            pcall(function()
                settings().Rendering.AutoFRMLevel = saved._auto ~= nil and saved._auto or true
                if saved._qual then
                    settings().Rendering.QualityLevel = saved._qual
                end
            end)
        end,
    },
    {
        label = "REDUCE AMBIENT",
        desc  = "zeros Ambient + OutdoorAmbient, lighter lighting calc",
        apply = function()
            saved.Ambient        = Lighting.Ambient
            saved.OutdoorAmbient = Lighting.OutdoorAmbient
            Lighting.Ambient        = Color3.fromRGB(0, 0, 0)
            Lighting.OutdoorAmbient = Color3.fromRGB(0, 0, 0)
        end,
        revert = function()
            Lighting.Ambient        = saved.Ambient        or Color3.fromRGB(70,  70,  70)
            Lighting.OutdoorAmbient = saved.OutdoorAmbient or Color3.fromRGB(140, 140, 140)
        end,
    },
    {
        label = "HIDE TERRAIN DECO",
        desc  = "strips terrain grass / decoration objects",
        apply = function()
            saved._deco = workspace.Terrain.Decoration
            workspace.Terrain.Decoration = false
        end,
        revert = function()
            workspace.Terrain.Decoration = saved._deco ~= nil and saved._deco or true
        end,
    },
}

-- ── layout math ───────────────────────────────────────────────────────────────
local TOGGLE_H      = 46   -- height of each toggle row
local TOGGLE_PAD    = 6    -- gap between rows
local STATUS_H      = 38   -- status indicator row
local HEADER_H      = 44
local APPLY_H       = 40
local CONTENT_PAD_T = 8    -- gap from header bottom to first row
local CONTENT_PAD_B = 12
local PANEL_W       = 260
local PANEL_H = HEADER_H + CONTENT_PAD_T
              + STATUS_H + TOGGLE_PAD
              + (#TOGGLES * (TOGGLE_H + TOGGLE_PAD)) - TOGGLE_PAD
              + TOGGLE_PAD + APPLY_H + CONTENT_PAD_B

-- ── Optimizer (Frame) ─────────────────────────────────────────────────────────
G.Optimizer = Instance.new("Frame")
G.Optimizer.Name               = "Optimizer"
G.Optimizer.Active             = true
G.Optimizer.BackgroundColor3   = Color3.fromRGB(255, 255, 255)
G.Optimizer.BorderSizePixel    = 0
G.Optimizer.ClipsDescendants   = true
G.Optimizer.Size               = UDim2.new(0, PANEL_W, 0, PANEL_H)
G.Optimizer.Visible            = false
-- Parent + Position set by caller

-- UICorner (UICorner)
G.Opt_UICorner = Instance.new("UICorner")
G.Opt_UICorner.CornerRadius = UDim.new(0, 14)
G.Opt_UICorner.Parent       = G.Optimizer

-- UIGradient (UIGradient)
G.Opt_UIGradient = Instance.new("UIGradient")
G.Opt_UIGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,                 Color3.fromRGB(20, 12, 30)),
    ColorSequenceKeypoint.new(0.699999988079071, Color3.fromRGB(8,  6,  11)),
    ColorSequenceKeypoint.new(1,                 Color3.fromRGB(13, 9,  18)),
})
G.Opt_UIGradient.Rotation = 90
G.Opt_UIGradient.Parent   = G.Optimizer

-- UIStroke (UIStroke)
G.Opt_UIStroke = Instance.new("UIStroke")
G.Opt_UIStroke.Color       = ACCENT
G.Opt_UIStroke.Thickness   = 1.5
G.Opt_UIStroke.Transparency = 0.44999998807907104
G.Opt_UIStroke.Parent      = G.Optimizer

-- Pop (UIScale)
G.Opt_Pop = Instance.new("UIScale")
G.Opt_Pop.Name   = "Pop"
G.Opt_Pop.Parent = G.Optimizer

-- ── header Frame ──────────────────────────────────────────────────────────────
G.Opt_Header = Instance.new("Frame")
G.Opt_Header.BackgroundColor3 = BG_DARK
G.Opt_Header.BorderSizePixel  = 0
G.Opt_Header.Size             = UDim2.new(1, 0, 0, HEADER_H)
G.Opt_Header.Parent           = G.Optimizer

G.Opt_Header_UICorner = Instance.new("UICorner")
G.Opt_Header_UICorner.CornerRadius = UDim.new(0, 14)
G.Opt_Header_UICorner.Parent       = G.Opt_Header

-- bottom fill (squares off rounded lower half)
G.Opt_Header_Fill = Instance.new("Frame")
G.Opt_Header_Fill.BackgroundColor3 = BG_DARK
G.Opt_Header_Fill.BorderSizePixel  = 0
G.Opt_Header_Fill.Position         = UDim2.new(0, 0, 1, -14)
G.Opt_Header_Fill.Size             = UDim2.new(1, 0, 0, 14)
G.Opt_Header_Fill.Parent           = G.Opt_Header

-- accent line
G.Opt_AccentLine = Instance.new("Frame")
G.Opt_AccentLine.BackgroundColor3 = ACCENT
G.Opt_AccentLine.BorderSizePixel  = 0
G.Opt_AccentLine.Position         = UDim2.new(0, 0, 1, -1)
G.Opt_AccentLine.Size             = UDim2.new(1, 0, 0, 1)
G.Opt_AccentLine.ZIndex           = 2
G.Opt_AccentLine.Parent           = G.Opt_Header

G.Opt_AccentLine_Grad = Instance.new("UIGradient")
G.Opt_AccentLine_Grad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.30000001192092896, 0),
    NumberSequenceKeypoint.new(1, 1,                   0),
})
G.Opt_AccentLine_Grad.Parent = G.Opt_AccentLine

-- center glow on accent line
G.Opt_AccentGlow = Instance.new("Frame")
G.Opt_AccentGlow.BackgroundColor3 = ACCENT_HI
G.Opt_AccentGlow.BorderSizePixel  = 0
G.Opt_AccentGlow.Position         = UDim2.new(0, 95, 1, -1)
G.Opt_AccentGlow.Size             = UDim2.new(0, 70, 0, 1)
G.Opt_AccentGlow.ZIndex           = 3
G.Opt_AccentGlow.Parent           = G.Opt_Header

G.Opt_AccentGlow_Grad = Instance.new("UIGradient")
G.Opt_AccentGlow_Grad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0,   1,    0),
    NumberSequenceKeypoint.new(0.5, 0.15000000596046448, 0),
    NumberSequenceKeypoint.new(1,   1,    0),
})
G.Opt_AccentGlow_Grad.Parent = G.Opt_AccentGlow

-- icon ImageLabel
G.Opt_Icon = Instance.new("ImageLabel")
G.Opt_Icon.BackgroundColor3 = Color3.fromRGB(31, 23, 37)
G.Opt_Icon.BorderSizePixel  = 0
G.Opt_Icon.Position         = UDim2.new(0, 12, 0.5, -12)
G.Opt_Icon.Size             = UDim2.new(0, 24, 0, 24)
G.Opt_Icon.Image            = ICON_ASSET
G.Opt_Icon.ScaleType        = Enum.ScaleType.Crop
G.Opt_Icon.Parent           = G.Opt_Header

G.Opt_Icon_UICorner = Instance.new("UICorner")
G.Opt_Icon_UICorner.CornerRadius = UDim.new(0, 12)
G.Opt_Icon_UICorner.Parent       = G.Opt_Icon

G.Opt_Icon_UIStroke = Instance.new("UIStroke")
G.Opt_Icon_UIStroke.Color       = ACCENT
G.Opt_Icon_UIStroke.Thickness   = 1.5
G.Opt_Icon_UIStroke.Transparency = 0.20000000298023224
G.Opt_Icon_UIStroke.Parent      = G.Opt_Icon

-- title TextLabel
G.Opt_Title = Instance.new("TextLabel")
G.Opt_Title.BackgroundTransparency = 1
G.Opt_Title.Position               = UDim2.new(0, 44, 0, 0)
G.Opt_Title.Size                   = UDim2.new(1, -132, 1, 0)
G.Opt_Title.FontFace               = F_HEAVY
G.Opt_Title.Text                   = "OPTIMIZER"
G.Opt_Title.TextColor3             = TEXT_MAIN
G.Opt_Title.TextSize               = 15
G.Opt_Title.TextXAlignment         = Enum.TextXAlignment.Left
G.Opt_Title.Parent                 = G.Opt_Header

-- close TextButton
G.Opt_CloseBtn = Instance.new("TextButton")
G.Opt_CloseBtn.BackgroundColor3  = BG_DARK
G.Opt_CloseBtn.BorderSizePixel   = 0
G.Opt_CloseBtn.Position          = UDim2.new(1, -28, 0.5, -11)
G.Opt_CloseBtn.Size              = UDim2.new(0, 22, 0, 22)
G.Opt_CloseBtn.AutoButtonColor   = false
G.Opt_CloseBtn.FontFace          = F_BOLD
G.Opt_CloseBtn.Text              = "X"
G.Opt_CloseBtn.TextColor3        = TEXT_MAIN
G.Opt_CloseBtn.TextSize          = 12
G.Opt_CloseBtn.Parent            = G.Opt_Header

G.Opt_CloseBtn_UICorner = Instance.new("UICorner")
G.Opt_CloseBtn_UICorner.CornerRadius = UDim.new(0, 999)
G.Opt_CloseBtn_UICorner.Parent       = G.Opt_CloseBtn

G.Opt_CloseBtn_UIStroke = Instance.new("UIStroke")
G.Opt_CloseBtn_UIStroke.Color       = ACCENT_DIM
G.Opt_CloseBtn_UIStroke.Transparency = 0.20000000298023224
G.Opt_CloseBtn_UIStroke.Parent      = G.Opt_CloseBtn

G.Opt_CloseBtn_UIScale = Instance.new("UIScale")
G.Opt_CloseBtn_UIScale.Parent = G.Opt_CloseBtn

G.Opt_CloseBtn_HitFrame = Instance.new("Frame")
G.Opt_CloseBtn_HitFrame.BackgroundColor3    = Color3.fromRGB(255, 255, 255)
G.Opt_CloseBtn_HitFrame.BackgroundTransparency = 1
G.Opt_CloseBtn_HitFrame.BorderSizePixel     = 0
G.Opt_CloseBtn_HitFrame.Size               = UDim2.new(1, 0, 1, 0)
G.Opt_CloseBtn_HitFrame.ZIndex             = 4
G.Opt_CloseBtn_HitFrame.Parent             = G.Opt_CloseBtn

G.Opt_CloseBtn_HitFrame_UICorner = Instance.new("UICorner")
G.Opt_CloseBtn_HitFrame_UICorner.CornerRadius = UDim.new(0, 999)
G.Opt_CloseBtn_HitFrame_UICorner.Parent       = G.Opt_CloseBtn_HitFrame

-- ── content Frame ─────────────────────────────────────────────────────────────
G.Opt_Content = Instance.new("Frame")
G.Opt_Content.BackgroundTransparency = 1
G.Opt_Content.Position               = UDim2.new(0, 12, 0, HEADER_H + CONTENT_PAD_T)
G.Opt_Content.Size                   = UDim2.new(1, -24, 1, -(HEADER_H + CONTENT_PAD_T + CONTENT_PAD_B))
G.Opt_Content.Parent                 = G.Optimizer

G.Opt_Content_UIListLayout = Instance.new("UIListLayout")
G.Opt_Content_UIListLayout.Padding   = UDim.new(0, TOGGLE_PAD)
G.Opt_Content_UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
G.Opt_Content_UIListLayout.Parent    = G.Opt_Content

-- ── status row (LayoutOrder 0) ────────────────────────────────────────────────
G.Opt_StatusRow = Instance.new("Frame")
G.Opt_StatusRow.BackgroundColor3        = BG_DARK
G.Opt_StatusRow.BackgroundTransparency  = 0.10000000149011612
G.Opt_StatusRow.BorderSizePixel         = 0
G.Opt_StatusRow.LayoutOrder             = 0
G.Opt_StatusRow.Size                    = UDim2.new(1, 0, 0, STATUS_H)
G.Opt_StatusRow.Parent                  = G.Opt_Content

G.Opt_StatusRow_UICorner = Instance.new("UICorner")
G.Opt_StatusRow_UICorner.CornerRadius = UDim.new(0, 9)
G.Opt_StatusRow_UICorner.Parent       = G.Opt_StatusRow

G.Opt_StatusRow_UIStroke = Instance.new("UIStroke")
G.Opt_StatusRow_UIStroke.Color       = ACCENT_DIM
G.Opt_StatusRow_UIStroke.Transparency = 0.30000001192092896
G.Opt_StatusRow_UIStroke.Parent      = G.Opt_StatusRow

G.Opt_StatusDot = Instance.new("Frame")
G.Opt_StatusDot.BackgroundColor3 = RED_DOT
G.Opt_StatusDot.BorderSizePixel  = 0
G.Opt_StatusDot.Position         = UDim2.new(0, 12, 0.5, -4)
G.Opt_StatusDot.Size             = UDim2.new(0, 8, 0, 8)
G.Opt_StatusDot.Parent           = G.Opt_StatusRow

G.Opt_StatusDot_UICorner = Instance.new("UICorner")
G.Opt_StatusDot_UICorner.CornerRadius = UDim.new(0, 4)
G.Opt_StatusDot_UICorner.Parent       = G.Opt_StatusDot

G.Opt_StatusLabel = Instance.new("TextLabel")
G.Opt_StatusLabel.BackgroundTransparency = 1
G.Opt_StatusLabel.Position               = UDim2.new(0, 28, 0, 0)
G.Opt_StatusLabel.Size                   = UDim2.new(1, -32, 1, 0)
G.Opt_StatusLabel.FontFace               = F_BOLD
G.Opt_StatusLabel.Text                   = "optimizer off"
G.Opt_StatusLabel.TextColor3             = TEXT_DIM
G.Opt_StatusLabel.TextSize               = 12
G.Opt_StatusLabel.TextXAlignment         = Enum.TextXAlignment.Left
G.Opt_StatusLabel.Parent                 = G.Opt_StatusRow

-- ── toggle rows (LayoutOrder 1 … #TOGGLES) ────────────────────────────────────
local toggleState = {}  -- [i] bool
local toggleDots  = {}  -- [i] Frame dot
local toggleBtns  = {}  -- [i] TextButton
local toggleScale = {}  -- [i] UIScale on btn

for i, def in ipairs(TOGGLES) do
    toggleState[i] = false

    -- row Frame
    local row = Instance.new("Frame")
    row.BackgroundColor3        = BG_DARK
    row.BackgroundTransparency  = 0.10000000149011612
    row.BorderSizePixel         = 0
    row.LayoutOrder             = i
    row.Size                    = UDim2.new(1, 0, 0, TOGGLE_H)
    row.Parent                  = G.Opt_Content

    local row_UICorner = Instance.new("UICorner")
    row_UICorner.CornerRadius = UDim.new(0, 9)
    row_UICorner.Parent       = row

    local row_UIStroke = Instance.new("UIStroke")
    row_UIStroke.Color       = ACCENT_DIM
    row_UIStroke.Transparency = 0.30000001192092896
    row_UIStroke.Parent      = row

    -- status dot
    local dot = Instance.new("Frame")
    dot.BackgroundColor3 = RED_DOT
    dot.BorderSizePixel  = 0
    dot.Position         = UDim2.new(0, 12, 0.5, -4)
    dot.Size             = UDim2.new(0, 8, 0, 8)
    dot.Parent           = row

    local dot_UICorner = Instance.new("UICorner")
    dot_UICorner.CornerRadius = UDim.new(0, 4)
    dot_UICorner.Parent       = dot

    -- label
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position               = UDim2.new(0, 28, 0, 0)
    lbl.Size                   = UDim2.new(1, -78, 0, 22)
    lbl.FontFace               = F_BOLD
    lbl.Text                   = def.label
    lbl.TextColor3             = TEXT_MAIN
    lbl.TextSize               = 10
    lbl.TextXAlignment         = Enum.TextXAlignment.Left
    lbl.Parent                 = row

    -- sub-label
    local sub = Instance.new("TextLabel")
    sub.BackgroundTransparency = 1
    sub.Position               = UDim2.new(0, 28, 0, 22)
    sub.Size                   = UDim2.new(1, -78, 0, TOGGLE_H - 22)
    sub.FontFace               = F_MED
    sub.Text                   = def.desc
    sub.TextColor3             = TEXT_DIM
    sub.TextSize               = 8
    sub.TextWrapped            = true
    sub.TextXAlignment         = Enum.TextXAlignment.Left
    sub.Parent                 = row

    -- ON/OFF TextButton
    local btn = Instance.new("TextButton")
    btn.BackgroundColor3  = BG_DARK
    btn.BorderSizePixel   = 0
    btn.Position          = UDim2.new(1, -56, 0.5, -11)
    btn.Size              = UDim2.new(0, 44, 0, 22)
    btn.AutoButtonColor   = false
    btn.FontFace          = F_BOLD
    btn.Text              = "OFF"
    btn.TextColor3        = TEXT_DIM
    btn.TextSize          = 10
    btn.Parent            = row

    local btn_UICorner = Instance.new("UICorner")
    btn_UICorner.CornerRadius = UDim.new(0, 999)
    btn_UICorner.Parent       = btn

    local btn_UIStroke = Instance.new("UIStroke")
    btn_UIStroke.Color       = ACCENT_DIM
    btn_UIStroke.Transparency = 0.20000000298023224
    btn_UIStroke.Parent      = btn

    local btn_UIScale = Instance.new("UIScale")
    btn_UIScale.Parent = btn

    local btn_HitFrame = Instance.new("Frame")
    btn_HitFrame.BackgroundColor3        = Color3.fromRGB(255, 255, 255)
    btn_HitFrame.BackgroundTransparency  = 1
    btn_HitFrame.BorderSizePixel         = 0
    btn_HitFrame.Size                    = UDim2.new(1, 0, 1, 0)
    btn_HitFrame.ZIndex                  = 4
    btn_HitFrame.Parent                  = btn

    local btn_HitFrame_UICorner = Instance.new("UICorner")
    btn_HitFrame_UICorner.CornerRadius = UDim.new(0, 999)
    btn_HitFrame_UICorner.Parent       = btn_HitFrame

    toggleDots[i]  = dot
    toggleBtns[i]  = btn
    toggleScale[i] = btn_UIScale

    -- hover tween
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.06 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.0  }):Play()
    end)

    -- click
    local idx = i
    btn.MouseButton1Click:Connect(function()
        toggleState[idx] = not toggleState[idx]
        local on = toggleState[idx]
        dot.BackgroundColor3 = on and GREEN_DOT or RED_DOT
        btn.Text             = on and "ON"       or "OFF"
        btn.TextColor3       = on and ACCENT      or TEXT_DIM
    end)

    -- store on G for external access
    G["Opt_Toggle_" .. i .. "_Row"] = row
    G["Opt_Toggle_" .. i .. "_Dot"] = dot
    G["Opt_Toggle_" .. i .. "_Btn"] = btn
end

-- ── apply/revert TextButton (LayoutOrder #TOGGLES + 1) ───────────────────────
G.Opt_ApplyBtn = Instance.new("TextButton")
G.Opt_ApplyBtn.BackgroundColor3  = ACCENT
G.Opt_ApplyBtn.BorderSizePixel   = 0
G.Opt_ApplyBtn.LayoutOrder       = #TOGGLES + 1
G.Opt_ApplyBtn.Size              = UDim2.new(1, 0, 0, APPLY_H)
G.Opt_ApplyBtn.AutoButtonColor   = false
G.Opt_ApplyBtn.FontFace          = F_HEAVY
G.Opt_ApplyBtn.Text              = "APPLY"
G.Opt_ApplyBtn.TextColor3        = Color3.fromRGB(30, 12, 4)
G.Opt_ApplyBtn.TextSize          = 13
G.Opt_ApplyBtn.Parent            = G.Opt_Content

G.Opt_ApplyBtn_UICorner = Instance.new("UICorner")
G.Opt_ApplyBtn_UICorner.CornerRadius = UDim.new(0, 9)
G.Opt_ApplyBtn_UICorner.Parent       = G.Opt_ApplyBtn

G.Opt_ApplyBtn_UIGradient = Instance.new("UIGradient")
G.Opt_ApplyBtn_UIGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(179, 157, 156)),
})
G.Opt_ApplyBtn_UIGradient.Rotation = 90
G.Opt_ApplyBtn_UIGradient.Parent   = G.Opt_ApplyBtn

G.Opt_ApplyBtn_UIScale = Instance.new("UIScale")
G.Opt_ApplyBtn_UIScale.Parent = G.Opt_ApplyBtn

G.Opt_ApplyBtn_HitFrame = Instance.new("Frame")
G.Opt_ApplyBtn_HitFrame.BackgroundColor3        = Color3.fromRGB(255, 255, 255)
G.Opt_ApplyBtn_HitFrame.BackgroundTransparency  = 1
G.Opt_ApplyBtn_HitFrame.BorderSizePixel         = 0
G.Opt_ApplyBtn_HitFrame.Size                    = UDim2.new(1, 0, 1, 0)
G.Opt_ApplyBtn_HitFrame.ZIndex                  = 4
G.Opt_ApplyBtn_HitFrame.Parent                  = G.Opt_ApplyBtn

G.Opt_ApplyBtn_HitFrame_UICorner = Instance.new("UICorner")
G.Opt_ApplyBtn_HitFrame_UICorner.CornerRadius = UDim.new(0, 9)
G.Opt_ApplyBtn_HitFrame_UICorner.Parent       = G.Opt_ApplyBtn_HitFrame

-- hover
G.Opt_ApplyBtn.MouseEnter:Connect(function()
    TweenService:Create(G.Opt_ApplyBtn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.02 }):Play()
end)
G.Opt_ApplyBtn.MouseLeave:Connect(function()
    TweenService:Create(G.Opt_ApplyBtn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.0  }):Play()
end)

-- ── apply/revert logic ────────────────────────────────────────────────────────
local applied = false

G.Opt_ApplyBtn.MouseButton1Click:Connect(function()
    if not applied then
        for i, def in ipairs(TOGGLES) do
            if toggleState[i] then
                pcall(def.apply)
            end
        end
        applied = true
        G.Opt_ApplyBtn.Text          = "REVERT"
        G.Opt_StatusDot.BackgroundColor3 = GREEN_DOT
        G.Opt_StatusLabel.Text           = "optimizer active"
        G.Opt_StatusLabel.TextColor3     = TEXT_MAIN
    else
        for i, def in ipairs(TOGGLES) do
            if toggleState[i] then
                pcall(def.revert)
            end
        end
        applied = false
        G.Opt_ApplyBtn.Text              = "APPLY"
        G.Opt_StatusDot.BackgroundColor3 = RED_DOT
        G.Opt_StatusLabel.Text           = "optimizer off"
        G.Opt_StatusLabel.TextColor3     = TEXT_DIM
    end
end)

-- ── close button logic ────────────────────────────────────────────────────────
G.Opt_CloseBtn.MouseButton1Click:Connect(function()
    G.Optimizer.Visible = false
    if G.Optimizer.Parent and G.Optimizer.Parent.Name == "optimizer_overlay" then
        G.Optimizer.Parent.Visible = false
    end
    -- reset fpsButton label (fpsButton may be upvalue-closed; use attribute as signal)
    local panel_ = G.Optimizer.Parent and G.Optimizer.Parent.Parent
    if panel_ then
        local btn = panel_:FindFirstChild("fps_boost", true)
        if btn then btn.Text = "OPTIMIZER" end
    end
end)

G.Opt_CloseBtn.MouseEnter:Connect(function()
    TweenService:Create(G.Opt_CloseBtn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.1 }):Play()
end)
G.Opt_CloseBtn.MouseLeave:Connect(function()
    TweenService:Create(G.Opt_CloseBtn_UIScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.0 }):Play()
end)

-- ── mount ─────────────────────────────────────────────────────────────────────
-- G.Optimizer.Parent   = G.TracedHalloween  -- set by caller
-- G.Optimizer.Position = UDim2.new(...)     -- set by caller

return G
    -- Wire into XV panel
    G.Optimizer.Parent   = parentFrame
    G.Optimizer.Position = UDim2.fromOffset(0, 0)
    G.Optimizer.Size     = UDim2.new(1, 0, 1, 0)
    G.Optimizer.Visible  = false
    return G
end

-- Send confirmed redemptions to the configured webhook once.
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

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
if not player then warn("XV Redeemer: run in a client") return end
local playerGui = player:WaitForChild("PlayerGui", 20)
if not playerGui then warn("XV Redeemer: PlayerGui not ready") return end
local env = getgenv and getgenv() or _G
local KEY, GUI_NAME = "__xv_redeemer", "XVRedeemer"
local previous = env[KEY] or env.__xv_redeemer_prev
env.__xv_settings_store = createSettingsStore(Config, {
    encode = function(value) return game:GetService("HttpService"):JSONEncode(value) end,
    decode = function(value) return game:GetService("HttpService"):JSONDecode(value) end,
    read = type(readfile) == "function" and readfile or nil,
    write = type(writefile) == "function" and writefile or nil,
})
local saved = env.__xv_settings_store:load() or {}
if previous and previous.alive ~= false and not previous.closing and type(previous.snapshot) == "function" then
    local ok, snapshot = pcall(previous.snapshot)
    if ok and type(snapshot) == "table" then saved = snapshot end
end
local stopped = previous and type(previous.stop) == "function" and pcall(previous.stop)
if previous and not stopped and type(previous) == "table" then
    previous.alive = false
    for _, connection in ipairs(previous.connections or {}) do pcall(connection.Disconnect, connection) end
    for _, undo in ipairs(previous.restore or {}) do pcall(undo) end
    for thread in pairs(previous.jobs or {}) do pcall(task.cancel, thread) end
    for _, tween in pairs(previous.tweens or {}) do pcall(tween.Cancel, tween) end
end
for _, name in ipairs({GUI_NAME, "PrivateAutoCodeRedeemer"}) do
    local oldGui = playerGui:FindFirstChild(name)
    if oldGui then oldGui:Destroy() end
end
local state = {alive = true, connections = {}, jobs = {}, tweens = {}, restore = {},
    width = saved.width or 329, height = saved.height or 600, collapsed = saved.collapsed == true,
    x = saved.x, y = saved.y}
env[KEY] = state
state.submissionLedger = saved.submissionLedger or {}
state.retypeSafety, state.retypeBatch = false, false
state.wasAutoMode = saved.autoMode == true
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
-- xv: enhanced gradient background
do
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(28, 14, 42)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(11, 11, 13)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(8,  6,  11)),
    })
    grad.Rotation = 135
    grad.Parent = surface
end
-- ── Logo, status dot and animated contour backdrops (shared by every window) ──
-- Each window registers a backdrop; one scheduler draws them a few rows at a time inside a
-- tiny per-frame time budget, so they never cause frame spikes and keep running under FPS Boost.
pcall(function()
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local function decode(data)
        local map = {}
        for i = 1, 64 do map[B64:byte(i)] = i - 1 end
        local out, chunk, bits, count = {}, {}, 0, 0
        for i = 1, #data do
            local v = map[data:byte(i)]
            if v then
                bits = bits * 64 + v
                count += 1
                if count == 4 then
                    chunk[#chunk + 1] = string.char(math.floor(bits / 65536) % 256, math.floor(bits / 256) % 256, bits % 256)
                    bits, count = 0, 0
                    if #chunk >= 512 then out[#out + 1] = table.concat(chunk) chunk = {} end
                end
            end
        end
        if count == 3 then
            bits = bits * 64
            chunk[#chunk + 1] = string.char(math.floor(bits / 65536) % 256, math.floor(bits / 256) % 256)
        elseif count == 2 then
            bits = bits * 4096
            chunk[#chunk + 1] = string.char(math.floor(bits / 65536) % 256)
        end
        out[#out + 1] = table.concat(chunk)
        return table.concat(out)
    end

    -- the XV logo (needs writefile + getcustomasset; falls back to the text mark if unavailable)
    function state.logoAsset()
        if state.logoCache ~= nil then return state.logoCache or nil end
        state.logoCache = false
        local data = XV.LogoData
        if type(data) == "string" and data ~= "" and type(writefile) == "function" and type(getcustomasset) == "function" then
            local ok, asset = pcall(function()
                local path = "XVRedeemer.logo.v1.png"
                if not (type(isfile) == "function" and isfile(path)) then writefile(path, decode(data)) end
                return getcustomasset(path)
            end)
            if ok and type(asset) == "string" and asset ~= "" then state.logoCache = asset end
        end
        return state.logoCache or nil
    end

    -- round logo badge used by every window header
    function state.makeBadge(parent, name, x, y, size)
        local badge = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BorderSizePixel = 0})
        round(badge, size / 2)
        stroke(badge, accent, 0.1).Thickness = 1.5
        local asset = state.logoAsset()
        if asset then
            local image = make("ImageLabel", badge, {Name = "logo", Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1, Image = asset, ScaleType = Enum.ScaleType.Crop, BorderSizePixel = 0})
            round(image, size / 2)
        else
            make("TextLabel", badge, {Name = "mark", Text = "XV", Font = Enum.Font.GothamBlack,
                TextSize = math.max(8, math.floor(size * 0.38)), TextColor3 = highlight,
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
        end
        return badge
    end

    -- centre of the status dot: exactly on the badge's bottom-right edge (45°)
    function state.badgeDotPosition(x, y, size)
        local r = size / 2
        local offset = r * 0.70710678
        return UDim2.fromOffset(x + r + offset, y + r + offset)
    end

    -- thin pink fade line under a header
    function state.headerRule(parent, y, inset)
        local rule = make("Frame", parent, {Name = "header_rule", Position = UDim2.new(0, inset, 0, y),
            Size = UDim2.new(1, -inset * 2, 0, 1), BackgroundColor3 = accent, BackgroundTransparency = 0.35, BorderSizePixel = 0})
        make("UIGradient", rule, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
        return rule
    end

    local SPEED = XV.ContourSpeed or 1
    local LEVELS = XV.ContourLevels or 14
    local OPACITY = XV.ContourOpacity or 0.85
    local DETAIL = XV.ContourDetail or 3.4
    local BATCH, GRID = 8, 16
    local floor = math.floor
    local function makeLayer(seed)
        local rng, v = Random.new(seed), table.create(GRID * GRID)
        for i = 1, GRID * GRID do v[i] = rng:NextNumber() end
        return v
    end
    local L1, L2, L3, L4 = makeLayer(7), makeLayer(23), makeLayer(61), makeLayer(97)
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
    local aR, aG, aB = accent.R * 255, accent.G * 255, accent.B * 255
    local hR, hG, hB = highlight.R * 255, highlight.G * 255, highlight.B * 255
    local list, cursor = {}, 1

    -- light fallback when EditableImage is unavailable: drifting pink stripes
    local function buildLite(host, active)
        local layer = make("Frame", host, {Name = "contours_lite", Size = UDim2.fromScale(1.7, 1.7),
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
        local t0, nextAt = os.clock(), 0
        connect(RunService.Heartbeat, function()
            if not state.alive or not layer.Parent then return end
            if active and not active() then return end
            local now = os.clock()
            if now < nextAt then return end
            nextAt = now + ((state.fps and state.fps.enabled) and 0.2 or 0.05)
            local t = (now - t0) * SPEED
            gradient.Rotation = 62 + 16 * math.sin(t * 0.22)
            gradient.Offset = Vector2.new(0.12 * math.sin(t * 0.17), 0.14 * math.sin(t * 0.11))
        end)
    end

    local function renderRows(bd, y0, t)
        local W, H, buf, floats, rx, ry = bd.W, bd.H, bd.buf, bd.floats, bd.rx, bd.ry
        local o, n = 0, 0
        local t1x, t1y, t2x, t2y = t * 0.030, t * 0.020, -t * 0.025, t * 0.034
        local t3x, t3y, t4x, t4y = t * 0.040, -t * 0.027, -t * 0.012, t * 0.016
        for j = 0, BATCH - 1 do
            local py = (y0 + j) / H * ry
            for i = 0, W - 1 do
                local px = i / W * rx
                local f = 0.58 * sample(L1, px * 0.9 + t1x, py * 0.9 + t1y)
                    + 0.30 * sample(L2, px * 1.9 + t2x, py * 1.9 + t2y)
                    + 0.14 * sample(L3, px * 3.7 + t3x, py * 3.7 + t3y)
                local h = (sample(L4, px * 0.8 + t4x, py * 0.8 + t4y) - 0.42) / 0.3
                if h < 0 then h = 0 elseif h > 1 then h = 1 end
                f = (f - 0.5) * 2.6 + 0.5
                local s2 = f * LEVELS
                local fr = s2 - floor(s2)
                local d = fr < 0.5 and fr or 1 - fr
                local w = 0.14 + 0.16 * h
                local a = 0
                if d < w then
                    local k = 1 - d / w
                    a = k * k * (0.45 + 0.55 * h)
                end
                if hasBuffer then
                    if a > 0.02 then
                        local r = floor(aR + (hR - aR) * h * 0.6 + 0.5)
                        local g = floor(aG + (hG - aG) * h * 0.6 + 0.5)
                        local b2 = floor(aB + (hB - aB) * h * 0.6 + 0.5)
                        buffer.writeu32(buf, o, r + g * 256 + b2 * 65536 + floor(a * 255) * 16777216)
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
            bd.image:WritePixelsBuffer(Vector2.new(0, y0), Vector2.new(W, BATCH), buf)
        else
            bd.image:WritePixels(Vector2.new(0, y0), Vector2.new(W, BATCH), floats)
        end
    end

    -- register a backdrop on `host`; `active()` says whether it is currently worth drawing
    function state.addBackdrop(host, hostW, hostH, active)
        if XV.ContourBackground == false then return end
        pcall(function()
            local W = math.clamp(floor(hostW / DETAIL), 24, 128)
            local H = math.ceil(math.clamp(hostH / DETAIL, BATCH, 240) / BATCH) * BATCH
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
            if not image then buildLite(host, active) return end
            local label = make("ImageLabel", host, {Name = "contours", Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Stretch,
                ImageTransparency = 1 - OPACITY, ZIndex = 1, Active = false, Selectable = false})
            local bound = pcall(function() label.ImageContent = Content.fromObject(image) end)
            if not bound then bound = pcall(function() image.Parent = label end) end
            if not bound then label:Destroy() buildLite(host, active) return end
            list[#list + 1] = {host = host, label = label, image = image, W = W, H = H, row = H, t = 0, last = 0,
                rx = 3.0 * hostW / 329, ry = 3.0 * hostH / 329, failures = 0, dead = false,
                clock0 = os.clock() - Random.new():NextNumber() * 200, active = active or function() return true end,
                buf = hasBuffer and buffer.create(W * BATCH * 4) or nil, floats = table.create(W * BATCH * 4, 0)}
        end)
    end

    connect(RunService.Heartbeat, function()
        if not state.alive or #list == 0 then return end
        local boosted = state.fps and state.fps.enabled
        local start = os.clock()
        local budget = boosted and 0.0008 or 0.0015
        local gap = boosted and 0.4 or 0.14
        local n = #list
        for k = 0, n - 1 do
            local index = (cursor - 1 + k) % n + 1
            local bd = list[index]
            if bd and not bd.dead and bd.label.Parent and bd.active() then
                if bd.row >= bd.H and start - bd.last >= gap then
                    bd.row, bd.t = 0, (start - bd.clock0) * SPEED
                end
                while bd.row < bd.H and os.clock() - start < budget do
                    if pcall(renderRows, bd, bd.row, bd.t) then
                        bd.row += BATCH
                        if bd.row >= bd.H then bd.last = os.clock() end
                    else
                        bd.failures += 1
                        if hasBuffer and bd.failures == 1 then
                            hasBuffer = false -- older WritePixels path
                        elseif bd.failures >= 3 then
                            bd.dead = true
                            bd.label:Destroy()
                            buildLite(bd.host, bd.active)
                        end
                        break
                    end
                end
                if os.clock() - start >= budget then cursor = index break end
            end
        end
    end)
end)
-- panel backdrop
state.addBackdrop(surface, state.width, state.height, function()
    return gui.Enabled and panel.Visible and not state.collapsed
end)
-- safety nets so a missing helper can never break the UI
state.addBackdrop = state.addBackdrop or function() end
state.headerRule = state.headerRule or function(parent, y, inset)
    return make("Frame", parent, {Name = "header_rule", Position = UDim2.new(0, inset, 0, y),
        Size = UDim2.new(1, -inset * 2, 0, 1), BackgroundColor3 = accent, BackgroundTransparency = 0.5, BorderSizePixel = 0})
end
state.badgeDotPosition = state.badgeDotPosition or function(x, y, size)
    local r = size / 2
    return UDim2.fromOffset(x + r + r * 0.7071, y + r + r * 0.7071)
end
state.makeBadge = state.makeBadge or function(parent, name, x, y, size)
    local badge = make("Frame", parent, {Name = name, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BorderSizePixel = 0})
    round(badge, size / 2)
    stroke(badge, accent, 0.1).Thickness = 1.5
    make("TextLabel", badge, {Name = "mark", Text = "XV", Font = Enum.Font.GothamBlack, TextSize = 11,
        TextColor3 = highlight, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
    return badge
end
local scale = make("UIScale", panel, {Name = "ui_scale", Scale = 1})
local sheen = make("Frame", panel, {Name = "sheen", Size = UDim2.new(1, -50, 0, 1),
    Position = UDim2.fromOffset(25, 0), BackgroundColor3 = highlight, BackgroundTransparency = 0.4, BorderSizePixel = 0})
make("UIGradient", sheen, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
-- ── Riddler-style header ──────────────────────────────────────────────────────
local header = make("Frame", panel, {Name = "header", Size = UDim2.new(1, 0, 0, 52),
    BackgroundColor3 = Color3.fromRGB(14,14,18), BackgroundTransparency = 0.18,
    BorderSizePixel = 0, Active = true})
round(header, 14)
make("UICorner", header, {CornerRadius = UDim.new(0, 14)})

-- Round logo badge with a live status dot sitting exactly on its bottom-right edge
local badge = state.makeBadge(header, "badge", 10, 11, 30)
local dot = make("Frame", header, {Name = "dot", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = state.badgeDotPosition(10, 11, 30), Size = UDim2.fromOffset(10, 10),
    BackgroundColor3 = muted, BorderSizePixel = 0, ZIndex = 3})
round(dot, 5)
stroke(dot, Color3.fromRGB(14,14,18), 0).Thickness = 2
state.headerDot = dot
do -- thin pink fade line under the header
    local rule = make("Frame", header, {Name = "header_rule", Position = UDim2.new(0, 14, 1, -1),
        Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = accent, BackgroundTransparency = 0.35, BorderSizePixel = 0})
    make("UIGradient", rule, {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
end

local title = text(header, "title", "REDEEMER", UDim2.fromOffset(48, 16),
    UDim2.new(1, -(2 * 60 + 4 + 64 + 48 + 4), 0, 20), 12, white, true)
title.Font = Enum.Font.GothamBold
title.TextColor3 = white

-- Tab pills: AUTO · REDEEMS
local TAB_NAMES = {"AUTO", "REDEEMS"}
local TAB_W, TAB_H, TAB_GAP = 60, 22, 4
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

-- Close button (no expand — matches riddler layout)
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
    -- uppercase label, XV Riddler style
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
        if state.syncAutoSolver then state.syncAutoSolver() end
        if v then ensureSetup() end
    end)
local partsCard = card("parts", 272, 74, nil, tabPages[1])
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
local statusCard = card("status", 170, 96, nil, tabPages[1])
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

-- ── REDEEMS tab: everything redeemed, plus anything the redeem spawned ────────
do
    local page = tabPages[2]
    local RED = Color3.fromRGB(255, 96, 96)
    local counter = text(page, "redeems_count", "REDEEMED · 0", UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 22), 11, accent, true)
    local empty = text(page, "redeems_empty", "Nothing redeemed yet", UDim2.fromOffset(0, 40), UDim2.new(1, 0, 0, 20), 12, muted)
    empty.TextXAlignment = Enum.TextXAlignment.Center
    local list = make("ScrollingFrame", page, {Name = "redeems_list", Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(1, 0, 1, -26), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = accent, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y})
    make("UIListLayout", list, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
    make("UIPadding", list, {PaddingRight = UDim.new(0, 5)})

    local entries, total, okCount = {}, 0, 0
    local function clean(value)
        value = tostring(value or ""):gsub("<[^>]*>", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
        return value
    end
    -- pull a spawned / received thing out of the game's response text
    local function parseReward(message)
        local msg = clean(message)
        if msg == "" then return nil end
        local reward = msg:match("[Bb]rainrot%s*[:%-]%s*(.+)")
            or msg:match("[Ss]pawned%s*[:%-]?%s*(.+)")
            or msg:match("[Rr]edeemed%s+[Bb]rainrot%s*[:%-]?%s*(.+)")
        local kind = "Spawned"
        if not reward then
            reward = msg:match("[Yy]ou%s+[Rr]eceived%s+(.+)") or msg:match("[Yy]ou%s+[Gg]ot%s+(.+)")
                or msg:match("[Cc]laimed%s+(.+)") or msg:match("[Rr]eward%s*[:%-]%s*(.+)")
            kind = "Got"
        end
        if not reward then return nil end
        reward = reward:match("^([^!;]+)") or reward
        reward = reward:gsub("%s+has%s+been%s+spawned.*$", ""):gsub("[%.%s]+$", "")
        if reward == "" then return nil end
        if #reward > 38 then reward = reward:sub(1, 36) .. "…" end
        return kind .. ": " .. reward
    end

    local function setReward(entry, value, nearby)
        if not entry.frame.Parent or entry.reward.Text ~= "" then return end
        entry.reward.Text = (nearby and "Spawned nearby: " or "") .. value
        entry.reward.Visible = true
        entry.badge.Visible = true
    end

    -- if the game's text names nothing, look for a model that appeared near the player right after a success
    local function watchSpawn(entry)
        local found = {}
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local origin = root.Position
        local connection
        connection = workspace.DescendantAdded:Connect(function(object)
            if not object:IsA("Model") or #found >= 2 then return end
            if Players:GetPlayerFromCharacter(object) or object:FindFirstChildOfClass("Humanoid") then return end
            local ok, pivot = pcall(object.GetPivot, object)
            if not ok or (pivot.Position - origin).Magnitude > 120 then return end
            local name = clean(object.Name)
            if name == "" or name:lower():find("effect") or name:lower():find("particle") then return end
            for _, n in ipairs(found) do if n == name then return end end
            found[#found + 1] = name
        end)
        task.delay(3, function()
            if connection then connection:Disconnect() end
            if #found > 0 then setReward(entry, table.concat(found, ", "), true) end
        end)
    end

    function state.logRedeem(code, success, message)
        total += 1
        if success then okCount += 1 end
        empty.Visible = false
        local frame = make("Frame", list, {Name = "entry", Size = UDim2.new(1, 0, 0, 56), LayoutOrder = -total,
            BackgroundColor3 = Color3.fromRGB(12, 12, 16), BackgroundTransparency = 0.22, BorderSizePixel = 0})
        round(frame, 9)
        stroke(frame, success and accent or RED, success and 0.5 or 0.62)
        local codeLabel = text(frame, "code", tostring(code):upper(), UDim2.fromOffset(10, 5), UDim2.new(1, -86, 0, 18), 12, success and white or RED, true)
        codeLabel.TextTruncate = Enum.TextTruncate.AtEnd
        local when = text(frame, "time", os.date("%H:%M:%S"), UDim2.new(1, -76, 0, 5), UDim2.fromOffset(66, 18), 10, muted)
        when.TextXAlignment = Enum.TextXAlignment.Right
        local note = text(frame, "result", clean(message) ~= "" and clean(message) or (success and "Redeemed" or "Failed"),
            UDim2.fromOffset(10, 23), UDim2.new(1, -20, 0, 14), 11, success and Color3.fromRGB(200, 200, 210) or Color3.fromRGB(190, 130, 130))
        note.TextTruncate = Enum.TextTruncate.AtEnd
        local badge = make("Frame", frame, {Name = "badge", Position = UDim2.fromOffset(10, 39), Size = UDim2.fromOffset(6, 6),
            BackgroundColor3 = accent, BorderSizePixel = 0, Visible = false})
        round(badge, 3)
        local reward = text(frame, "reward", "", UDim2.fromOffset(22, 35), UDim2.new(1, -32, 0, 14), 11, highlight, true)
        reward.TextTruncate = Enum.TextTruncate.AtEnd
        reward.Visible = false
        local entry = {frame = frame, reward = reward, badge = badge}
        entries[#entries + 1] = entry
        if #entries > 60 then table.remove(entries, 1).frame:Destroy() end
        counter.Text = "REDEEMED · " .. okCount .. (total > okCount and ("  ·  FAILED " .. (total - okCount)) or "")
        if success then
            local value = parseReward(message)
            if value then setReward(entry, value) else watchSpawn(entry) end
        end
    end
end

local fpsButton = button(tabPages[1], "fps_boost", "OPTIMIZER", UDim2.new(2/3, 4, 1, -62), UDim2.new(1/3, 0, 0, 28))
fpsButton.TextSize = 11

-- Local announcement testing.
local SD = {w = 190, h = 152, head = 40} -- sender size: 50% of the old 370x300 window
local senderShadow = make("Frame", root, {Name = "sender_shadow", Visible = false,
    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.65,
    BorderSizePixel = 0, ZIndex = 99})
round(senderShadow, 14)
local senderShadowScale = make("UIScale", senderShadow, {Scale = 1})
local senderWindow = make("CanvasGroup", root, {Name = "announcement_sender", Visible = false,
    Size = UDim2.fromOffset(SD.w, SD.h), BackgroundColor3 = Halloween.background,
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 100})
round(senderWindow, 14)
stroke(senderWindow, accent, 0.3).Thickness = 1.5
local senderSurface = make("Frame", senderWindow, {Name = "surface", Size = UDim2.fromScale(1, 1), ZIndex = 0,
    BackgroundColor3 = Halloween.background, BackgroundTransparency = 0, BorderSizePixel = 0})
round(senderSurface, 14)
senderWindow:SetAttribute("theme", "XV")
state.addBackdrop(senderSurface, SD.w, SD.h, function()
    return senderWindow.Visible and senderWindow.Size.Y.Offset > SD.head + 8
end)
local senderScale = make("UIScale", senderWindow, {Scale = 1})
local senderHeader = make("Frame", senderWindow, {Name = "header", Size = UDim2.new(1, -54, 0, SD.head),
    BackgroundTransparency = 1, Active = true})
state.makeBadge(senderWindow, "badge", 8, 8, 24)
text(senderHeader, "title", "SENDER", UDim2.fromOffset(38, 10), UDim2.new(1, -42, 0, 20), 11, white, true)
state.headerRule(senderWindow, SD.head - 1, 10)
local senderExpand = button(senderWindow, "expand", "−", UDim2.new(1, -48, 0, 10), UDim2.fromOffset(20, 20))
senderExpand.TextSize = 14
local senderClose = button(senderWindow, "close", "×", UDim2.new(1, -24, 0, 10), UDim2.fromOffset(20, 20))
senderClose.TextSize = 14
local senderBody = make("CanvasGroup", senderWindow, {Name = "body", Position = UDim2.fromOffset(0, SD.head),
    Size = UDim2.new(1, 0, 1, -SD.head), BackgroundTransparency = 1})
local announcementBox = make("TextBox", senderBody, {Name = "message", Position = UDim2.fromOffset(10, 4),
    Size = UDim2.new(1, -20, 0, 60), BackgroundColor3 = Color3.fromRGB(12, 12, 16),
    BackgroundTransparency = 0.22, Text = "", PlaceholderText = "Type An Announcement...",
    PlaceholderColor3 = muted, TextColor3 = white, TextSize = 11, Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, BorderSizePixel = 0})
round(announcementBox, 8)
do
    local outline = stroke(announcementBox, accent, 0.5)
    connect(announcementBox.Focused, function() animate(outline, {Color = accent, Transparency = 0.18}) end)
    connect(announcementBox.FocusLost, function() animate(outline, {Color = accent, Transparency = 0.5}) end)
end
make("UIPadding", announcementBox, {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
local senderStatus = text(senderBody, "status", "Shown Only On Your Screen", UDim2.fromOffset(11, 68),
    UDim2.new(1, -22, 0, 14), 10, muted)
local send = button(senderBody, "send", "SEND", UDim2.new(1, -80, 1, -30), UDim2.fromOffset(70, 22), true)
send.TextSize = 11
for _, item in ipairs({senderWindow, senderShadow, senderBody}) do item:SetAttribute("xv_window_animation", true) end
local senderPosition = saved.senderPosition
local senderPointer, senderClosing = nil, false
local senderCollapsed, senderEpoch = saved.senderCollapsed == true, 0
local function fitSender(smooth, duration)
    if state.closing or senderClosing then return end
    local usable = root.AbsoluteSize
    if usable.X < 10 or usable.Y < 10 then return end
    local height = senderCollapsed and SD.head or SD.h
    local factor = fitScale(SD.w, height, usable)
    senderScale.Scale, senderShadowScale.Scale = factor, factor
    if not senderPosition then
        local proposedX = (state.x or 12) + state.width * scale.Scale + 18
        local x = proposedX + SD.w * factor + 12 <= usable.X and proposedX or (usable.X - SD.w * factor) / 2
        senderPosition = Vector2.new(x, state.y or (usable.Y - SD.h * factor) / 2)
    end
    senderPosition = Vector2.new(
        math.clamp(senderPosition.X, -(SD.w * factor - 40), usable.X - 40),
        math.clamp(senderPosition.Y, -(height * factor - 40), usable.Y - 40))
    local position = UDim2.fromOffset(senderPosition.X, senderPosition.Y)
    local size = UDim2.fromOffset(SD.w, height)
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
    round(windowShadow, 14)
    local shadowScale = make("UIScale", windowShadow, {Scale = 1})
    local window = make("CanvasGroup", root, {Name = name, Visible = false,
        Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Halloween.background,
        BackgroundTransparency = 1, GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 120})
    round(window, 14) stroke(window, accent, 0.3).Thickness = 1.5
    local surface = make("Frame", window, {Name = "surface", Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Halloween.background, BackgroundTransparency = 0,
        BorderSizePixel = 0, ZIndex = 0})
    round(surface, 14)
    window:SetAttribute("theme", "XV")
    state.addBackdrop(surface, size.X, size.Y, function() return window.Visible and window.Size.Y.Offset > 60 end)
    local header = make("Frame", window, {Name = "header", Size = UDim2.new(1, -66, 0, 52),
        BackgroundTransparency = 1, Active = true, ZIndex = 121})
    local windowBadge = state.makeBadge(window, "badge", 10, 11, 30)
    windowBadge.ZIndex = 122
    text(header, "title", title:upper(), UDim2.fromOffset(48, 16), UDim2.new(1, -52, 0, 20), 12, white, true)
    state.headerRule(window, 51, 14).ZIndex = 122
    local collapseButton = button(window, "expand", "−", UDim2.new(1, -58, 0, 14), UDim2.fromOffset(22, 22))
    collapseButton.ZIndex = 122 collapseButton.TextSize = 16
    local closeButton = button(window, "close", "×", UDim2.new(1, -32, 0, 14), UDim2.fromOffset(22, 22))
    closeButton.ZIndex = 122 closeButton.TextSize = 16
    local body = make("CanvasGroup", window, {Name = "body", Position = UDim2.fromOffset(14, 52),
        Size = UDim2.new(1, -28, 1, -62), BackgroundTransparency = 1, ZIndex = 121})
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
        local height = collapsed and 52 or size.Y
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
local retypeButton = button(tabPages[1], "retype", "RETYPE", UDim2.new(1/3, 4, 1, -30), UDim2.new(1/3, -8, 0, 26))
local adminButton = button(tabPages[1], "admin_abuse_helper", "HELPER", UDim2.new(2/3, 4, 1, -30), UDim2.new(1/3, 0, 0, 26))
for _, footerButton in ipairs({clear, senderButton, fpsButton, retypeButton, adminButton}) do
    footerButton.TextSize = 13
    footerButton.TextScaled = true
    make("UITextSizeConstraint", footerButton, {MinTextSize = 10, MaxTextSize = 13})
    footerButton:SetAttribute("xv_window_animation", true)
    make("UIPadding", footerButton, {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3)})
end
-- ── XV Helper: Auto Buy (proximity prompts) + Standstill (anchors your character) ──
local adminWindow, adminBody, openAdminWindow = makeToolWindow("xv_helper_window", "XV Helper", Vector2.new(210, 214))
local adminStatus = text(adminBody, "status", "Helper Idle", UDim2.fromOffset(2, 0), UDim2.new(1, -4, 0, 22), 11, highlight, true)
toolSection(adminBody, "helper_options_panel", 26, 88)
toolDivider(adminBody, "helper_divider", 70)
adminHelper = (function()
    local ProximityPromptService = game:GetService("ProximityPromptService")
    local h = {alive = true, autoBuy = type(saved.adminAbuse) == "table" and saved.adminAbuse.autoBuy == true,
        standstill = false, status = "Helper Idle"}
    local connections = {}
    local function anchor(on)
        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if rootPart then rootPart.Anchored = on == true end
    end
    local function refreshStatus()
        local parts = {}
        if h.autoBuy then parts[#parts + 1] = "Auto Buy" end
        if h.standstill then parts[#parts + 1] = "Standstill" end
        h.status = #parts > 0 and (table.concat(parts, " · ") .. " On") or "Helper Idle"
        if adminStatus then adminStatus.Text = h.status end
    end
    connections[#connections + 1] = ProximityPromptService.PromptShown:Connect(function(prompt)
        if not h.alive or not h.autoBuy or not prompt or not prompt.Parent then return end
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, prompt)
        else
            task.spawn(function()
                pcall(function()
                    prompt:InputHoldBegin()
                    task.wait(prompt.HoldDuration or 0)
                    prompt:InputHoldEnd()
                end)
            end)
        end
    end)
    -- standstill resets on respawn
    connections[#connections + 1] = player.CharacterAdded:Connect(function()
        h.standstill = false
        refreshStatus()
        if updateToolRows then updateToolRows() end
    end)
    task.spawn(function()
        while h.alive do
            if h.standstill then anchor(true) end
            task.wait(0.35)
        end
    end)
    function h:setAutoBuy(value) self.autoBuy = value == true refreshStatus() end
    function h:setStandstill(value) self.standstill = value == true anchor(self.standstill) refreshStatus() end
    function h:snapshot() return {autoBuy = self.autoBuy} end
    function h:stop()
        self.alive = false
        for _, connection in ipairs(connections) do pcall(connection.Disconnect, connection) end
        if self.standstill then anchor(false) end
        self.standstill = false
    end
    refreshStatus()
    return h
end)()
toolToggle(adminBody, "auto_buy", "Auto Buy", 30,
    function() return adminHelper and adminHelper.autoBuy end,
    function(v) if adminHelper then adminHelper:setAutoBuy(v) end end)
toolToggle(adminBody, "standstill", "Standstill", 72,
    function() return adminHelper and adminHelper.standstill end,
    function(v) if adminHelper then adminHelper:setStandstill(v) end end)
local adminInfo = text(adminBody, "info", "Auto Buy fires nearby buy prompts. Standstill anchors you in place until you respawn.",
    UDim2.fromOffset(2, 124), UDim2.new(1, -4, 0, 44), 10, muted)
adminInfo.TextWrapped = true
adminInfo.TextYAlignment = Enum.TextYAlignment.Top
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
    if state.syncAutoSolver then state.syncAutoSolver() end
    if updateToolRows then updateToolRows() end
    for _, update in ipairs(toggles) do update() end
    amount.Text = tostring(engine.amount)
    amount.TextTransparency = engine.partsMode and 0 or 0.55
    countHint.Text = engine.partsMode and "Parts Required"
        or (engine.guess and "Guess Each Part" or "Single Code")
    -- Derive progress variables from engine state
    local collected = #engine.parts
    local target = engine.partsMode and engine.amount or (engine.guess and math.max(collected, 1) or 1)
    local unknownTotal = engine.guess and not engine.partsMode
    local fraction = (not unknownTotal and target > 0) and math.min(collected / target, 1) or 0
    local mode
    if engine.pending then mode = "Checking"
    elseif collected > 0 then mode = "Parts"
    elseif engine.enabled or engine.autoMode then mode = "Waiting"
    else mode = "Off" end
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
            or (lower:find("already", 1, true) and (lower:find("redeem", 1, true)))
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
-- Mount TracedOptimizer into a dedicated overlay frame inside the panel
local optimizerOverlay = make("Frame", panel, {
    Name = "optimizer_overlay", Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1, Visible = false, ZIndex = 50,
})
local optimizerG = mountOptimizer(optimizerOverlay)
-- A lightweight stub so fps-referencing code paths don't error
state.fps = {enabled = false, busy = false,
    setEnabled = function(self, v) self.enabled = v == true end,
    stop = function() end}
connect(fpsButton.Activated, function()
    optimizerOverlay.Visible = not optimizerOverlay.Visible
    optimizerG.Optimizer.Visible = optimizerOverlay.Visible
    fpsButton.Text = optimizerOverlay.Visible and "CLOSE OPT" or "OPTIMIZER"
end)
state.config = Config
state.snapshot = function()
    local snapshot = engine:snapshot()
    snapshot.fpsBoost = state.fps.enabled
    snapshot.webhook = redemptionWebhook and redemptionWebhook:snapshot() or {}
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
    local lower = plain:lower()
    -- Full synonym detection: matches every trigger phrase xvExtractCodeAfterTrigger knows.
    local _xvPlainRA = plain:gsub("%.+", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local codeMarker = xvExtractCodeAfterTrigger(_xvPlainRA) ~= nil
    if engine.autoMode and codeMarker then
        local accepted = engine:receive(...)
        if accepted then state.syncAutoSolver() end
        return accepted
    end
    -- Auto-enable redeem when a trigger phrase is detected, even outside autoMode.
    if codeMarker and not engine.enabled then
        engine:setEnabled(true)
        if ensureSetup then pcall(ensureSetup) end
    end
    if engine.enabled
        and plain:match("^[A-Za-z0-9]+$") then return engine:receive(...) end
    return false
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
    local ok, upvalues = pcall(debug.getupvalues, notification.Start)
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
                if state.logRedeem then pcall(state.logRedeem, code, isSuccess, nativeMessage) end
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
    return type(firesignal) == "function" and type(getconnections) == "function"
        and type(debug.getupvalues) == "function"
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
state.settingsRestoring = false
state.persistSettings(true)
ensureSetup() -- Capture recent trusted announcements even while the switches are off.
animate(panel, {GroupTransparency = 0}, 0.28)

