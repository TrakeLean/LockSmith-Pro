-- Advertisement.lua
-- Advertisement system with timer

LockSmithPro = LockSmithPro or {}
LockSmithPro.Advertisement = {}

local adTimer = nil
local adDeadline
LockSmithPro.Advertisement.adReady = false

-- Spell link constant
local SPELL_LINK_PICKLOCK = "|cff71d5ff|Hspell:1804|h[Pick Lock]|h|r"
local adChannelKeys = {"trade", "services", "general", "lfg", "yell"}
local builtInAdChannels = {
    {key = "trade", zoneID = 2, name = "Trade"},
    {key = "general", zoneID = 1, name = "General"},
    {key = "lfg", zoneID = 26, name = "LookingForGroup"},
}

local function CopyChannels(channels)
    local copy = {}
    for _, key in ipairs(adChannelKeys) do copy[key] = not not channels[key] end
    return copy
end

function LockSmithPro.Advertisement:GetPresetSlots()
    local slots, remaining = {}, {}
    for slot, preset in pairs(LockSmithProDB.adPresets) do
        if type(slot) == "number" and slot > 0 and slot % 1 == 0 and type(preset) == "table" then
            remaining[slot] = true
        end
    end
    for _, slot in ipairs(LockSmithProDB.adPresetOrder) do
        if remaining[slot] then
            slots[#slots + 1] = slot
            remaining[slot] = nil
        end
    end
    local unordered = {}
    for slot in pairs(remaining) do unordered[#unordered + 1] = slot end
    table.sort(unordered)
    for _, slot in ipairs(unordered) do slots[#slots + 1] = slot end
    return slots
end

function LockSmithPro.Advertisement:MovePreset(slot, direction)
    local slots = self:GetPresetSlots()
    for i, candidate in ipairs(slots) do
        if candidate == slot then
            local destination = i + direction
            if not slots[destination] then return end
            slots[i], slots[destination] = slots[destination], slots[i]
            LockSmithProDB.adPresetOrder = slots
            return destination
        end
    end
end

function LockSmithPro.Advertisement:AddPreset()
    local slots = self:GetPresetSlots()
    local highest = 0
    for _, slot in ipairs(slots) do highest = math.max(highest, slot) end
    LockSmithProDB.adPresets[highest + 1] = {}
end

function LockSmithPro.Advertisement:DeletePreset(slot)
    if type(LockSmithProDB.adPresets[slot]) ~= "table" then return false end
    LockSmithProDB.adPresets[slot] = nil
    LockSmithProDB.adPresetOrder = self:GetPresetSlots()
    if LockSmithProDB.activeAdPreset == slot then LockSmithProDB.activeAdPreset = nil end
    return true
end

local function MatchesCurrentAd(preset)
    if type(preset) ~= "table" or type(preset.channels) ~= "table" or preset.message ~= LockSmithProDB.adMessage then
        return false
    end
    for _, key in ipairs(adChannelKeys) do
        if (not not preset.channels[key]) ~= (not not LockSmithProDB.adChannels[key]) then return false end
    end
    return true
end

function LockSmithPro.Advertisement:GetActivePreset()
    local presets = LockSmithProDB.adPresets
    local preferred = LockSmithProDB.activeAdPreset
    if MatchesCurrentAd(presets[preferred]) then return preferred end
    for _, slot in ipairs(self:GetPresetSlots()) do
        if MatchesCurrentAd(presets[slot]) then return slot end
    end
end

function LockSmithPro.Advertisement:SavePreset(slot, name)
    name = name:match("^%s*(.-)%s*$")
    LockSmithProDB.adPresets[slot] = {
        name = name ~= "" and name or ("Preset " .. slot),
        message = LockSmithProDB.adMessage,
        channels = CopyChannels(LockSmithProDB.adChannels),
    }
    LockSmithProDB.activeAdPreset = slot
end

function LockSmithPro.Advertisement:LoadPreset(slot)
    local preset = LockSmithProDB.adPresets[slot]
    if type(preset) ~= "table" or type(preset.message) ~= "string" or type(preset.channels) ~= "table" then return false end
    LockSmithProDB.adMessage = preset.message
    LockSmithProDB.adChannels = CopyChannels(preset.channels)
    LockSmithProDB.activeAdPreset = slot
    return true
end

function LockSmithPro.Advertisement:GetPreview()
    local message = self:ProcessAdMessage(LockSmithProDB.adMessage)
    local valid = LockSmithPro.Compat:ValidateChatMessage(message)
    local visibleText = message:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("||", "|")
    -- Each UTF-8 code point starts with a byte outside the continuation range.
    local _, characters = visibleText:gsub("[^\128-\191]", "")
    return message, #message, valid, characters
end

-- Process ad message variables
function LockSmithPro.Advertisement:ProcessAdMessage(message)
    if type(message) ~= "string" then
        return ""
    end

    -- Replace %SPELL_LINK% with the Pick Lock spell link
    message = string.gsub(message, "%%SPELL_LINK%%", SPELL_LINK_PICKLOCK)

    return message
end

local function ReportSendFailure(reason, message)
    local explanation
    if reason == "too_long" then
        explanation = "Advertisement is " .. #message .. " bytes after inserting the spell link (maximum 255). Shorten it in Settings."
    elseif reason == "empty" then
        explanation = "Enter an advertisement message in Settings first."
    elseif reason == "unavailable" then
        explanation = "Chat sending is unavailable on this client."
    elseif reason == "rejected" or reason == "restricted" then
        explanation = "The client rejected the advertisement. Try sending it through the normal chat box."
    else
        explanation = "No selected chat channels are available. Join a channel or enable Yell in Settings."
    end
    print("|cffff0000LockSmithPro:|r " .. explanation)
end

local function AdvertisementSent(self)
    self:ClearAdReady()
    self:RestartTimer()
    if LockSmithPro.Dashboard then LockSmithPro.Dashboard:UpdateAdButton() end
end

function LockSmithPro.Advertisement:SendYellAdvertisement()
    local message = self:ProcessAdMessage(LockSmithProDB.adMessage)
    local sent, reason = LockSmithPro.Compat:SendChat(message, "YELL", nil, true)
    if sent then
        AdvertisementSent(self)
        print("|cff00ff00LockSmithPro:|r Advertisement submitted to Yell")
    else
        ReportSendFailure(reason, message)
    end
    return sent
end

-- Send advertisement to configured channels
function LockSmithPro.Advertisement:SendAdvertisement()
    local message = self:ProcessAdMessage(LockSmithProDB.adMessage)
    local valid, reason = LockSmithPro.Compat:ValidateChatMessage(message)
    if not valid then ReportSendFailure(reason, message); return false end
    local sentCount, failureReason = 0, nil
    local submittedChannels = {}

    local function Send(channel, target)
        if target then
            if submittedChannels[target] then return end
            submittedChannels[target] = true
        end
        local sent, why = LockSmithPro.Compat:SendChat(message, channel, target, true)
        if sent then sentCount = sentCount + 1 else failureReason = why end
    end
    for _, channel in ipairs(builtInAdChannels) do
        if LockSmithProDB.adChannels[channel.key] then
            local id = LockSmithPro.Utils:GetBuiltInChannelID(channel.zoneID, channel.name)
            if id then Send("CHANNEL", id) end
        end
    end
    if LockSmithProDB.adChannels.services and LockSmithPro.Compat:IsForever() then
        local id = LockSmithPro.Utils:GetServicesChannelID()
        if id then Send("CHANNEL", id) end
    end
    if LockSmithProDB.adChannels.yell then Send("YELL") end

    if sentCount > 0 then
        print("|cff00ff00LockSmithPro:|r Advertisement submitted to " .. sentCount .. " channel(s)")

        AdvertisementSent(self)
    else
        ReportSendFailure(failureReason, message)
    end
    return sentCount > 0
end

function LockSmithPro.Advertisement:NotifyAdReady()
    if self.adReady then return end

    self.adReady = true
    print("|cff00ff00LockSmithPro:|r Advertisement ready. Use the dashboard to send.")

    -- No longer show popup - dashboard handles this
end

function LockSmithPro.Advertisement:ClearAdReady()
    if not self.adReady then return end

    self.adReady = false
    -- No longer use popup - dashboard handles this
end

function LockSmithPro.Advertisement:GetReminderSeconds()
    if self.adReady or not adDeadline then return 0 end
    return math.max(0, math.ceil(adDeadline - GetTime()))
end

-- Start advertisement timer
function LockSmithPro.Advertisement:StartAdTimer()
    self:StopAdTimer() -- Clear any existing timer

    if not LockSmithProDB.adTimerEnabled then return end

    local interval = math.max(30, math.min(600, tonumber(LockSmithProDB.adTimerInterval) or 60))

    adDeadline = GetTime() + interval
    adTimer = LockSmithPro.Utils:ScheduleRepeatingTimer(function()
        if LockSmithPro:IsRunning() and LockSmithProDB.adTimerEnabled then
            adDeadline = GetTime() + interval
            LockSmithPro.Advertisement:NotifyAdReady()
        end
    end, interval)

    print("|cff00ff00LockSmithPro:|r Ad timer started (every " .. interval .. " seconds)")
end

-- Stop advertisement timer
function LockSmithPro.Advertisement:StopAdTimer()
    adDeadline = nil
    if adTimer then
        LockSmithPro.Utils:CancelTimer(adTimer)
        adTimer = nil
    end

    self:ClearAdReady()
end

-- Restart timer with new interval
function LockSmithPro.Advertisement:RestartTimer()
    if LockSmithProDB.adTimerEnabled and LockSmithPro:IsRunning() then
        self:StartAdTimer()
    end
end
