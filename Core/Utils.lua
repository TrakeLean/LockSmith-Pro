-- Utils.lua
-- Utility functions for LockSmithPro

LockSmithPro = LockSmithPro or {}
LockSmithPro.Utils = {}

-- ================================
-- Chat Logging
-- ================================

function LockSmithPro:IsDebugChatEnabled()
    return LockSmithProDB and LockSmithProDB.debugChat == true
end

function LockSmithPro:DebugPrint(message)
    if not self:IsDebugChatEnabled() then
        return
    end

    if message == nil then
        return
    end

    print("|cff66ccffLockSmithPro Debug:|r " .. tostring(message))
end

-- ================================
-- Timer System
-- ================================

function LockSmithPro.Utils:ScheduleRepeatingTimer(callback, interval)
    return C_Timer.NewTicker(math.max(1, tonumber(interval) or 60), callback)
end

function LockSmithPro.Utils:CancelTimer(timer)
    if timer then timer:Cancel() end
end

-- ================================
-- Gold Formatting
-- ================================

function LockSmithPro.Utils:FormatGold(copper)
    if copper == 0 then return "0c" end

    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local copperRemainder = copper % 100

    local result = ""
    if gold > 0 then
        result = gold .. "g"
    end
    if silver > 0 then
        if result ~= "" then result = result .. " " end
        result = result .. silver .. "s"
    end
    if copperRemainder > 0 or result == "" then
        if result ~= "" then result = result .. " " end
        result = result .. copperRemainder .. "c"
    end

    return result
end

-- ================================
-- Message Throttling
-- ================================

local lastMessageTime = {}
local MESSAGE_THROTTLE = 10 -- seconds between messages to same target

local lastWhisperTime = -math.huge
function LockSmithPro.Utils:CanSendMessage(target)
    return LockSmithPro.Compat:Remember(lastMessageTime, LockSmithPro.Compat:NameKey(target), MESSAGE_THROTTLE)
end

function LockSmithPro.Utils:SendThrottledWhisper(target, message)
    if not LockSmithPro.Compat:CanAutomate() then return false end
    if not LockSmithPro.Compat:IsString(message) or message == "" or #message > 255 then return false end
    if GetTime() - lastWhisperTime < 2 then return false end
    if self:CanSendMessage(target) then
        lastWhisperTime = GetTime()
        return LockSmithPro.Compat:SendChat(message, "WHISPER", target)
    end
    return false
end

-- ================================
-- Channel Helpers
-- ================================

function LockSmithPro.Utils:GetChannelID(channelName)
    local id = GetChannelName(channelName)
    if id and id > 0 then
        return id
    end
    return nil
end

local SERVICES_ZONE_CHANNEL_ID = 42

function LockSmithPro.Utils:IsServicesChannel(zoneChannelID, name)
    if not LockSmithPro.Compat:IsNumber(zoneChannelID) then return false end
    if zoneChannelID == SERVICES_ZONE_CHANNEL_ID then return true end
    if zoneChannelID <= 0 or not LockSmithPro.Compat:IsString(name) then return false end
    local baseName = name:lower():match("^(.-) %- ") or name:lower()
    return baseName == "services" or baseName == "trade (services)"
        or (_G.TRADE_SERVICES and baseName == _G.TRADE_SERVICES:lower())
end

function LockSmithPro.Utils:GetBuiltInChannelID(zoneChannelID, fallbackName)
    local getInfo = C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier
    if getInfo and GetChannelList then
        local channels = {GetChannelList()}
        for i = 1, #channels, 3 do
            local id = channels[i]
            if LockSmithPro.Compat:IsNumber(id) and id > 0 and not channels[i + 2] then
                local info = getInfo(tostring(id))
                if info and LockSmithPro.Compat:IsNumber(info.zoneChannelID) then
                    if info.zoneChannelID == zoneChannelID
                        or (zoneChannelID == SERVICES_ZONE_CHANNEL_ID and self:IsServicesChannel(info.zoneChannelID, info.name)) then
                        return id
                    end
                end
            end
        end
        return nil
    end

    return self:GetChannelID(fallbackName)
end

function LockSmithPro.Utils:GetServicesChannelID()
    local id = self:GetBuiltInChannelID(SERVICES_ZONE_CHANNEL_ID, _G.TRADE_SERVICES or "Trade (Services)")
    if not id and not (C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier and GetChannelList) then
        return self:GetChannelID("Services")
    end
    return id
end

function LockSmithPro.Utils:SendToChannel(message, channelName)
    local channelID = self:GetChannelID(channelName)
    if channelID then
        return LockSmithPro.Compat:SendChat(message, "CHANNEL", channelID)
    end
    return false
end

-- All invite entry points share cooldowns and group checks.
local inviteTimes = {}
local lastInviteTime = -math.huge
function LockSmithPro.Utils:InvitePlayer(target, automatic)
    local compat = LockSmithPro.Compat
    local key = compat:NameKey(target)
    if not key or (InCombatLockdown and InCombatLockdown()) then return false end
    -- Chat lockdown still gates background actions. Outgoing chat permission
    -- applies to messages; party invitations have their own permission check.
    if automatic and C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
        and C_ChatInfo.InChatMessagingLockdown() then return false end
    if compat:IsGroupMember(target) then return false end
    if C_PartyInfo and C_PartyInfo.CanInvite and not C_PartyInfo.CanInvite() then return false end
    if IsInGroup and IsInGroup() then
        if not (UnitIsGroupLeader("player") or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))) then return false end
        local capacity = IsInRaid and IsInRaid() and 40 or 5
        if GetNumGroupMembers() >= capacity then return false end
    end
    if GetTime() - lastInviteTime < 2 then return false end
    if not compat:Remember(inviteTimes, key, 30) then return false end
    local invite = C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit or InviteByName
    if not invite then return false end
    lastInviteTime = GetTime()
    local ok, result = pcall(invite, target)
    ok = ok and result ~= false
    if ok and LockSmithPro.ChatMonitor then LockSmithPro.ChatMonitor:OnInviteSent(target) end
    return ok
end

-- ================================
-- Auto Raid Marker
-- ================================

local customerMarkerIcons = {3, 7, 4, 5, 6, 2, 8}
local markerFrame = CreateFrame("Frame")
markerFrame:RegisterEvent("GROUP_ROSTER_UPDATE")

local function SetMarker(unit, icon)
    local ok, result = pcall(SetRaidTarget, unit, icon)
    return ok and result ~= false
end

markerFrame:SetScript("OnEvent", function()
    local settings = LockSmithProDB
    if not settings or not LockSmithPro:IsRunning() then return end
    if not settings.autoMarkSelf and not settings.autoMarkCustomers then return end
    if not SetRaidTarget or not GetRaidTargetIndex then return end
    if not LockSmithPro.Compat:CanAutomate() or (InCombatLockdown and InCombatLockdown()) then return end
    if not UnitIsGroupLeader or not UnitIsGroupLeader("player") then return end

    local compat = LockSmithPro.Compat
    local playerKey = compat:NameKey(compat:UnitAddress("player"))
    local playerIcon = GetRaidTargetIndex("player")
    if not compat:IsReadable(playerIcon) then return end
    local occupied, unmarked = {}, {}
    if compat:IsNumber(playerIcon) and playerIcon > 0 then occupied[playerIcon] = true end

    local raid = IsInRaid and IsInRaid()
    local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        local key = compat:NameKey(compat:UnitAddress(unit))
        if key and key ~= playerKey then
            local icon = GetRaidTargetIndex(unit)
            if not compat:IsReadable(icon) then return end
            if compat:IsNumber(icon) and icon > 0 then
                occupied[icon] = true
            else
                unmarked[#unmarked + 1] = unit
            end
        end
    end

    if settings.autoMarkSelf and not occupied[1] then
        if SetMarker("player", 1) and compat:IsNumber(playerIcon) and playerIcon > 0 then occupied[playerIcon] = nil end
    end
    if not settings.autoMarkCustomers then return end

    local nextIcon = 1
    for _, unit in ipairs(unmarked) do
        while occupied[customerMarkerIcons[nextIcon]] do nextIcon = nextIcon + 1 end
        local icon = customerMarkerIcons[nextIcon]
        if not icon then break end
        if SetMarker(unit, icon) then nextIcon = nextIcon + 1 end
    end
end)
