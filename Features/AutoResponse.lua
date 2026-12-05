-- AutoResponse.lua
-- Auto-response system for insufficient skill

LockSmithPro = LockSmithPro or {}
LockSmithPro.AutoResponse = {}
local pendingThankYou

-- Send low skill whisper
function LockSmithPro.AutoResponse:SendLowSkillWhisper(target, currentSkill, requiredSkill)
    if not LockSmithProDB.lowSkillWhisper then
        return false
    end

    local message = LockSmithProDB.lowSkillMessage
    message = string.gsub(message, "%%CURRENT%%", tostring(currentSkill))
    message = string.gsub(message, "%%REQUIRED%%", tostring(requiredSkill))

    return LockSmithPro.Utils:SendThrottledWhisper(target, message)
end

-- Handle a lockpick request that we can't fulfill
function LockSmithPro.AutoResponse:HandleInsufficientSkill(sender, boxData)
    local currentSkill = LockSmithPro.Skills:GetCachedSkill()
    local requiredSkill = boxData and boxData.skill or 1

    self:SendLowSkillWhisper(sender, currentSkill, requiredSkill)
end

-- Send thank-you whisper after a tip
function LockSmithPro.AutoResponse:SendThankYouWhisper(target, tipAmount)
    if not LockSmithProDB or not LockSmithProDB.thankYouWhisper then
        return false
    end
    if not LockSmithPro.Compat:NameKey(target) then
        return false
    end

    local message = LockSmithProDB.thankYouMessage
    if type(message) ~= "string" or message == "" then
        return false
    end

    local tipText = LockSmithPro.Utils:FormatGold(tipAmount or 0)
    message = string.gsub(message, "%%TIP%%", tipText)

    if not LockSmithPro:IsRunning() then return false end
    if LockSmithPro.Utils:SendThrottledWhisper(target, message) then return true end

    if LockSmithPro.Compat:IsForever() and LockSmithPro.Compat:ValidateChatMessage(message) then
        pendingThankYou = {
            target = target,
            message = message,
            generation = LockSmithPro:GetSessionGeneration(),
        }
        print("|cff00ff00LockSmithPro:|r Thank-you for " .. target .. " is ready. Use /ls thank to open it in chat.")
    end
    return false
end

function LockSmithPro.AutoResponse:DraftThankYou()
    local draft = pendingThankYou
    if not draft or not LockSmithProDB.thankYouWhisper
        or draft.generation ~= LockSmithPro:GetSessionGeneration() then
        print("|cff00ff00LockSmithPro:|r No pending thank-you whisper for this session.")
        return
    end

    local editBox
    if ChatFrameUtil and ChatFrameUtil.ChooseBoxForSend and ChatFrameUtil.ActivateChat
        and not draft.message:find("^%s*/") then
        editBox = ChatFrameUtil.ChooseBoxForSend()
    end
    if not editBox then
        print("|cff00ff00LockSmithPro:|r Whisper " .. draft.target .. " manually: " .. draft.message)
        return
    end
    -- Set the full recipient directly so a Forever surname is never parsed as message text.
    editBox:SetTellTarget(draft.target)
    editBox:SetChatType("WHISPER")
    ChatFrameUtil.ActivateChat(editBox)
    editBox:SetText(draft.message)
    pendingThankYou = nil
end
