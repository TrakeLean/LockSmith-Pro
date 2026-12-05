-- Run from repository root: lua5.1 tests/regression.lua [classic|retail|forever|mop]
-- Mocked APIs test addon behavior; these do not emulate Blizzard taint enforcement.
local flavor = arg[1] or "classic"
local interfaces = {classic=20506, era=11509, retail=120105, forever=16001, mop=50504}
local interface = assert(interfaces[flavor])
local now, frames, timers, invites, whispers = 100, {}, {}, {}, {}
local allocations, regions = 0, 0
local secret = setmetatable({}, {__tostring=function() error("secret inspected") end})
local player = flavor == "forever" and "Ada Locksmith" or "Ada"
local units = {player={player, flavor ~= "forever" and "HomeRealm" or nil}, NPC={flavor == "forever" and "Alex Oak" or "Alex", flavor ~= "forever" and "OtherRealm" or nil}}
local combat, groupCount, leader = false, 0, true
local chatLocked, outgoingRestricted, canInvite = false, false, true
local money, tradeLink, slot7, skill = 500, nil, nil, 300
local nameOnlySlot
local methods = {}
local function noop() end
local function object(name)
    return setmetatable({name=name, scripts={}, events={}, shown=true, width=400,height=600}, {__index=function(_,k) if methods[k] then return methods[k] end; if k:match("^[A-Z]") then return noop end; return nil end})
end
function methods:SetScript(k,f) self.scripts[k]=f end
function methods:GetScript(k) return self.scripts[k] end
function methods:HookScript(k,f)
    local previous=self.scripts[k]
    self.scripts[k]=function(...)
        if previous then previous(...) end
        f(...)
    end
end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:UnregisterEvent(e) self.events[e]=nil end
function methods:GetName() return self.name end
function methods:GetObjectType() return "Frame" end
function methods:GetChildren() end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetAlpha(alpha) self.alpha=alpha end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetTextColor(r,g,b) self.textColor={r,g,b} end
function methods:SetHighlightColor(...) self.highlightColor={...} end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetCenter() return 0,0 end
function methods:GetPoint() return "CENTER",nil,"CENTER",0,0 end
function methods:SetPoint(...) self.point={...} end
function methods:GetEffectiveScale() return 1 end
function methods:SetText(t) self.text=t end
function methods:GetText() return self.text or "" end
function methods:SetMultiLine(v) self.multiline=v end
function methods:IsMultiLine() return self.multiline end
function methods:GetStringHeight() return 14 end
function methods:GetStringWidth() return 100 end
function methods:GetVerticalScroll() return self.verticalScroll or 0 end
function methods:SetVerticalScroll(v) self.verticalScroll=v end
function methods:GetVerticalScrollRange() return 100 end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetValue(v) self.value=v end
function methods:CreateFontString(name) regions=regions+1; local r=object(name); if name then _G[name]=r end; return r end
methods.CreateTexture=methods.CreateFontString
methods.CreateMaskTexture=methods.CreateFontString
function CreateFrame(kind,name,parent,template)
    allocations=allocations+1
    local f=object(name); f.parent=parent; frames[#frames+1]=f
    if name then _G[name]=f end
    if template == "PortraitFrameTemplate" then
        f.TitleContainer=object()
        f.CloseButton=object()
    end
    if template == "InputBoxTemplate" then
        f:SetScript("OnEditFocusGained", function(self) self.selectedAll=true end)
    end
    if template == "ChatConfigCheckButtonTemplate" then _G[name.."Text"]=f:CreateFontString() end
    if template == "OptionsSliderTemplate" then for _,suffix in ipairs({"Text","Low","High"}) do _G[name..suffix]=f:CreateFontString() end end
    return f
end
UIParent=object(); Minimap=object(); GameTooltip=object()
Minimap:SetSize(140,140)
UISpecialFrames={}; SlashCmdList={}; StaticPopupDialogs={}; SOUNDKIT={TELL_MESSAGE=1}
Settings={RegisterCanvasLayoutCategory=function() return {GetID=function() return 42 end} end, RegisterAddOnCategory=noop, OpenToCategory=function(id) assert(id==42,"settings category must be ID") end}
GetBuildInfo=function() return "test","test","test",interface end
GetTime=function() return now end
GetNormalizedRealmName=function() return "HomeRealm" end
UnitFullName=function(unit) if units[unit] then return unpack(units[unit]) end end
UnitName=UnitFullName
if flavor == "forever" then
    units.player={"Ada", "Locksmith"};units.NPC={"Alex", "Oak"}
    UnitNameUnmodified=UnitName
    Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=" "}}
    NameUtil={GetUnmodifiedUnitFullName=function(unit)
        local first,last=UnitNameUnmodified(unit)
        if last then return first .. " " .. last end
        return first
    end}
    C_SkillInfo={GetSkillLineInfoByID=function(id) assert(id==633);return {rank=300,maxRank=300} end}
end
UnitExists=function(u) return units[u] ~= nil end
UnitInRaid=function() return false end
IsInRaid=UnitInRaid
IsInGroup=function() return groupCount>0 end
GetNumGroupMembers=function() return groupCount end
GetNumSubgroupMembers=function() return math.max(0,groupCount-1) end
UnitIsGroupLeader=function() return leader end
UnitIsGroupAssistant=function() return false end
InCombatLockdown=function() return combat end
SetRaidTarget=noop
issecretvalue=function(v) return rawequal(v,secret) end
C_Spell={GetSpellName=function() return "Lockpicking" end}
if flavor == "classic" or flavor == "era" then
    GetNumSkillLines=function() return 1 end
    GetSkillLineInfo=function() return "Lockpicking",false,false,skill,0,0,375 end
end
C_PartyInfo={CanInvite=function() return canInvite end, InviteUnit=function(name) invites[#invites+1]=name end}
local function send(msg,channel,_,target) whispers[#whispers+1]={target=target,message=msg,channel=channel} end
C_ChatInfo={SendChatMessage=send, InChatMessagingLockdown=function() return chatLocked end, AreOutgoingAddonChatMessagesRestricted=function() return outgoingRestricted end}
if flavor == "classic" or flavor == "mop" then SendChatMessage=send end
ChatFrameUtil={SendTell=function(name) assert(type(name)=="string") end}
if flavor == "classic" or flavor == "era" or flavor == "mop" then ChatFrame_SendTell=ChatFrameUtil.SendTell end
GetChannelName=function(name) return 1 end
GetTradeTargetItemLink=function(slot) if slot==7 then return slot7 else return tradeLink end end
GetTradeTargetItemInfo=function(slot)
    if slot == nameOnlySlot then return "Worn Junkbox",nil,1 end
    if GetTradeTargetItemLink(slot) then return "Battered Junkbox",nil,1 end
end
GetTargetTradeMoney=function() return money end
ERR_TRADE_COMPLETE="Trade complete."
PlaySound=noop; date=os.date; time=os.time; print=noop
C_Timer={}
local function timer(delay,fn,repeating)
    local t={due=now+delay,fn=fn,delay=delay,repeating=repeating}
    function t:Cancel() self.cancelled=true end
    timers[#timers+1]=t
    return t
end
C_Timer.NewTicker=function(delay,fn) return timer(delay,fn,true) end
C_Timer.NewTimer=function(delay,fn) return timer(delay,fn,false) end
C_Timer.After=function(delay,fn) timer(delay,fn,false) end
local function advance(delta)
    now=now+delta
    local ready=timers; timers={}
    for _,t in ipairs(ready) do
        if not t.cancelled then
            if t.due<=now then
                if t.repeating then t.due=now+t.delay;timers[#timers+1]=t end
                t.fn()
            else timers[#timers+1]=t end
        end
    end
end
local function event(name,...)
    for _,f in ipairs(frames) do if f.events[name] and f.scripts.OnEvent then f.scripts.OnEvent(f,name,...) end end
end
local function eq(a,b,msg) assert(a==b,(msg or "mismatch")..": "..tostring(a).." ~= "..tostring(b)) end
local function channel(msg,sender,id) event("CHAT_MSG_CHANNEL",msg,sender,nil,nil,nil,nil,id,1,"Localized channel") end
for line in io.lines("LockSmithPro.toc") do
    line = line:gsub("\r$", "")
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\","/"))))("LockSmithPro") end
end
if flavor == "forever" then
    LockSmithProDB = {lowSkillMessage="",stats={sessionHistory={{boxes=11},{boxes=25}}}}
end
event("ADDON_LOADED","LockSmithPro")
event("PLAYER_LOGIN")
local A=LockSmithPro
if flavor == "forever" then
    eq(LockSmithProDB.stats.bestSessionBoxes,25,"seed the box record from saved history")
    eq(next(LockSmithProDB.stats.locations),nil,"older trades have no known location")
    eq(LockSmithProDB.lowSkillMessage,"","an intentionally blank message survives startup")
    LockSmithProDB.lowSkillMessage=A.DefaultSettings.lowSkillMessage
    LockSmithProTabstats.scripts.OnClick()
    LockSmithProTabContentstats.historyBtn.scripts.OnClick()
    eq(LockSmithProTabContentstats.historyList.rows[1].when:GetText(),"Unknown","partial session records can still be opened")
    LockSmithProTabContentstats.overviewBtn.scripts.OnClick()
    LockSmithProTabjobboard.scripts.OnClick()
    A.Statistics:ResetStats()
end
A:Start(); A.UI:OpenSettingsGUI()
eq(LockSmithProStartStopBtn:GetText(),"Stop","the Blizzard settings panel reflects the running state")
LockSmithProDB.monitorWhisper=false
LockSmithProDB.adChannels.trade=false
LockSmithProDB.adTimerInterval=40
LockSmithProSettingsPanel.scripts.OnShow()
eq(LockSmithProWhisperCheck:GetChecked(),false,"whisper settings refresh on opening the panel")
eq(LockSmithProAdTradeCheck:GetChecked(),false,"ad destinations refresh on opening the panel")
eq(LockSmithProTimerSlider.value,40,"the interval slider follows the dashboard value")
LockSmithProDB.monitorWhisper=true
LockSmithProDB.adChannels.trade=true
LockSmithProDB.adTimerInterval=60
LockSmithProSettingsPanel.scripts.OnShow()
local initialFrames=allocations
A.ChatMonitor:RegisterEvents(); eq(allocations,initialFrames,"duplicate registration")
-- Identities remain distinct, even when first names match.
assert(A.Compat:NameKey("Alex Oak")~=A.Compat:NameKey("Alex Pine"))
if flavor == "forever" then
    eq(A.Compat:UnitAddress("player"),"Ada Locksmith")
    local helper=NameUtil;NameUtil=nil
    eq(A.Compat:UnitAddress("player"),"Ada Locksmith","surname fallback")
    NameUtil=helper
end
assert(A.Compat:NameKey("Alex-HomeRealm")~=A.Compat:NameKey("Alex-OtherRealm"))
if flavor ~= "forever" then eq(A.Compat:NameKey("Alex"),A.Compat:NameKey("Alex-HomeRealm")) end
-- Native skill absence is unknown, not proof of insufficient skill.
local _,_,known=A.Skills:GetCachedSkill();eq(known,flavor=="classic" or flavor=="era" or flavor=="forever")
if flavor=="classic" then
    local legacy1,legacy2=GetNumSkillLines,GetSkillLineInfo
    GetNumSkillLines=nil;GetSkillLineInfo=nil
    GetProfessions=function() return nil,nil,nil,4 end
    GetProfessionInfo=function(i) assert(i==4);return "Lockpicking",nil,200,300,nil,nil,633 end
    eq(A.Skills:UpdateCache(),200,"sparse profession returns")
    GetProfessions=nil;GetProfessionInfo=nil;GetNumSkillLines=legacy1;GetSkillLineInfo=legacy2
    A.Skills:UpdateCache()
end
-- Matching respects channels, exclusions, ignores, skill and global cooldown.
if flavor == "forever" then
    A.Dashboard:ClearAllJobs()
    channel("need lockpick", "Services Buyer", 42)
    LockSmithProServicesCheck:SetChecked(false)
    LockSmithProServicesCheck.scripts.OnClick(LockSmithProServicesCheck)
    channel("need lockpick", "Disabled Services Buyer", 42)
    channel("need lockpick", "Custom Services Buyer", 0)
    local serviceJobs = 0
    for _, frame in ipairs(frames) do
        if rawget(frame, "job") then
            eq(frame.job.sender, "Services Buyer")
            eq(frame.job.channelName, "Services")
            serviceJobs = serviceJobs + 1
        end
    end
    eq(serviceJobs, 1, "monitor joined Services independently of Trade")
    LockSmithProDB.monitorServices = true
    A.Dashboard:ClearAllJobs()
end

LockSmithProMatchInviteCheck:SetChecked(true)
LockSmithProMatchInviteCheck.scripts.OnClick(LockSmithProMatchInviteCheck)
LockSmithProIncludeBox:SetText("sealed parcel, lockpick")
LockSmithProIncludeBox.scripts.OnTextChanged(LockSmithProIncludeBox, true)
channel("I have a SEALED PARCEL available","Buyer One",2)
eq(invites[1],"Buyer One","default AV exclusion inside an ordinary word")
local sent=#invites
channel("need lockpick","Buyer One",2);eq(#invites,sent)
channel("need lockpick","Buyer Two",2);eq(#invites,sent,"aggregate invite throttle")
advance(31)
A.ChatMonitor:AddToSessionIgnore("Ignored One")
channel("need lockpick","Ignored One",2);eq(#invites,sent)
channel("wts lockpick","Seller One",2);eq(#invites,sent)
channel("I have a sealed parcel for (AV)!","AV Buyer",2);eq(#invites,sent,"standalone AV excluded")
channel("AB: need lockpick","AB Buyer",2);eq(#invites,sent,"standalone AB excluded")
channel("need lockpick","Custom One",777);eq(#invites,sent)
LockSmithProDB.monitorTrade=false;channel("need lockpick","Disabled One",2);eq(#invites,sent);LockSmithProDB.monitorTrade=true
channel(secret,"Secret One",2);channel("lockpick",secret,2);channel("lockpick","Secret Two",secret)
combat=true;channel("need lockpick","Combat One",2);eq(#invites,sent);combat=false
leader=false;groupCount=2;channel("need lockpick","No Leader",2);eq(#invites,sent);leader=true;groupCount=0
chatLocked=true;channel("need lockpick","Locked One",2);eq(#invites,sent);chatLocked=false
outgoingRestricted=true
event("CHAT_MSG_WHISPER","I have a sealed parcel","Restricted One")
eq(#invites,sent+1,"outgoing chat restriction still permits a party invitation")
eq(invites[#invites],"Restricted One","matching whisper invite target")
sent=#invites
advance(31)
canInvite=false;channel("need lockpick","No Permission",2);eq(#invites,sent);canInvite=true
outgoingRestricted=false
local repeatCustomer="Repeat Customer"
LockSmithProDB.popupOnAnyWhisper=true
A.ChatMonitor:TrackTradePartner(repeatCustomer)
event("CHAT_MSG_WHISPER","Thanks!",repeatCustomer)
local function HasJob(sender)
    for _, frame in ipairs(frames) do
        local job=rawget(frame,"job")
        if job and job.sender==sender then return true end
    end
    return false
end
assert(not HasJob(repeatCustomer),"a courtesy whisper does not reopen the job")
event("CHAT_MSG_WHISPER","need lockpick again",repeatCustomer)
assert(HasJob(repeatCustomer),"a recent customer can submit another matching request")
LockSmithProDB.popupOnAnyWhisper=false
if known then
    local countBefore=#invites
    channel("lockpick |Hitem:31952:0|h[Khorium]|h", "Too Hard", 2)
    eq(#invites,countBefore,"insufficient known skill prevents invitation")
end
assert(A.ChatMonitor:IsSelfSender(flavor=="forever" and "Ada Locksmith" or "Ada-HomeRealm"))
assert(not A.ChatMonitor:IsSelfSender(flavor=="forever" and "Ada Different" or "Ada-OtherRealm"))
assert(A.Compat:OpenWhisper("Alex Oak"))
-- Manual action retains the full address on modern clients too.
advance(31);assert(A.Utils:InvitePlayer("Alex Oak"));eq(invites[#invites],"Alex Oak")
advance(31)
channel("need lockpick", "Returning Buyer", 2)
eq(invites[#invites],"Returning Buyer")
local inviteCount=#invites
advance(61)
event("GROUP_ROSTER_UPDATE")
channel("need lockpick again", "Returning Buyer", 2)
eq(#invites,inviteCount+1,"an expired invite does not blacklist a new request")
-- Removing/ignoring one same-first-name customer leaves the other intact.
A.Dashboard:ClearAllJobs()
local first,second="Alex-HomeRealm","Alex-OtherRealm"
if flavor=="forever" then first,second="Alex Oak","Alex Pine" end
A.Dashboard:AddJob(first,"lockpick",nil,"WHISPER",1)
A.Dashboard:AddJob(second,"lockpick",nil,"WHISPER",1)
A.Dashboard:RemoveJobsBySender(first)
local remaining=0
for _,f in ipairs(frames) do if rawget(f,"job") then remaining=remaining+1;eq(f.job.sender,second) end end
eq(remaining,1,"distinct customer removal")
A.ChatMonitor:AddToSessionIgnore(first);assert(not A.ChatMonitor:IsSessionIgnored(second))
-- Marker errors never create a repeating frame or delayed callback.
local oldMarker=SetRaidTarget
local oldMarkerIndex=GetRaidTargetIndex
local icons={Existing=3}
units.party1={"Existing"};units.party2={"Customer"};groupCount=3
GetRaidTargetIndex=function(unit) return icons[units[unit][1]] or 0 end
SetRaidTarget=function(unit,icon) icons[units[unit][1]]=icon end
event("GROUP_ROSTER_UPDATE")
eq(icons.Existing,3,"keep another member's existing icon")
eq(icons.Customer,7,"allocate an unused icon")
units.party1={"Replacement"}
event("GROUP_ROSTER_UPDATE")
eq(icons.Replacement,3,"reuse the icon of a member who left")
local markerFrames,markerTimers=allocations,#timers
icons.Replacement=nil
SetRaidTarget=function() error("simulated restriction") end
for i=1,100 do event("GROUP_ROSTER_UPDATE") end
SetRaidTarget=oldMarker
GetRaidTargetIndex=oldMarkerIndex
units.party1=nil;units.party2=nil;groupCount=0
eq(allocations,markerFrames,"marker frame allocation");eq(#timers,markerTimers,"marker scheduling")
-- Pooled job cards stop allocating after reaching the fixed cap.
A.Dashboard:ClearAllJobs()
for i=1,110 do A.Dashboard:AddJob("Customer "..i,"lockpick",nil,"TRADE",1) end
local plateauFrames,plateauRegions=allocations,regions
collectgarbage("collect");local memory=collectgarbage("count")
for i=111,1110 do A.Dashboard:AddJob("Customer "..i,"lockpick",nil,"TRADE",1) end
for i=1,50 do A.Dashboard:RebuildJobList() end
eq(allocations,plateauFrames,"job frame pool plateau");eq(regions,plateauRegions,"job region pool plateau")
collectgarbage("collect");assert(collectgarbage("count")-memory<150,"retained memory grew after job cap")
-- Rebound click handlers address the current job, not a previous card occupant.
local firstCard
for _,f in ipairs(frames) do if rawget(f,"job") and f.index==1 then firstCard=f end end
assert(firstCard);advance(31)
if flavor == "forever" then
    firstCard.scripts.OnClick(firstCard)
    LockSmithProTabContentjobboard.inviteBtn.scripts.OnClick()
else
    firstCard.inviteBtn.scripts.OnClick()
end
eq(invites[#invites],"Customer 1110")
A.Dashboard:ClearAllJobs()
for _,f in ipairs(frames) do if rawget(f,"index") then eq(rawget(f,"job"),nil,"release card data") end end
-- Repeated ad timer restarts allocate no frames and cancellation stops callbacks.
LockSmithProDB.adTimerEnabled=true
local before=allocations
for i=1,1000 do A.Advertisement:StartAdTimer();A.Advertisement:StopAdTimer() end
eq(allocations,before,"ad timer allocations")
advance(601);eq(A.Advertisement.adReady,false,"cancelled ad callback")
-- Bounded timestamp map under unique-sender flood.
local cache={}
for i=1,10000 do A.Compat:Remember(cache,"Name"..i,30) end
local count=0;for _ in pairs(cache) do count=count+1 end;eq(count,512)
advance(31);A.Compat:Remember(cache,"fresh",30);count=0;for _ in pairs(cache) do count=count+1 end;eq(count,1)
-- Server confirmation, cancellation, duplicate success and full trade identity.
A.Statistics:ResetStats()
event("TRADE_SHOW");event("TRADE_ACCEPT_UPDATE",1,1);eq(LockSmithProDB.stats.totalGold,0)
event("TRADE_CLOSED");advance(1);eq(LockSmithProDB.stats.totalGold,0)
event("TRADE_SHOW");event("TRADE_ACCEPT_UPDATE",1,1);event("TRADE_CLOSED");event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
eq(LockSmithProDB.stats.totalGold,500)
event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE);eq(LockSmithProDB.stats.totalGold,500)
local beforeWhispers=#whispers
A:Stop();A:Start();advance(3);eq(#whispers,beforeWhispers,"old thank-you cannot survive stop/start")
-- Slot 7 counts only a successful Pick Lock, and only after trade success.
slot7="|Hitem:16882:0|h[Box]|h";money=0
local oldBoxes=LockSmithProDB.stats.totalBoxes
event("TRADE_SHOW");event("TRADE_TARGET_ITEM_CHANGED",7)
event("UNIT_SPELLCAST_SUCCEEDED",secret,nil,secret)
event("UNIT_SPELLCAST_SUCCEEDED","player","cast",1804)
event("TRADE_ACCEPT_UPDATE",1,1);event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
eq(LockSmithProDB.stats.totalBoxes,oldBoxes+1)
local unrelatedAndBox="|Hitem:6948:0|h[Hearthstone]|h |Hitem:16882:0|h[Battered Junkbox]|h"
eq(A:IdentifyBoxType(unrelatedAndBox).key,"battered","skip unrelated links before a lockbox")
eq(A:GetBoxDataFromItemLink("|Hitem:6948:0|h[Hearthstone]|h","Battered Junkbox"),nil,"a link ID takes priority over the fallback name")
local boxTotal=LockSmithProDB.stats.totalBoxes
slot7=nil;nameOnlySlot=1
event("TRADE_SHOW");event("TRADE_ACCEPT_UPDATE",1,1);event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
eq(LockSmithProDB.stats.totalBoxes,boxTotal+1,"a known box counts when only its item name is available")
nameOnlySlot=nil
-- A successful thank-you uses the cached actual trade partner after closure.
advance(31);slot7=nil;money=750
local partnerBefore=units.NPC
event("TRADE_SHOW");event("TRADE_ACCEPT_UPDATE",1,1);event("TRADE_CLOSED")
units.NPC=nil;units.target={"Wrong", "Target"}
event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
advance(3)
eq(whispers[#whispers].target,flavor=="forever" and "Alex Oak" or "Alex-OtherRealm","trade recipient")
units.NPC=partnerBefore
-- An older close timer cannot clear the next trade's snapshot.
event("TRADE_SHOW");event("TRADE_CLOSED")
event("TRADE_SHOW");event("TRADE_ACCEPT_UPDATE",1,1)
local totalBefore=LockSmithProDB.stats.totalGold
advance(1);event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
eq(LockSmithProDB.stats.totalGold,totalBefore+750,"new trade survives old close timer")
-- Background communication remains gated; manual buttons reach the native API.
local sendsBefore=#whispers
chatLocked=true;eq(A.Compat:SendChat("hello","YELL"),false);eq(#whispers,sendsBefore)
outgoingRestricted=true
A.AutoResponse:SendThankYouWhisper("Alex Oak",50);eq(#whispers,sendsBefore)
local originalAd=LockSmithProDB.adMessage
local originalChannels=LockSmithProDB.adChannels
LockSmithProDB.adMessage="%SPELL_LINK% service available"
LockSmithProDB.adChannels={yell=true}
assert(A.Advertisement:SendAdvertisement());eq(#whispers,sendsBefore+1)
eq(whispers[#whispers].channel,"YELL")
advance(12)
eq(A.Advertisement:GetReminderSeconds(),48,"the displayed countdown uses the active reminder")
A.Advertisement.adReady=true
assert(A.Advertisement:SendYellAdvertisement());eq(#whispers,sendsBefore+2)
eq(A.Advertisement.adReady,false,"sending a Yell clears the ready reminder")
eq(A.Advertisement:GetReminderSeconds(),60,"sending a Yell restarts the countdown")
chatLocked=false;outgoingRestricted=false
-- Expanded links count against the byte limit; neither button sends malformed ads.
LockSmithProDB.adMessage=string.rep("x",220).."%SPELL_LINK%"
sendsBefore=#whispers
eq(A.Advertisement:SendAdvertisement(),false)
eq(A.Advertisement:SendYellAdvertisement(),false)
eq(#whispers,sendsBefore)
local valid,reason=A.Compat:ValidateChatMessage(A.Advertisement:ProcessAdMessage(LockSmithProDB.adMessage))
eq(valid,false);eq(reason,"too_long")
eq(A.Compat:ValidateChatMessage(string.rep("x",255)),true)
eq(A.Compat:ValidateChatMessage("   "),false)
-- API rejection is not reported as dispatch and does not clear the ready reminder.
LockSmithProDB.adMessage="Lockpicking service"
local nativeSend=C_ChatInfo.SendChatMessage
C_ChatInfo.SendChatMessage=function() error("hardware event or client restriction") end
A.Advertisement.adReady=true
eq(A.Advertisement:SendAdvertisement(),false);eq(A.Advertisement.adReady,true)
eq(A.Advertisement:SendYellAdvertisement(),false)
C_ChatInfo.SendChatMessage=nativeSend
-- Unjoined channels are not submitted; missing namespaced API uses the legacy API.
local originalGetChannelName=GetChannelName
GetChannelName=function() return 0 end
LockSmithProDB.adChannels={trade=true,general=true}
eq(A.Advertisement:SendAdvertisement(),false);eq(#whispers,sendsBefore)
GetChannelName=originalGetChannelName
local legacySend=SendChatMessage
SendChatMessage=nativeSend;C_ChatInfo.SendChatMessage=nil
assert(A.Advertisement:SendYellAdvertisement())
SendChatMessage=legacySend;C_ChatInfo.SendChatMessage=nativeSend
LockSmithProDB.adMessage=originalAd;LockSmithProDB.adChannels=originalChannels

if flavor == "forever" then
    local servicesID = 7
    GetChannelList = function() return 1, "Handel", false, 4, "Services", false, servicesID, "Dienste", false end
    C_ChatInfo.GetChannelInfoFromIdentifier = function(id)
        if id == tostring(servicesID) then return {zoneChannelID=42, name="Dienste"} end
        if id == "1" then return {zoneChannelID=2, name="Handel"} end
        return {zoneChannelID=0, name="Services"}
    end
    assert(LockSmithProDB.adChannels.services, "enable Services for existing Forever users by default")
    LockSmithProDB.adChannels={trade=true,services=true}
    GetChannelName=function() return 0 end
    local countBefore=#whispers
    SlashCmdList.LockSmithPro("ad")
    eq(#whispers,countBefore+2)
    eq(whispers[countBefore+1].target,1,"localized Trade resolves by its system channel ID")
    eq(whispers[#whispers].target,7,"Services advertisement uses the joined channel slot")
    servicesID=9
    LockSmithProDB.adChannels.trade=false
    SlashCmdList.LockSmithPro("ad")
    eq(whispers[#whispers].target,9,"resolve the slot again after channels move")
    GetChannelList=function() return 4,"Services",false end
    countBefore=#whispers
    SlashCmdList.LockSmithPro("ad")
    eq(#whispers,countBefore,"skip an unjoined Services channel and its custom namesake")
    LockSmithProDB.adChannels=originalChannels
    GetChannelList=nil
    C_ChatInfo.GetChannelInfoFromIdentifier=nil
    GetChannelName=originalGetChannelName

    A:Stop();A:Start();advance(31)
    local tradePartner=units.NPC
    units.NPC=nil;money=0
    event("TRADE_SHOW")
    units.NPC=tradePartner;money=12500
    event("TRADE_MONEY_CHANGED")
    units.NPC=nil;money=0
    event("TRADE_CLOSED")
    LE_GAME_ERR_TRADE_COMPLETE=1234
    outgoingRestricted=true
    countBefore=#whispers
    event("UI_INFO_MESSAGE",LE_GAME_ERR_TRADE_COMPLETE,"Localized trade completion")
    eq(A.Statistics:GetSessionGold(),12500,"tip and full recipient sampled during the open trade")
    advance(3)
    eq(#whispers,countBefore,"blocked automatic thank-you")
    local editBox={}
    function editBox:SetTellTarget(target) self.target=target end
    function editBox:SetChatType(kind) self.kind=kind end
    function editBox:SetText(message) self.message=message end
    ChatFrameUtil.ActivateChat=function(box) box.focused=true end
    ChatFrameUtil.ChooseBoxForSend=function() return nil end
    A.AutoResponse:DraftThankYou()
    ChatFrameUtil.ChooseBoxForSend=function() return editBox end
    SlashCmdList.LockSmithPro("thank")
    eq(editBox.message,nil,"wait for the chat frame to clear the slash command")
    advance(0)
    eq(editBox.target,"Alex Oak","manual draft keeps the full Forever recipient")
    eq(editBox.kind,"WHISPER")
    eq(editBox.message,"Thank you for the 1g 25s tip! <3")
    assert(editBox.focused)
    eq(#whispers,countBefore,"draft waits for the player to send")
    units.NPC=tradePartner;money=750
    outgoingRestricted=false
end

-- The visible timer updates, freezes on Stop, and resets on Start.
A:Stop();A:Start()
SlashCmdList.LockSmithPro("")
eq(A.Statistics:GetSessionGoldPerHour(),0,"rate is defined at zero elapsed time")
A.Statistics:TrackGoldReceived(20000,"Timer Buyer")
advance(120)
local rateText=LockSmithProTabContentjobboard.sessionRateText
local runningRate=flavor == "forever" and "00:02:00" or "00:02:00  |  GPH: 60g"
eq(rateText:GetText(),runningRate)
if flavor == "forever" then eq(LockSmithProTabContentjobboard.gphText:GetText(),"60g") end
A:Stop();advance(60)
eq(rateText:GetText(),runningRate)
eq(A.Statistics:GetSessionGoldPerHour(),600000,"stopped rate stays fixed")
A:Start()
eq(rateText:GetText(),flavor == "forever" and "00:00:00" or "00:00:00  |  GPH: 0c")

if flavor == "forever" then
    LockSmithProTabstats.scripts.OnClick()
    local session=LockSmithProTabContentstats
    eq(session.sessionValues[1]:GetText(),"00:00:00")
    local overviewBody = session.statsScrollChild
    eq(overviewBody:GetAlpha(),0.5,"entering Session starts the page fade")
    A.Statistics:TrackGoldReceived(10000,"Ledger Buyer",{sturdy=2})
    A.Dashboard:UpdateJobBoardStatus()
    eq(session.sessionValues[2].textColor[3],0.39,"new tips highlight immediately")
    eq(session.sessionValues[5].textColor[3],0.39,"new boxes highlight immediately")
    advance(60)
    overviewBody.scripts.OnUpdate(overviewBody)
    session.scripts.OnUpdate(session)
    eq(overviewBody:GetAlpha(),1)
    eq(overviewBody.scripts.OnUpdate,nil)
    eq(session.sessionValues[2].textColor[3],1)
    eq(session.scripts.OnUpdate,nil)
    eq(session.sessionValues[1]:GetText(),"00:01:00","Session clock ticks on the selected tab")
    eq(session.sessionValues[2]:GetText(),"1g")
    eq(session.sessionValues[3]:GetText(),"60g")
    eq(session.boxListLines[1].label:GetText(),"Sturdy Junkbox")
    eq(session.boxListLines[1].skill:GetText(),"175")
    eq(session.boxListLines[1].count:GetText(),"2")
    local oldShowPopup=StaticPopup_Show
    local confirmation
    StaticPopup_Show=function(key) confirmation=key end
    session.resetStatsBtn.scripts.OnClick()
    eq(LockSmithProDB.stats.totalGold > 0,true,"wait for reset confirmation")
    LockSmithProResetStatsBtn.scripts.OnClick()
    eq(confirmation,"LockSmithPro_RESET_STATS","Blizzard settings use the same reset confirmation")
    eq(LockSmithProDB.stats.totalGold > 0,true,"opening the Blizzard dialog does not reset statistics")
    StaticPopupDialogs[confirmation].OnAccept()
    StaticPopup_Show=oldShowPopup
    eq(session.lifetimeValues[1]:GetText(),"0c")
    eq(session.boxListLines[1].label:GetText(),"No boxes recorded yet")

    LockSmithProTabsettings.scripts.OnClick()
    local sections=LockSmithProTabContentsettings.settingsSections
    assert(sections[1].body:IsShown())
    assert(sections[1].indicator:IsShown())
    local requests=sections[1].body
    eq(requests.parent,LockSmithProTabContentsettings,"Requests sits outside the scroll frame")
    eq(LockSmithProIncludeBox.parent,requests,"the match field sits directly in Requests")
    eq(LockSmithProExcludeBox.parent,requests,"the ignore field sits directly in Requests")
    assert(not LockSmithProIncludeBox:IsMultiLine() and not LockSmithProExcludeBox:IsMultiLine())
    sections[2].button.scripts.OnClick()
    eq(sections[1].body:IsShown(),false)
    eq(sections[1].indicator:IsShown(),false)
    assert(sections[2].body:IsShown())
    assert(sections[2].indicator:IsShown())
    local monitorBefore=LockSmithProDB.monitorServices
    local services=LockSmithProDashboardSettingservices
    services:SetChecked(false)
    services.scripts.OnClick(services)
    eq(LockSmithProDB.adChannels.services,false)
    eq(LockSmithProDB.monitorServices,monitorBefore,"advertising and monitoring Services are separate settings")
    sections[3].button.scripts.OnClick()
    LockSmithProDB.adMessage="Updated from Blizzard Settings"
    sections[2].button.scripts.OnClick()
    eq(LockSmithProAdMsgBox:GetText(),LockSmithProDB.adMessage,"refresh controls when returning to a settings group")
    eq(#sections,4,"ad presets use the Advertising section")
    local advertising=LockSmithProTabContentsettings
    eq(LockSmithProAdMsgBox.parent,sections[2].body,"the ad editor sits directly in Advertising")
    eq(LockSmithProLowSkillBox.parent,sections[3].body,"the low-skill editor sits directly in Replies")
    eq(LockSmithProThankYouBox.parent,sections[3].body,"the thank-you editor sits directly in Replies")
    assert(not LockSmithProAdMsgBox:IsMultiLine() and not LockSmithProLowSkillBox:IsMultiLine() and not LockSmithProThankYouBox:IsMultiLine())
    local longAd=string.rep("Lockpicking available. ",12)
    LockSmithProAdMsgBox:SetText(longAd)
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,false)
    eq(LockSmithProDB.adMessage,"Updated from Blizzard Settings","programmatic edits do not rewrite saved text")
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,true)
    eq(LockSmithProDB.adMessage,longAd,"long user edits save in full")

    eq(#advertising.presetRows,1,"new settings start with one preset row")
    for _, field in ipairs({LockSmithProIncludeBox,LockSmithProExcludeBox,LockSmithProAdMsgBox,
        LockSmithProLowSkillBox,LockSmithProThankYouBox,advertising.presetRows[1].name}) do
        field.scripts.OnEditFocusGained(field)
        assert(not field.selectedAll,"focusing an input does not select all its text")
        eq(field.highlightColor,nil,"settings inputs use the native selection color")
    end
    LockSmithProAdMsgBox:SetText("%SPELL_LINK% available at the bank")
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,true)
    services:SetChecked(true)
    services.scripts.OnClick(services)
    advertising.presetRows[1].name:SetText("Bank")
    advertising.presetRows[1].save.scripts.OnClick()
    assert(advertising.presetRows[1].highlight:IsShown())
    LockSmithProAdMsgBox:SetText("A different ad")
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,true)
    eq(advertising.presetRows[1].highlight:IsShown(),false,"an edited ad no longer matches the saved preset")
    services:SetChecked(false)
    services.scripts.OnClick(services)
    advertising.presetRows[1].load.scripts.OnClick()
    eq(LockSmithProAdMsgBox:GetText(),"%SPELL_LINK% available at the bank","loading updates the current editor in place")
    eq(services:GetChecked(),true,"loading updates destination controls in place")
    assert(advertising.presetRows[1].highlight:IsShown())
    services:SetChecked(false)
    services.scripts.OnClick(services)
    eq(advertising.presetRows[1].highlight:IsShown(),false,"destination changes update the active highlight")
    advertising.presetRows[1].load.scripts.OnClick()
    assert(advertising.presetPreview:GetText():find("[Pick Lock]",1,true))
    eq(advertising.presetBudget:GetText(),#"[Pick Lock] available at the bank".." characters")
    local accented=string.char(195,169)
    LockSmithProAdMsgBox:SetText(accented)
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,true)
    eq(advertising.presetBudget:GetText(),"1 character")
    LockSmithProAdMsgBox:SetText(string.rep(accented,128))
    LockSmithProAdMsgBox.scripts.OnTextChanged(LockSmithProAdMsgBox,true)
    eq(advertising.presetBudget:GetText(),"128 characters  ·  Too long to send")
    advertising.presetRows[1].load.scripts.OnClick()
    local heightBefore=sections[2].body:GetHeight()
    local reminder=LockSmithProDashboardSettingadTimerEnabled
    local reminderY=reminder.point[5]
    for i=2,8 do advertising.addPreset.scripts.OnClick() end
    eq(#advertising.presetRows,8)
    assert(sections[2].body:GetHeight()>heightBefore,"the scrollable body grows with the list")
    eq(reminder.parent,sections[2].body,"the ad reminder belongs to Advertising, outside the preset list")
    eq(reminder.point[5],reminderY,"adding presets leaves the reminder in place")
    assert(LockSmithProDB.adPresets[8],"new slots are saved")
    assert(not A.Advertisement:LoadPreset(8),"empty slots cannot be loaded")
    advertising.presetRows[8].name:SetText("Duplicate")
    advertising.presetRows[8].save.scripts.OnClick()
    assert(advertising.presetRows[8].highlight:IsShown())
    eq(advertising.presetRows[1].highlight:IsShown(),false,"only one matching preset is highlighted")
    advertising.presetRows[1].name:SetText("Unsaved rename")
    advertising.presetRows[8].up.scripts.OnClick()
    eq(A.Advertisement:GetPresetSlots()[7],8)
    eq(LockSmithProDB.adPresetOrder[7],8,"store the chosen order")
    assert(advertising.presetRows[8].highlight:IsShown(),"the active preset keeps its highlight when moved")
    eq(advertising.presetRows[1].name:GetText(),"Unsaved rename")
    advertising.addPreset.scripts.OnClick()
    eq(A.Advertisement:GetPresetSlots()[9],9,"append a new preset after reordering")
    eq(LockSmithProDB.adPresets[8].name,"Duplicate","adding does not replace a moved preset")
    advertising.presetRows[8].down.scripts.OnClick()
    eq(A.Advertisement:GetPresetSlots()[8],8)
    sections[1].button.scripts.OnClick()
    sections[2].button.scripts.OnClick()
    eq(advertising.presetRows[8].point[5],-7*29,"returning to Advertising uses the saved row order")

    local popupKey, popupName, popupData
    StaticPopup_Show=function(key, name, _, data) popupKey,popupName,popupData=key,name,data end
    local activeMessage, activeChannels=LockSmithProDB.adMessage,LockSmithProDB.adChannels
    local heightWithAllPresets=sections[2].body:GetHeight()
    advertising.presetRows[8].delete.scripts.OnClick()
    eq(popupName,"Duplicate","the confirmation identifies the saved preset")
    assert(LockSmithProDB.adPresets[8] and advertising.presetRows[8]:IsShown(),"the preset stays until confirmed")
    advertising.presetRows[1].name:SetText("Unsaved name")
    StaticPopupDialogs[popupKey].OnAccept(nil,popupData)
    StaticPopup_Show=oldShowPopup
    eq(LockSmithProDB.adPresets[8],nil,"confirming removes the preset data")
    eq(LockSmithProDB.activeAdPreset,nil,"deleting the active preset clears its reference")
    eq(LockSmithProDB.adMessage,activeMessage,"deleting a preset keeps the current ad")
    eq(LockSmithProDB.adChannels,activeChannels,"deleting a preset keeps the current destinations")
    eq(LockSmithProDB.adPresetOrder[8],9,"deletion preserves the order of the other presets")
    assert(not advertising.presetRows[8]:IsShown() and sections[2].body:GetHeight()<heightWithAllPresets)
    eq(advertising.presetRows[1].name:GetText(),"Unsaved name","deleting preserves other name edits")
    for _, slot in ipairs(A.Advertisement:GetPresetSlots()) do assert(A.Advertisement:DeletePreset(slot)) end
    eq(#A.Advertisement:GetPresetSlots(),0,"the last preset can be deleted")
    advertising.addPreset.scripts.OnClick()
    eq(A.Advertisement:GetPresetSlots()[1],1,"adding to an empty list starts with preset one")
    assert(advertising.presetRows[1]:IsShown())
    eq(advertising.presetRows[1].name:GetText(),"Preset 1","a reused row gets the new preset name")

    A.Dashboard:ClearAllJobs()
    LockSmithProTabjobboard.scripts.OnClick()
    local board=LockSmithProTabContentjobboard
    A.Dashboard:AddJob("Corin Vale","lockpick please",nil,"Services",1)
    advance(31)
    board.inviteBtn.scripts.OnClick()
    eq(board.customerStatus:GetText(),"Invite sent")
    A.Dashboard:AddJob("Mira Ash","lockpick please",nil,"WHISPER",1)
    eq(board.customerText:GetText(),"Corin Vale","pin the active customer over fresh requests")
    units.party1={"Corin","Vale"};groupCount=2
    event("GROUP_ROSTER_UPDATE")
    eq(board.customerStatus:GetText(),"In party")
    board.watchBtn.scripts.OnClick()
    eq(LockSmithProWatch.customer:GetText(),"Corin Vale")
    eq(LockSmithProWatch.queue:GetText(),"1 waiting")
    assert(LockSmithProWatch:IsShown() and not LockSmithProDashboard:IsShown())
    SlashCmdList.LockSmithPro("watch")
    assert(LockSmithProDashboard:IsShown() and not LockSmithProWatch:IsShown())
    units.NPC={"Corin","Vale"};money=500;slot7=nil
    local zone = "Stormwind City"
    GetRealZoneText = function() return zone end
    event("TRADE_SHOW")
    event("TRADE_ACCEPT_UPDATE",1,1)
    event("UI_INFO_MESSAGE",1,ERR_TRADE_COMPLETE)
    eq(LockSmithProDB.stats.locations[zone].gold,500,"attribute the completed trade to the current zone")
    zone = nil
    for _, row in ipairs(frames) do
        if rawget(row, "job") and row.job.sender == "Corin Vale" then
            eq(row.status:GetText(),"Completed","confirmed trade changes the row")
        end
    end
    advance(91)
    for _, row in ipairs(frames) do
        assert(not rawget(row, "job") or row.job.sender ~= "Corin Vale")
    end
    units.party1=nil;groupCount=0

    A:Stop()
    local history=LockSmithProDB.stats.sessionHistory
    eq(history[1].gold,500)
    A.Statistics:EndSession()
    eq(#history,1,"ending a session twice keeps only one record")
    for i=1,22 do
        A:Start()
        A.Statistics:TrackGoldReceived(100*i,"History Buyer")
        advance(60)
        A:Stop()
    end
    eq(#history,20)
    eq(history[1].gold,2200)
    eq(history[20].gold,300)
    LockSmithProTabstats.scripts.OnClick()
    session.historyBtn.scripts.OnClick()
    assert(session.historyChart:IsShown())
    eq(session.historyList.rows[1].elapsed:GetText(),"00:01:00")
    eq(session.historyBody:GetAlpha(),0.5,"History starts with the same fade")
    advance(0.1)
    session.historyBody.scripts.OnUpdate(session.historyBody)
    local alpha = session.historyBody:GetAlpha()
    assert(alpha > 0.5 and alpha < 1)
    session.historyBtn.scripts.OnClick()
    eq(session.historyBody:GetAlpha(),alpha,"clicking the active view does not restart the fade")
    GetCVar = function() return "0" end
    session.overviewBtn.scripts.OnClick()
    eq(overviewBody:GetAlpha(),1,"reduced motion switches pages immediately")
    eq(overviewBody.scripts.OnUpdate,nil)

    A:Start()
    zone = "Stormwind City"
    A.Statistics:TrackGoldReceived(0,"Traveling Buyer",{sturdy=500})
    A.Statistics:TrackGoldReceived(0,"Traveling Buyer",{sturdy=68})
    zone = "Ironforge"
    A.Statistics:TrackGoldReceived(6000,"Traveling Buyer",{sturdy=1})
    A.Statistics:TrackGoldReceived(0,"Another Buyer",{sturdy=1})
    A:Stop()
    eq(session.scripts.OnUpdate,nil,"reduced motion also skips stat highlights")
    GetCVar = nil
    local stats = LockSmithProDB.stats
    eq(stats.locations["Stormwind City"].boxes,568)
    eq(stats.locations["Stormwind City"].jobs,2,"repeat trades in one zone count as one local job")
    eq(stats.locations.Ironforge.jobs,2,"a customer is counted once in each zone")
    eq(stats.biggestTip,6000)
    eq(stats.bestSessionBoxes,570)
    eq(session.locationsPanel.rows[1].zone:GetText(),"Stormwind City")
    eq(session.locationsPanel.rows[1].boxes:GetText(),"568")
    eq(session.locationsPanel.rows[2].average:GetText(),"30s")
    eq(session.recordValues[2]:GetText(),"570")
    eq(session.recordValues[3]:GetText(),"570 / 1000")
    A.Statistics:ResetStats()
    A.Dashboard:UpdateStatsTab()
    eq(next(stats.locations),nil)
    eq(stats.biggestTip,0)
    eq(stats.bestSessionBoxes,0)
    assert(session.locationsPanel.empty:IsShown() and not session.locationsPanel.rows[1]:IsShown())
    GetRealZoneText = nil

    LockSmithProDB.adMessage="%SPELL_LINK% in Services"
    LockSmithProDB.adChannels={services=true}
    A.Advertisement:SavePreset(1,"City")
    LockSmithProDB.adMessage="Other"
    LockSmithProDB.adChannels.services=false
    A.Advertisement:LoadPreset(1)
    eq(LockSmithProDB.adMessage,"%SPELL_LINK% in Services")
    assert(LockSmithProDB.adChannels.services)
    LockSmithProDB.adChannels.services=false
    assert(LockSmithProDB.adPresets[1].channels.services,"loading does not share the preset's channel table")
    local preview, bytes, valid=A.Advertisement:GetPreview()
    eq(bytes,#preview)
    assert(preview:find("Pick Lock",1,true) and valid)
end

-- The minimap button follows the map edge at every size, shape and UI scale.
local button=LockSmithProMinimapButton
local function near(actual,expected,label)
    assert(math.abs(actual-expected)<0.00001,(label or "position")..": "..actual.." ~= "..expected)
end
local function offset() return button.point[4],button.point[5] end
local shape="ROUND"
GetMinimapShape=function() return shape end
A.Minimap:SetButtonPosition(0)
local x,y=offset();near(x,80);near(y,0)
Minimap:SetSize(280,280);Minimap.scripts.OnSizeChanged()
x,y=offset();near(x,150);near(y,0)
Minimap:SetSize(280,180)
for _,angle in ipairs({0,45,90,135,180,225,270,315}) do
    A.Minimap:SetButtonPosition(angle);x,y=offset()
    near((x/150)^2+(y/100)^2,1,"ellipse edge")
end
shape="SQUARE"
for _,angle in ipairs({0,45,90,135,180,225,270,315}) do
    A.Minimap:SetButtonPosition(angle);x,y=offset()
    near(math.max(math.abs(x)/150,math.abs(y)/100),1,"square edge")
end
shape="CORNER-TOPLEFT"
A.Minimap:SetButtonPosition(135);x,y=offset();near((x/150)^2+(y/100)^2,1,"rounded corner")
A.Minimap:SetButtonPosition(315);x,y=offset();near(math.max(math.abs(x)/150,math.abs(y)/100),1,"square corner")
shape="custom-unknown"
A.Minimap:SetButtonPosition(45);x,y=offset();near((x/150)^2+(y/100)^2,1,"unknown shape fallback")
A.Minimap:SetButtonPosition(math.huge);eq(LockSmithProDB.minimapPosition,225)
shape="ROUND"
Minimap.GetCenter=function() return 100,80 end
Minimap.GetEffectiveScale=function() return 1.5 end
GetCursorPosition=function() return 600,120 end
button.scripts.OnDragStart(button);button.scripts.OnUpdate(button)
near(LockSmithProDB.minimapPosition,0,"scaled cursor angle")
x,y=offset();near(x,150);near(y,0)
Minimap.GetCenter=function() return nil,nil end
button.scripts.OnUpdate(button);near(LockSmithProDB.minimapPosition,0,"hidden map preserves angle")
button.scripts.OnDragStop(button);eq(button.scripts.OnUpdate,nil)
button.scripts.OnDragStart(button);button.scripts.OnHide(button);eq(button.scripts.OnUpdate,nil)
Minimap.GetCenter=nil;Minimap.GetEffectiveScale=nil;GetCursorPosition=nil;GetMinimapShape=nil
Minimap:SetSize(140,140)
A.Minimap:SetButtonPosition(90);Minimap:SetSize(220,220);Minimap.scripts.OnSizeChanged()
x,y=offset();near(x,0);near(y,120,"resize keeps saved angle")
io.write("PASS ",flavor,": identity, chat guards, manual ads, minimap geometry, invites, skill fallback, UI pooling, timers, trade events; ",allocations," frames, ",regions," regions\n")
