-- Dashboard.lua
-- Main persistent UI window for LockSmithPro

LockSmithPro = LockSmithPro or {}
LockSmithPro.Dashboard = {}

local mainFrame = nil
local currentTab = "jobboard"
local forever
local watchFrame

-- Default window settings
local DEFAULT_WIDTH = 400
local DEFAULT_HEIGHT = 600
local MIN_WIDTH = 350
local MIN_HEIGHT = 400

-- ================================
-- Helper Functions
-- ================================

local function SaveWindowPosition()
    if not mainFrame then return end

    local point, _, relativePoint, xOfs, yOfs = mainFrame:GetPoint()
    LockSmithProDB.dashboard = LockSmithProDB.dashboard or {}
    LockSmithProDB.dashboard.point = point
    LockSmithProDB.dashboard.relativePoint = relativePoint
    LockSmithProDB.dashboard.x = xOfs
    LockSmithProDB.dashboard.y = yOfs
    LockSmithProDB.dashboard.width = mainFrame:GetWidth()
    LockSmithProDB.dashboard.height = mainFrame:GetHeight()
end

local function LoadWindowPosition()
    if not mainFrame or not LockSmithProDB.dashboard then return end

    local db = LockSmithProDB.dashboard
    if db.point and db.x and db.y then
        mainFrame:ClearAllPoints()
        mainFrame:SetPoint(db.point, UIParent, db.relativePoint or db.point, db.x, db.y)
    end

    if db.width and db.height then
        mainFrame:SetSize(math.max(forever and 400 or MIN_WIDTH, db.width), math.max(forever and 420 or MIN_HEIGHT, db.height))
    end
end

-- ================================
-- Tab System
-- ================================

local tabs = {}

local function SetTabSelected(button, selected)
    if button.selectedTexture then
        if selected then button.selectedTexture:Show() else button.selectedTexture:Hide() end
    elseif selected then
        PanelTemplates_SelectTab(button)
    else
        PanelTemplates_DeselectTab(button)
    end
end

local function SwitchTab(tabName, forceRefresh)
    if currentTab == tabName and not forceRefresh then return end

    currentTab = tabName

    -- Hide all tab content
    for name, data in pairs(tabs) do
        if data.content then
            data.content:Hide()
        end
        if data.button then
            -- Unhighlight button
            SetTabSelected(data.button, false)
        end
    end

    -- Show selected tab content
    if tabs[tabName] and tabs[tabName].content then
        tabs[tabName].content:Show()
    end

    -- Highlight selected button
    if tabs[tabName] and tabs[tabName].button then
        SetTabSelected(tabs[tabName].button, true)
    end

    -- Call tab-specific update function if exists
    if tabs[tabName] and tabs[tabName].onShow then
        tabs[tabName].onShow()
    end
end

local tabButtons = {} -- Track buttons for positioning
local numTabs = 3

-- Function to update tab button widths based on container width
local function UpdateTabButtonWidths(containerWidth)
    if not containerWidth or containerWidth <= 0 then return end

    -- Calculate available width: container width - left margin (10) - right margin (10 + scroll bar ~17) - gaps between buttons (4px * 2)
    -- We need to account for the scroll bar on the right side
    local availableWidth = containerWidth - 15 - 30 - (4 * (numTabs - 1))
    local buttonWidth = math.floor(availableWidth / numTabs)

    -- Update each button's width
    for _, button in ipairs(tabButtons) do
        if button.selectedTexture then
            button:SetWidth(buttonWidth)
        end
    end
end

local function CreateTabButton(parent, tabName, displayName, index)
    local native = forever and PanelTemplates_TabResize and PanelTemplates_SelectTab and PanelTemplates_DeselectTab
    local button = CreateFrame("Button", "LockSmithProTab" .. tabName, parent, native and "PanelTopTabButtonTemplate" or nil)
    button:SetHeight(30)
    button:SetWidth(120) -- Initial width, will be updated

    -- Position buttons horizontally
    if index == 1 then
        button:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", native and 43 or 10, -2)
    else
        button:SetPoint("LEFT", tabButtons[index - 1], "RIGHT", 4, 0)
    end

    tabButtons[index] = button
    button:SetScript("OnClick", function()
        SwitchTab(tabName)
    end)

    if native then
        button:SetText(displayName)
        PanelTemplates_TabResize(button, 12, nil, 70)
        return button
    end

    -- Background (unselected state)
    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints()
    button.bg:SetColorTexture(0.2, 0.1, 0.1, 0.8) -- Dark reddish brown

    -- Selected state
    button.selectedTexture = button:CreateTexture(nil, "BACKGROUND")
    button.selectedTexture:SetAllPoints()
    button.selectedTexture:SetColorTexture(0.6, 0.2, 0.2, 1.0) -- Rogue red
    button.selectedTexture:SetDrawLayer("BACKGROUND", 1)
    button.selectedTexture:Hide()

    -- Hover state
    button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
    button.highlight:SetAllPoints()
    button.highlight:SetColorTexture(0.4, 0.15, 0.15, 0.5)

    -- Text
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    button.text:SetPoint("CENTER")
    button.text:SetText(displayName)

    return button
end

local function CreateTabContent(parent, tabName)
    local content = CreateFrame("Frame", "LockSmithProTabContent" .. tabName, parent)
    content:SetAllPoints(parent)
    content:Hide()

    return content
end

-- ================================
-- Main Frame Creation
-- ================================

local function CreateDashboardFrame()
    if mainFrame then return mainFrame end

    -- Main frame
    forever = LockSmithPro.Compat:IsForever()
    mainFrame = CreateFrame("Frame", "LockSmithProDashboard", UIParent, forever and "PortraitFrameTemplate" or "BackdropTemplate")
    mainFrame:SetSize(forever and 500 or DEFAULT_WIDTH, forever and 501 or DEFAULT_HEIGHT)
    mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    mainFrame:SetFrameStrata(forever and "DIALOG" or "MEDIUM")
    mainFrame:SetFrameLevel(10)
    mainFrame:EnableMouse(true)
    mainFrame:SetMovable(true)
    mainFrame:SetResizable(true)
    mainFrame:SetClampedToScreen(true)

    local titleBar
    if forever then
        titleBar = mainFrame.TitleContainer
        mainFrame:SetTitle("LockSmithPro")
        mainFrame:SetPortraitToAsset("Interface\\Icons\\INV_Misc_Key_03")
        mainFrame.CloseButton:SetScript("OnClick", function() LockSmithPro.Dashboard:Hide() end)
        table.insert(UISpecialFrames, "LockSmithProDashboard")
    else
        mainFrame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true,
            tileSize = 32,
            edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 }
        })
        mainFrame:SetBackdropColor(0.1, 0.05, 0.05, 0.95) -- Dark reddish
        mainFrame:SetBackdropBorderColor(0.6, 0.2, 0.2, 1) -- Rogue red border

        -- Title bar
        titleBar = CreateFrame("Frame", nil, mainFrame)
        titleBar:SetHeight(30)
        titleBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 12, -12)
        titleBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -12, -12)

        -- Title background
        local titleBg = titleBar:CreateTexture(nil, "BACKGROUND")
        titleBg:SetAllPoints()
        titleBg:SetColorTexture(0.3, 0.1, 0.1, 0.9)

        -- Title text
        local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("LEFT", titleBar, "LEFT", 10, 0)
        title:SetText("|cff990000LockSmithPro Dashboard|r")

        -- Close button
        local closeBtn = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
        closeBtn:SetPoint("RIGHT", titleBar, "RIGHT", -5, 0)
        closeBtn:SetSize(20, 20)
        closeBtn:SetScript("OnClick", function()
            LockSmithPro.Dashboard:Hide()
        end)
    end

    -- Make draggable via title bar
    titleBar:EnableMouse(true)
    titleBar:SetScript("OnMouseDown", function()
        mainFrame:StartMoving()
    end)
    titleBar:SetScript("OnMouseUp", function()
        mainFrame:StopMovingOrSizing()
        SaveWindowPosition()
    end)

    -- Resize grip (bottom-right corner)
    local resizeGrip = CreateFrame("Button", nil, mainFrame)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -2, 2)
    resizeGrip:EnableMouse(true)

    local resizeTexture = resizeGrip:CreateTexture(nil, "OVERLAY")
    resizeTexture:SetAllPoints()
    resizeTexture:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")

    resizeGrip:SetScript("OnMouseDown", function()
        mainFrame:StartSizing("BOTTOMRIGHT")
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        mainFrame:StopMovingOrSizing()
        SaveWindowPosition()
    end)

    -- Min/max size constraints (TBC compatibility)
    if mainFrame.SetResizeBounds then
        mainFrame:SetResizeBounds(forever and 400 or MIN_WIDTH, forever and 420 or MIN_HEIGHT, 800, 1000)
    elseif mainFrame.SetMinResize then
        mainFrame:SetMinResize(MIN_WIDTH, MIN_HEIGHT)
        mainFrame:SetMaxResize(800, 1000)
    end

    -- Tab container (holds all tab content)
    local tabContainer = CreateFrame("Frame", "LockSmithProTabContainer", mainFrame)
    tabContainer:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 12, forever and -65 or -82)
    tabContainer:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -15, forever and 12 or 15)
    mainFrame.tabContainer = tabContainer

    -- Handle window resize
    mainFrame:SetScript("OnSizeChanged", function(_, width, height)
        SaveWindowPosition()
        LockSmithPro.Dashboard:OnWindowResize(width, height)
    end)

    -- Create tabs
    tabs.jobboard = {
        button = CreateTabButton(tabContainer, "jobboard", forever and "Jobs" or "Job Board", 1),
        content = CreateTabContent(tabContainer, "jobboard")
    }

    tabs.stats = {
        button = CreateTabButton(tabContainer, "stats", forever and "Session" or "Stats", 2),
        content = CreateTabContent(tabContainer, "stats")
    }

    tabs.settings = {
        button = CreateTabButton(tabContainer, "settings", "Settings", 3),
        content = CreateTabContent(tabContainer, "settings")
    }

    -- Initialize tab contents (will be filled by other modules)
    LockSmithPro.Dashboard:InitializeJobBoard(tabs.jobboard.content)
    LockSmithPro.Dashboard:InitializeStats(tabs.stats.content)
    LockSmithPro.Dashboard:InitializeSettings(tabs.settings.content)

    -- Load saved position/size
    LoadWindowPosition()

    -- Set initial tab button widths
    UpdateTabButtonWidths(mainFrame:GetWidth())

    -- Default to Job Board tab (force refresh to ensure it shows)
    SwitchTab("jobboard", true)

    mainFrame:Hide() -- Start hidden

    return mainFrame
end

-- ================================
-- Public API
-- ================================

function LockSmithPro.Dashboard:Initialize()
    CreateDashboardFrame()
end

function LockSmithPro.Dashboard:Show()
    if not mainFrame then
        CreateDashboardFrame()
    end
    if watchFrame then watchFrame:Hide() end
    mainFrame:Show()
end

function LockSmithPro.Dashboard:Hide()
    if watchFrame then watchFrame:Hide() end
    if mainFrame then
        mainFrame:Hide()
    end
end

function LockSmithPro.Dashboard:Toggle()
    if not mainFrame then
        CreateDashboardFrame()
    end

    if self:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

function LockSmithPro.Dashboard:IsShown()
    return (mainFrame and mainFrame:IsShown()) or (watchFrame and watchFrame:IsShown())
end

-- Handle window resize for responsive layout
function LockSmithPro.Dashboard:OnWindowResize(width, height)
    if not mainFrame then return end

    -- Update tab button widths to fill the row
    UpdateTabButtonWidths(width)

    -- Rebuild job list to adjust card widths
    if currentTab == "jobboard" then
        -- Update scroll frame content width
        if tabs.jobboard and tabs.jobboard.jobScrollFrame and tabs.jobboard.jobContentFrame then
            tabs.jobboard.jobContentFrame:SetWidth(tabs.jobboard.jobScrollFrame:GetWidth())
        end
        LockSmithPro.Dashboard:RebuildJobList()
    end

    -- Update stats tab layout
    if currentTab == "stats" and tabs.stats and tabs.stats.content then
        LockSmithPro.Dashboard:UpdateStatsLayout(width, height)
    end
end

-- ================================
-- Job Board Tab
-- ================================

local jobList = {} -- Active job requests
local jobFrames = {} -- UI frames for each job
local jobScrollFrame = nil
local jobContentFrame = nil
local selectedJob
local selectedCustomer
local pinnedJob

local function JobStatus(job)
    if job.completedAt then return "Completed" end
    if job.inParty then return "In party" end
    if job.invitedAt then return "Invite sent" end
    return "Waiting"
end

local function PickPinnedJob()
    if pinnedJob and (pinnedJob.inParty or pinnedJob.invitedAt) and not pinnedJob.completedAt then return end
    pinnedJob = nil
    for _, job in ipairs(jobList) do
        if not job.completedAt and (job.inParty or job.invitedAt) then
            pinnedJob = job
            return
        end
    end
end

local function CoinText(copper)
    local formatCoin = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    return formatCoin and formatCoin(copper, 12) or LockSmithPro.Utils:FormatGold(copper)
end

local function UpdateSessionRate(content)
    local stats = LockSmithPro.Statistics
    local elapsed = stats:GetSessionElapsed()
    if forever then
        content.sessionRateText:SetText(stats:GetSessionTimeText(elapsed))
        content.gphText:SetText(CoinText(stats:GetSessionGoldPerHour(elapsed)))
        return
    end
    content.sessionRateText:SetText(stats:GetSessionTimeText(elapsed)
        .. "  |  GPH: " .. LockSmithPro.Utils:FormatGold(stats:GetSessionGoldPerHour(elapsed)))
end

local function ApplyForeverPageBackground(content)
    if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Profession-Background-Template2")) then return end
    content:SetClipsChildren(true)
    local background = content:CreateTexture(nil, "BACKGROUND")
    background:SetAtlas("Profession-Background-Template2", true)
    background:SetPoint("TOPLEFT", content, "TOPLEFT", -8, 4)
    local shade = content:CreateTexture(nil, "BACKGROUND", nil, 1)
    shade:SetAllPoints()
    shade:SetColorTexture(0.035, 0.027, 0.02, 0.47)
end

local function UpdateJobBoardClock(content)
    if forever and LockSmithPro.Dashboard:IsShown() then LockSmithPro.Dashboard:ExpireJobStates() end
    if watchFrame and watchFrame:IsShown() then LockSmithPro.Dashboard:UpdateWatch() end
    if not mainFrame:IsShown() then return end
    if forever and currentTab == "stats" then
        LockSmithPro.Dashboard:UpdateSessionValues(true)
        return
    end
    if currentTab ~= "jobboard" then return end
    LockSmithPro.Dashboard:UpdateAdButton()
    if LockSmithPro:IsRunning() then UpdateSessionRate(content) end
    if forever then
        local now = GetTime()
        for _, row in ipairs(jobFrames) do
            if not row.job then break end
            row:UpdateAge(now)
        end
    end
end

local function JobText(parent, font, leftPoint, left, rightPoint, right)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("LEFT", parent, leftPoint, left, 0)
    label:SetPoint("RIGHT", parent, rightPoint, right, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    return label
end

local function JobColumns(parent, font, rightInset)
    local centerOffset = rightInset / 2
    return JobText(parent, font, "LEFT", 10, "CENTER", -67 - centerOffset),
        JobText(parent, font, "CENTER", -58 - centerOffset, "RIGHT", -114 - rightInset),
        JobText(parent, font, "RIGHT", -105 - rightInset, "RIGHT", -44 - rightInset),
        JobText(parent, font, "RIGHT", -37 - rightInset, "RIGHT", -8 - rightInset)
end

local function MakeRule(parent, height, r, g, b, alpha)
    local texture = parent:CreateTexture(nil, "BACKGROUND")
    texture:SetHeight(height)
    texture:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 1, 0)
    texture:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -1, 0)
    texture:SetColorTexture(r, g, b, alpha)
end

local function PaintLedgerBand(band)
    local background = band:CreateTexture(nil, "BACKGROUND", nil, -1)
    background:SetAllPoints()
    background:SetColorTexture(0.28, 0.19, 0.10, 0.64)
    MakeRule(band, 1, 0.56, 0.37, 0.17, 0.8)
end

local function MakePanelButton(parent, label, width, callback)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 23)
    button:SetText(label)
    button:SetScript("OnClick", callback)
    return button
end

local function UpdateJobSelection(content)
    for _, row in ipairs(jobFrames) do
        row.selection:SetShown(row.job ~= nil and row.job == selectedJob)
    end
    if selectedJob then
        content.customerText:SetText(selectedJob.sender)
        content.requestText:SetText(selectedJob.message)
        content.customerStatus:SetText(JobStatus(selectedJob))
    else
        content.customerText:SetText("No requests yet")
        content.requestText:SetText(LockSmithPro:IsRunning() and "Matching chat requests will appear here." or "Start monitoring to find requests.")
        content.customerStatus:SetText("")
    end
    for _, button in ipairs({content.inviteBtn, content.whisperBtn, content.ignoreBtn, content.dismissBtn}) do
        button:SetEnabled(selectedJob ~= nil)
    end
    content.inviteBtn:SetEnabled(selectedJob ~= nil and not selectedJob.completedAt and not selectedJob.inParty)
end

local ROW_HEIGHT = 29
local function ReduceUIMotion()
    if GetCVarBool and not GetCVarBool("CameraKeepCharacterCentered") and GetCVarBool("CameraReduceUnexpectedMovement") then
        return true
    end
    local setting = GetCVar and GetCVar("ShakeStrengthUI")
    local shake = tonumber(setting)
    return shake and shake < 1
end

local function HighlightTips(content)
    local started = GetTime()
    content:SetScript("OnUpdate", function(self)
        local level = math.max(0, 1 - (GetTime() - started) / 0.7)
        self.goldText:SetTextColor(1, 1 - level * 0.19, 1 - level * 0.54)
        if level == 0 then self:SetScript("OnUpdate", nil) end
    end)
end

local function CreateJobRow(index, content)
    local row = CreateFrame("Button", nil, jobContentFrame)
    row:SetHeight(ROW_HEIGHT)
    row.index = index
    row:SetPoint("TOPLEFT", jobContentFrame, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
    row:SetPoint("TOPRIGHT", jobContentFrame, "TOPRIGHT", 0, -(index - 1) * ROW_HEIGHT)
    local stripe = row:CreateTexture(nil, "BACKGROUND", nil, -1)
    stripe:SetAllPoints()
    stripe:SetColorTexture(0.25, 0.18, 0.11, index % 2 == 0 and 0.18 or 0.06)
    MakeRule(row, 1, 0.5, 0.36, 0.23, 0.20)
    row.selection = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.selection:SetAllPoints()
    row.selection:SetColorTexture(0.42, 0.17, 0.18, 0.55)
    local newHighlight = row:CreateTexture(nil, "BACKGROUND", nil, 2)
    newHighlight:SetAllPoints()
    newHighlight:SetColorTexture(0.7, 0.49, 0.15)
    newHighlight:SetAlpha(0)
    row.newHighlight = newHighlight

    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("auctionhouse-ui-row-highlight") then
        hover:SetAtlas("auctionhouse-ui-row-highlight")
    else
        hover:SetColorTexture(0.7, 0.49, 0.15, 0.18)
    end
    row.customer, row.request, row.source, row.age = JobColumns(row, "GameFontHighlightSmall", 0)
    row.customer:SetTextColor(1, 0.84, 0.51)
    row.age:SetTextColor(0.68, 0.64, 0.57)
    row.status = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.status:SetPoint("TOPLEFT", row.customer, "BOTTOMLEFT", 0, 0)
    row.status:SetTextColor(0.68, 0.82, 0.64)
    function row:UpdateAge(now)
        local seconds = math.max(0, math.floor(now - self.job.timestamp))
        self.age:SetText(seconds < 60 and (seconds .. "s") or (math.floor(seconds / 60) .. "m"))
    end
    row:SetScript("OnClick", function(self)
        selectedJob = self.job
        selectedCustomer = selectedJob and LockSmithPro.Compat:NameKey(selectedJob.sender)
        UpdateJobSelection(content)
    end)
    row:SetScript("OnEnter", function(self)
        if not self.job then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.job.sender)
        GameTooltip:AddLine(self.job.message, 1, 1, 1, true)
        if self.job.boxData then
            GameTooltip:AddLine(self.job.boxData.name .. "  •  Requires " .. self.job.requiredSkill, 0.9, 0.75, 0.45)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function FadeNewJob(row)
    local remaining = 0.7 - (GetTime() - row.job.timestamp)
    row.newHighlight:SetAlpha(math.max(0, remaining) * 0.32)
    if remaining <= 0 then row:SetScript("OnUpdate", nil) end
end

local function RebuildForeverJobs(content)
    selectedJob = nil
    local now = GetTime()
    local reducedMotion = ReduceUIMotion()
    PickPinnedJob()
    local ordered = {}
    if pinnedJob then ordered[1] = pinnedJob end
    for _, job in ipairs(jobList) do
        if job ~= pinnedJob then ordered[#ordered + 1] = job end
    end

    for i, job in ipairs(ordered) do
        local row = jobFrames[i] or CreateJobRow(i, content)
        jobFrames[i] = row
        if row.job ~= job or row.revision ~= job.revision then
            row.job = job
            row.revision = job.revision
            row.customer:SetText(job.sender)
            row.request:SetText(job.boxData and job.boxData.name or job.message)
            local source = job.channelName or "Unknown"
            row.source:SetText(source == "WHISPER" and "Whisper" or source:gsub(" %- .*$", ""))
            if source == "WHISPER" then
                row.source:SetTextColor(0.86, 0.66, 0.86)
            elseif source == "Services" then
                row.source:SetTextColor(0.65, 0.84, 0.72)
            else
                row.source:SetTextColor(0.83, 0.77, 0.66)
            end
            if not reducedMotion and now - job.timestamp < 0.7 then
                FadeNewJob(row)
                row:SetScript("OnUpdate", FadeNewJob)
            else
                row.newHighlight:SetAlpha(0)
                row:SetScript("OnUpdate", nil)
            end
        end
        local status = JobStatus(job)
        row.status:SetText(status == "Waiting" and "" or status)
        local customerOffset = status == "Waiting" and 0 or 5
        row.customer:SetPoint("LEFT", row, "LEFT", 10, customerOffset)
        row.customer:SetPoint("RIGHT", row, "CENTER", -67, customerOffset)
        if selectedCustomer and selectedCustomer == LockSmithPro.Compat:NameKey(job.sender) then selectedJob = job end
        row:UpdateAge(now)
        row:Show()
    end
    for i = #jobList + 1, #jobFrames do
        local row = jobFrames[i]
        row:Hide()
        row.job = nil
        row:SetScript("OnUpdate", nil)
    end
    if not selectedJob then
        selectedCustomer = nil
        selectedJob = ordered[1]
    end
    jobContentFrame:SetHeight(math.max(1, #jobList * ROW_HEIGHT))
    UpdateJobSelection(content)
    if watchFrame then LockSmithPro.Dashboard:UpdateWatch() end
end

local function InviteCustomer(sender)
    if not LockSmithPro.Utils:InvitePlayer(sender) then
        print("|cffff0000LockSmithPro:|r Invite unavailable (cooldown, group status, or client restriction)")
    end
end

local function IgnoreCustomer(sender)
    LockSmithPro.ChatMonitor:AddToSessionIgnore(sender)
    LockSmithPro.Dashboard:RemoveJobsBySender(sender)
end

function LockSmithPro.Dashboard:UpdateWatch()
    if not watchFrame then return end
    local waiting = 0
    for _, job in ipairs(jobList) do
        if JobStatus(job) == "Waiting" then waiting = waiting + 1 end
    end
    local job = pinnedJob or selectedJob
    if job then
        watchFrame.customer:SetText(job.sender)
        watchFrame.status:SetText(JobStatus(job))
    else
        watchFrame.customer:SetText("No active customer")
        watchFrame.status:SetText("")
    end
    watchFrame.queue:SetText(waiting .. " waiting")
    watchFrame.rate:SetText("GPH  " .. CoinText(LockSmithPro.Statistics:GetSessionGoldPerHour()))
end

function LockSmithPro.Dashboard:ToggleWatch()
    if not watchFrame then return end
    if watchFrame:IsShown() then
        self:Show()
    else
        mainFrame:Hide()
        self:ExpireJobStates()
        self:UpdateWatch()
        watchFrame:Show()
    end
end

local function InitializeWatch()
    watchFrame = CreateFrame("Frame", "LockSmithProWatch", UIParent, "PortraitFrameTemplate")
    watchFrame:SetSize(354, 126)
    watchFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 2, -2)
    watchFrame:SetFrameStrata("DIALOG")
    watchFrame:SetClampedToScreen(true)
    watchFrame:SetMovable(true)
    watchFrame:SetTitle("LockSmithPro · Watch")
    watchFrame:SetPortraitToAsset("Interface\\Icons\\INV_Misc_Key_03")
    local title = watchFrame.TitleContainer
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart", function() watchFrame:StartMoving() end)
    title:SetScript("OnDragStop", function() watchFrame:StopMovingOrSizing() end)
    table.insert(UISpecialFrames, "LockSmithProWatch")

    local body = CreateFrame("Frame", nil, watchFrame, "InsetFrameTemplate")
    body:SetPoint("TOPLEFT", watchFrame, "TOPLEFT", 11, -31)
    body:SetPoint("BOTTOMRIGHT", watchFrame, "BOTTOMRIGHT", -11, 9)
    watchFrame.customer = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    watchFrame.customer:SetPoint("TOPLEFT", body, "TOPLEFT", 53, -12)
    watchFrame.customer:SetPoint("TOPRIGHT", body, "TOPRIGHT", -129, -12)
    watchFrame.customer:SetJustifyH("LEFT")
    watchFrame.customer:SetWordWrap(false)
    watchFrame.status = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    watchFrame.status:SetPoint("TOPLEFT", watchFrame.customer, "BOTTOMLEFT", 0, -4)
    watchFrame.queue = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    watchFrame.queue:SetPoint("TOPRIGHT", body, "TOPRIGHT", -11, -12)
    watchFrame.rate = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    watchFrame.rate:SetPoint("TOPRIGHT", watchFrame.queue, "BOTTOMRIGHT", 0, -4)
    local back = MakePanelButton(body, "Open Jobs", 88, function()
        SwitchTab("jobboard")
        LockSmithPro.Dashboard:Show()
    end)
    back:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 10, 8)
    local send = MakePanelButton(body, "Send Ad", 85, function() LockSmithPro.Advertisement:SendAdvertisement() end)
    send:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -10, 8)
    watchFrame:Hide()
end

local function InitializeForeverJobs(content)
    ApplyForeverPageBackground(content)
    InitializeWatch()

    local toolbar = CreateFrame("Frame", nil, content)
    toolbar:SetPoint("TOPLEFT", content, "TOPLEFT", 6, -4)
    toolbar:SetPoint("TOPRIGHT", content, "TOPRIGHT", -6, -4)
    toolbar:SetHeight(34)
    content.statusText = toolbar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    content.statusText:SetPoint("LEFT", toolbar, "LEFT", 5, 0)
    content.skillText = toolbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    content.skillText:SetPoint("LEFT", content.statusText, "RIGHT", 12, 0)
    content.startStopBtn = MakePanelButton(toolbar, "Start", 57, function() LockSmithPro:Toggle() end)
    content.startStopBtn:SetPoint("RIGHT", toolbar, "RIGHT", -3, 0)
    local yell = MakePanelButton(toolbar, "Yell", 49, function() LockSmithPro.Advertisement:SendYellAdvertisement() end)
    yell:SetPoint("RIGHT", content.startStopBtn, "LEFT", -5, 0)
    content.sendAdBtn = MakePanelButton(toolbar, "Send Ad", 94, function() LockSmithPro.Advertisement:SendAdvertisement() end)
    content.sendAdBtn:SetPoint("RIGHT", yell, "LEFT", -5, 0)
    content.watchBtn = MakePanelButton(toolbar, "Watch", 59, function() LockSmithPro.Dashboard:ToggleWatch() end)
    content.watchBtn:SetPoint("RIGHT", content.sendAdBtn, "LEFT", -5, 0)
    content.skillText:SetPoint("RIGHT", content.watchBtn, "LEFT", -5, 0)
    content.skillText:SetJustifyH("LEFT")
    content.skillText:SetWordWrap(false)

    local footer = CreateFrame("Frame", nil, content, "InsetFrameTemplate")
    footer:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 5, 4)
    footer:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -4, 4)
    footer:SetHeight(48)
    local function Metric(label, point, x)
        local heading = footer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        heading:SetPoint(point, footer, point, x, 11)
        heading:SetText(label)
        local value = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        value:SetPoint("TOP", heading, "BOTTOM", 0, -5)
        return value
    end
    content.sessionRateText = Metric("Elapsed", "LEFT", 20)
    content.goldText = Metric("Tips earned", "CENTER", 0)
    content.gphText = Metric("Gold / hour", "RIGHT", -23)

    local details = CreateFrame("Frame", nil, content, "InsetFrameTemplate")
    details:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, 5)
    details:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 5)
    details:SetHeight(111)
    content.customerText = details:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    content.customerText:SetPoint("TOPLEFT", details, "TOPLEFT", 12, -11)
    content.customerStatus = details:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    content.customerStatus:SetPoint("TOPRIGHT", details, "TOPRIGHT", -12, -12)
    content.customerText:SetPoint("RIGHT", content.customerStatus, "LEFT", -9, 0)
    content.customerText:SetJustifyH("LEFT")
    content.customerText:SetWordWrap(false)
    local message = details:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    message:SetPoint("TOPLEFT", content.customerText, "BOTTOMLEFT", 0, -7)
    message:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -12, 37)
    message:SetJustifyH("LEFT")
    message:SetJustifyV("TOP")
    message:SetWordWrap(true)
    content.requestText = message

    content.inviteBtn = MakePanelButton(details, "Invite", 76, function()
        if selectedJob then InviteCustomer(selectedJob.sender) end
    end)
    content.inviteBtn:SetPoint("BOTTOMLEFT", details, "BOTTOMLEFT", 11, 8)
    content.whisperBtn = MakePanelButton(details, "Whisper", 76, function()
        if selectedJob then LockSmithPro.Compat:OpenWhisper(selectedJob.sender) end
    end)
    content.whisperBtn:SetPoint("LEFT", content.inviteBtn, "RIGHT", 5, 0)
    content.ignoreBtn = MakePanelButton(details, "Ignore", 66, function()
        if selectedJob then IgnoreCustomer(selectedJob.sender) end
    end)
    content.ignoreBtn:SetPoint("LEFT", content.whisperBtn, "RIGHT", 5, 0)
    content.dismissBtn = MakePanelButton(details, "Dismiss", 72, function()
        if selectedJob then LockSmithPro.Dashboard:RemoveJobsBySender(selectedJob.sender) end
    end)
    content.dismissBtn:SetPoint("BOTTOMRIGHT", details, "BOTTOMRIGHT", -11, 8)

    local list = CreateFrame("Frame", nil, content, "InsetFrameTemplate")
    list:SetPoint("TOPLEFT", toolbar, "BOTTOMLEFT", -1, -4)
    list:SetPoint("TOPRIGHT", toolbar, "BOTTOMRIGHT", 2, -4)
    list:SetPoint("BOTTOM", details, "TOP", 0, 6)
    local header = CreateFrame("Frame", nil, list)
    header:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", list, "TOPRIGHT", -4, -4)
    header:SetHeight(24)
    PaintLedgerBand(header)
    local customer, request, source, age = JobColumns(header, "GameFontNormalSmall", 18)
    customer:SetText("Customer")
    request:SetText("Request")
    source:SetText("Source")
    age:SetText("Age")

    jobScrollFrame = CreateFrame("ScrollFrame", "LockSmithProJobScrollFrame", list, "UIPanelScrollFrameTemplate")
    jobScrollFrame:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -1)
    jobScrollFrame:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -22, 4)
    jobContentFrame = CreateFrame("Frame", nil, jobScrollFrame)
    jobContentFrame:SetSize(jobScrollFrame:GetWidth(), 1)
    jobScrollFrame:SetScrollChild(jobContentFrame)
    tabs.jobboard.jobScrollFrame = jobScrollFrame
    tabs.jobboard.jobContentFrame = jobContentFrame

    footer:HookScript("OnShow", function() UpdateJobBoardClock(content) end)
    tabs.jobboard.adTicker = C_Timer.NewTicker(1, function() UpdateJobBoardClock(content) end)
    LockSmithPro.Dashboard:UpdateJobBoardStatus()
    LockSmithPro.Dashboard:RebuildJobList()
end

function LockSmithPro.Dashboard:InitializeJobBoard(content)
    if forever then return InitializeForeverJobs(content) end
    -- Status bar at top
    local statusBar = CreateFrame("Frame", nil, content, "BackdropTemplate")
    statusBar:SetHeight(40)
    statusBar:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -5)
    statusBar:SetPoint("TOPRIGHT", content, "TOPRIGHT", -5, -5)
    statusBar:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    statusBar:SetBackdropColor(0.15, 0.05, 0.05, 1)
    statusBar:SetBackdropBorderColor(0.4, 0.15, 0.15, 1)

    -- Status text
    local statusText = statusBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    statusText:SetPoint("LEFT", statusBar, "LEFT", 10, 0)
    statusText:SetText("|cffff0000Stopped|r")
    content.statusText = statusText

    -- Start/Stop button
    local startStopBtn = CreateFrame("Button", nil, statusBar, "GameMenuButtonTemplate")
    startStopBtn:SetSize(80, 25)
    startStopBtn:SetPoint("RIGHT", statusBar, "RIGHT", -10, 0)
    startStopBtn:SetText("Start")
    startStopBtn:SetScript("OnClick", function()
        LockSmithPro:Toggle()
        LockSmithPro.Dashboard:UpdateJobBoardStatus()
    end)
    content.startStopBtn = startStopBtn

    local skillText = statusBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    skillText:SetPoint("LEFT", statusText, "RIGHT", 8, 0)
    skillText:SetPoint("RIGHT", startStopBtn, "LEFT", -8, 0)
    skillText:SetWordWrap(false)
    content.skillText = skillText

    -- Scrollable job list
    jobScrollFrame = CreateFrame("ScrollFrame", "LockSmithProJobScrollFrame", content, "UIPanelScrollFrameTemplate")
    jobScrollFrame:SetPoint("TOPLEFT", statusBar, "BOTTOMLEFT", 0, -10)
    jobScrollFrame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -30, 150)

    jobContentFrame = CreateFrame("Frame", nil, jobScrollFrame)
    jobContentFrame:SetSize(jobScrollFrame:GetWidth(), 1) -- Height will grow dynamically
    jobScrollFrame:SetScrollChild(jobContentFrame)

    -- Store references for resize handling
    tabs.jobboard.jobScrollFrame = jobScrollFrame
    tabs.jobboard.jobContentFrame = jobContentFrame

    -- Session stats footer
    local statsFooter = CreateFrame("Frame", nil, content, "BackdropTemplate")
    statsFooter:SetHeight(80)
    statsFooter:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 5, 65)
    statsFooter:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -5, 65)
    statsFooter:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    statsFooter:SetBackdropColor(0.15, 0.05, 0.05, 1)
    statsFooter:SetBackdropBorderColor(0.4, 0.15, 0.15, 1)

    local statsTitle = statsFooter:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statsTitle:SetPoint("TOP", statsFooter, "TOP", 0, -5)
    statsTitle:SetText("|cffffcc00SESSION STATS|r")

    local function CreateStat(leftAnchor, rightAnchor, y)
        local stat = statsFooter:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        stat:SetPoint("TOPLEFT", statsFooter, leftAnchor, 10, y)
        stat:SetPoint("TOPRIGHT", statsFooter, rightAnchor, -10, y)
        stat:SetWordWrap(false)
        return stat
    end
    content.goldText = CreateStat("TOPLEFT", "TOP", -20)
    content.jobsText = CreateStat("TOP", "TOPRIGHT", -20)
    content.avgText = CreateStat("TOPLEFT", "TOP", -38)
    content.boxesText = CreateStat("TOP", "TOPRIGHT", -38)

    local sessionRateText = statsFooter:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    sessionRateText:SetPoint("BOTTOM", statsFooter, "BOTTOM", 0, 10)
    content.sessionRateText = sessionRateText

    statsFooter:HookScript("OnShow", function()
        UpdateSessionRate(content)
        LockSmithPro.Dashboard:UpdateAdButton()
    end)

    -- Ad buttons
    local adButtonFrame = CreateFrame("Frame", nil, content)
    adButtonFrame:SetHeight(55)
    adButtonFrame:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 5, 5)
    adButtonFrame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -5, 5)

    -- Send Ad button (with countdown) - use anchors for responsive sizing
    local sendAdBtn = CreateFrame("Button", nil, adButtonFrame, "GameMenuButtonTemplate")
    sendAdBtn:SetHeight(30)
    sendAdBtn:SetPoint("LEFT", adButtonFrame, "LEFT", 5, 0)
    sendAdBtn:SetPoint("RIGHT", adButtonFrame, "CENTER", -2, 0)
    sendAdBtn:SetText("Send Ad")
    sendAdBtn:SetScript("OnClick", function()
        if LockSmithPro.Advertisement then
            LockSmithPro.Advertisement:SendAdvertisement()
            LockSmithPro.Dashboard:UpdateAdButton()
        end
    end)
    content.sendAdBtn = sendAdBtn

    -- Start ticker for ad countdown
    if not tabs.jobboard.adTicker then
        tabs.jobboard.adTicker = C_Timer.NewTicker(1, function()
            UpdateJobBoardClock(content)
        end)
    end

    -- Yell Ad button - use anchors for responsive sizing
    local yellAdBtn = CreateFrame("Button", nil, adButtonFrame, "GameMenuButtonTemplate")
    yellAdBtn:SetHeight(30)
    yellAdBtn:SetPoint("LEFT", adButtonFrame, "CENTER", 2, 0)
    yellAdBtn:SetPoint("RIGHT", adButtonFrame, "RIGHT", -5, 0)
    yellAdBtn:SetText("Yell Ad")
    yellAdBtn:SetScript("OnClick", function()
        if LockSmithPro.Advertisement then
            LockSmithPro.Advertisement:SendYellAdvertisement()
        end
    end)

    -- Update status initially
    LockSmithPro.Dashboard:UpdateJobBoardStatus()
end

-- Update ad button with countdown
function LockSmithPro.Dashboard:UpdateAdButton()
    if not tabs.jobboard or not tabs.jobboard.content then return end

    local sendAdBtn = tabs.jobboard.content.sendAdBtn
    if not sendAdBtn then return end

    local timeRemaining = LockSmithPro.Advertisement:GetReminderSeconds()

    if timeRemaining > 0 then
        sendAdBtn:SetText("Send Ad (" .. timeRemaining .. "s)")
    else
        sendAdBtn:SetText("Send Ad")
    end
end

-- Update status bar
function LockSmithPro.Dashboard:UpdateJobBoardStatus()
    if not tabs.jobboard or not tabs.jobboard.content then return end

    local content = tabs.jobboard.content
    local isRunning = LockSmithPro:IsRunning()

    -- Status text
    if content.statusText then
        if isRunning then
            content.statusText:SetText("|cff00ff00Running|r")
        else
            content.statusText:SetText("|cffff0000Stopped|r")
        end
    end

    -- Skill text
    if content.skillText then
        local _, _, known = LockSmithPro.Skills:GetCachedSkill()
        content.skillText:SetText("Skill: " .. (known and LockSmithPro.Skills:GetDisplayText() or "Unknown"))
    end

    -- Start/Stop button
    if content.startStopBtn then
        content.startStopBtn:SetText(isRunning and "Stop" or "Start")
    end
    if forever and not selectedJob and content.requestText then UpdateJobSelection(content) end

    -- Session stats (update individual text elements)
    if content.goldText then
        local sessionGold = LockSmithPro.Statistics:GetSessionGold()
        if forever then
            content.goldText:SetText(CoinText(sessionGold))
            if content.sessionGold and sessionGold > content.sessionGold and content:IsVisible() and not ReduceUIMotion() then
                HighlightTips(content)
            end
            content.sessionGold = sessionGold
            UpdateSessionRate(content)
            if currentTab == "stats" then self:UpdateStatsTab() end
            return
        end
        local sessionJobs = LockSmithPro.Statistics:GetSessionJobs()
        local sessionBoxes = LockSmithPro.Statistics:GetSessionBoxes()
        local sessionAvg = LockSmithPro.Statistics:GetSessionAverage()

        content.goldText:SetText("Earned: " .. LockSmithPro.Utils:FormatGold(sessionGold))
        content.jobsText:SetText("Jobs: " .. sessionJobs)
        content.boxesText:SetText("Boxes: " .. sessionBoxes)
        content.avgText:SetText("Avg: " .. LockSmithPro.Utils:FormatGold(sessionAvg))
        UpdateSessionRate(content)
    end
end

-- Add a job to the board
function LockSmithPro.Dashboard:AddJob(sender, message, boxData, channelName, requiredSkill)
    local key = LockSmithPro.Compat:NameKey(sender)
    if not key then return end
    local now = GetTime()
    local job
    for i = #jobList, 1, -1 do
        local queued = jobList[i]
        if LockSmithPro.Compat:NameKey(queued.sender) == key then
            if forever and not queued.completedAt then job = queued end
            table.remove(jobList, i)
        elseif queued ~= pinnedJob and now - queued.timestamp > 1800 then
            table.remove(jobList, i)
        end
    end
    job = job or {}
    job.sender, job.message, job.boxData = sender, message, boxData
    job.channelName, job.requiredSkill = channelName, requiredSkill
    job.timestamp, job.registeredAt = now, date("%H:%M:%S")
    if forever then job.inParty = LockSmithPro.Compat:IsGroupMember(sender) end

    -- Add to list (newest first)
    table.insert(jobList, 1, job)
    if #jobList > 100 then
        table.remove(jobList, jobList[#jobList] == pinnedJob and #jobList - 1 or #jobList)
    end

    -- A refreshed request may occupy the same row object.
    if forever then job.revision = (job.revision or 0) + 1 end

    -- Rebuild job list UI
    LockSmithPro.Dashboard:RebuildJobList()

    -- Play sound and visual alert
    if LockSmithProDB.playSoundEffects then
        PlaySound(SOUNDKIT and SOUNDKIT.TELL_MESSAGE or "TellMessage", "Master")
    end
end

local function FindJob(sender)
    local key = LockSmithPro.Compat:NameKey(sender)
    if key then
        for _, job in ipairs(jobList) do
            if LockSmithPro.Compat:NameKey(job.sender) == key then return job end
        end
    end
end

function LockSmithPro.Dashboard:MarkInviteSent(sender)
    if not forever then return end
    local job = FindJob(sender)
    if not job or job.completedAt then return end
    job.invitedAt = GetTime()
    self:RebuildJobList()
end

function LockSmithPro.Dashboard:RefreshJobRoster()
    if not forever then return end
    local changed
    for _, job in ipairs(jobList) do
        if not job.completedAt then
            local joined = LockSmithPro.Compat:IsGroupMember(job.sender)
            if joined ~= job.inParty then
                job.inParty = joined
                if joined then job.invitedAt = nil end
                changed = true
            end
        end
    end
    if changed then self:RebuildJobList() end
end

function LockSmithPro.Dashboard:CompleteCustomer(sender)
    if not forever then return self:RemoveJobsBySender(sender) end
    local job = FindJob(sender)
    if not job then return end
    job.completedAt = GetTime()
    job.invitedAt, job.inParty = nil, false
    self:RebuildJobList()
end

function LockSmithPro.Dashboard:ExpireJobStates()
    local now, changed = GetTime(), false
    for i = #jobList, 1, -1 do
        local job = jobList[i]
        if job.completedAt and now - job.completedAt >= 90 then
            table.remove(jobList, i)
            changed = true
        elseif job.invitedAt and now - job.invitedAt >= 60 then
            job.invitedAt = nil
            changed = true
        end
    end
    if changed then self:RebuildJobList() end
end

-- Clear all jobs
function LockSmithPro.Dashboard:ClearAllJobs()
    jobList = {}
    pinnedJob = nil
    LockSmithPro.Dashboard:RebuildJobList()
end

-- Remove a specific job
function LockSmithPro.Dashboard:RemoveJob(index)
    if jobList[index] == pinnedJob then pinnedJob = nil end
    table.remove(jobList, index)
    LockSmithPro.Dashboard:RebuildJobList()
end

-- Remove all jobs from a specific sender
function LockSmithPro.Dashboard:RemoveJobsBySender(sender)
    local normalized = LockSmithPro.Compat:NameKey(sender)
    for i = #jobList, 1, -1 do
        if LockSmithPro.Compat:NameKey(jobList[i].sender) == normalized then
            if jobList[i] == pinnedJob then pinnedJob = nil end
            table.remove(jobList, i)
        end
    end

    LockSmithPro.Dashboard:RebuildJobList()
end

-- Rebuild the job list UI
function LockSmithPro.Dashboard:RebuildJobList()
    if forever and jobContentFrame then return RebuildForeverJobs(tabs.jobboard.content) end
    -- Clear existing job frames
    for _, frame in ipairs(jobFrames) do
        frame:Hide()
        frame:SetScript("OnUpdate", nil)
        frame.job = nil
    end

    if not jobContentFrame then return end

    local yOffset = -5
    local cardSpacing = 10

    for i, job in ipairs(jobList) do
        local card = LockSmithPro.Dashboard:CreateJobCard(job, i)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", jobContentFrame, "TOPLEFT", 5, yOffset)
        card:SetPoint("TOPRIGHT", jobContentFrame, "TOPRIGHT", -5, yOffset)

        -- Highlight if new (within 2 seconds)
        if GetTime() - job.timestamp < 2 then
            LockSmithPro.Dashboard:AnimateNewJob(card)
        end

        jobFrames[i] = card
        card:Show()
        -- Use the card's actual height (which is now dynamic)
        yOffset = yOffset - card:GetHeight() - cardSpacing
    end

    -- Update content height for scrolling
    local totalHeight = math.abs(yOffset) + 10
    jobContentFrame:SetHeight(totalHeight)
end

-- Create a job card
function LockSmithPro.Dashboard:CreateJobCard(job, index)
    local card = jobFrames[index] or CreateFrame("Frame", nil, jobContentFrame, "BackdropTemplate")
    card.job, card.index = job, index
    card:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    card:SetBackdropColor(0.2, 0.1, 0.1, 0.95)
    card:SetBackdropBorderColor(0.5, 0.2, 0.2, 1)

    -- Close button (X) in top-right corner
    local closeBtn = card.closeBtn or CreateFrame("Button", nil, card)
    card.closeBtn = closeBtn
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -4, -4)

    local closeBtnText = card.closeBtnText or closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    card.closeBtnText = closeBtnText
    closeBtnText:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
    closeBtnText:SetText("|cffaaaaaa×|r")

    closeBtn:SetScript("OnEnter", function(self)
        closeBtnText:SetText("|cffff0000×|r")
    end)
    closeBtn:SetScript("OnLeave", function(self)
        closeBtnText:SetText("|cffaaaaaa×|r")
    end)
    closeBtn:SetScript("OnClick", function()
        LockSmithPro.Dashboard:RemoveJob(card.index)
    end)

    -- Player name (smaller font)
    local playerName = card.playerName or card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    card.playerName = playerName
    playerName:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -8)
    playerName:SetWidth(math.max(100, jobContentFrame:GetWidth() - 50))
    playerName:SetWordWrap(true)
    playerName:SetJustifyH("LEFT")
    local nameColor = (job.channelName == "WHISPER" and "ff69b4" or "ffcc00")
    local timeLabel = job.registeredAt or date("%H:%M:%S")
    local displayName = job.sender
    playerName:SetText("|cff" .. nameColor .. displayName .. "|r |cff888888[" .. timeLabel .. "]|r")

    -- Channel (smaller font)
    local channel = card.channel or card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    card.channel = channel
    channel:SetPoint("TOPLEFT", playerName, "BOTTOMLEFT", 0, -2)
    channel:SetText(job.channelName or "Unknown")

    -- Get card width from parent to calculate message width and button widths
    local cardWidth = (jobContentFrame and jobContentFrame:GetWidth() or 400) - 10
    local msgWidth = cardWidth - 20 -- 10px left margin + 10px right margin

    -- Message (smaller font, with word wrapping)
    local msg = card.msg or card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    card.msg = msg
    msg:SetPoint("TOPLEFT", channel, "BOTTOMLEFT", 0, -4)
    msg:SetJustifyH("LEFT")
    msg:SetJustifyV("TOP")
    msg:SetWordWrap(true)
    msg:SetMaxLines(0) -- No limit on lines
    msg:SetNonSpaceWrap(false)
    msg:SetWidth(msgWidth) -- Set width BEFORE setting text so wrapping works

    local msgText = job.message or ""
    msg:SetText("\"" .. msgText .. "\"")

    -- Let the text calculate its height (now that width is set, wrapping will work)
    local msgHeight = msg:GetStringHeight()

    -- Box info (smaller font) - only show if box data exists (item was linked)
    local boxInfo = card.boxInfo or card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    card.boxInfo = boxInfo
    boxInfo:SetPoint("TOPLEFT", msg, "BOTTOMLEFT", 0, -4)
    local boxInfoHeight = 14 -- Default height for spacing calculation
    if job.boxData then
        boxInfo:SetText("|cff00ff00Box:|r " .. job.boxData.name .. " (|cffffcc00" .. job.requiredSkill .. " skill|r)")
    else
        -- No box data (no item link) - hide the box info line
        boxInfo:SetText("")
        boxInfoHeight = 0 -- No height if not shown
    end

    -- Buttons (responsive width - use anchors to distribute evenly)
    -- Each button gets equal width by anchoring both left and right edges
    local inviteBtn = card.inviteBtn or CreateFrame("Button", nil, card, "GameMenuButtonTemplate")
    card.inviteBtn = inviteBtn
    inviteBtn:SetHeight(22)
    inviteBtn:SetText("Invite")
    inviteBtn:SetScript("OnClick", function()
        InviteCustomer(card.job.sender)
    end)

    local whisperBtn = card.whisperBtn or CreateFrame("Button", nil, card, "GameMenuButtonTemplate")
    card.whisperBtn = whisperBtn
    whisperBtn:SetHeight(22)
    whisperBtn:SetText("Whisper")
    whisperBtn:SetScript("OnClick", function()
        LockSmithPro.Compat:OpenWhisper(card.job.sender)
    end)

    local ignoreBtn = card.ignoreBtn or CreateFrame("Button", nil, card, "GameMenuButtonTemplate")
    card.ignoreBtn = ignoreBtn
    ignoreBtn:SetHeight(22)
    ignoreBtn:SetText("Ignore")
    ignoreBtn:SetScript("OnClick", function()
        IgnoreCustomer(card.job.sender)
    end)

    -- Calculate total card height dynamically
    -- Top padding (8) + playerName height (~14) + spacing (4) + message height + spacing (4) + boxInfo height (0 or ~14) + spacing (6 or 0) + button height (22) + bottom padding (6)
    local boxInfoSpacing = boxInfoHeight > 0 and 6 or 0 -- Only add spacing if box info is shown
    local totalHeight = 8 + playerName:GetStringHeight() + 16 + 4 + msgHeight + 4 + boxInfoHeight + boxInfoSpacing + 22 + 6
    card:SetHeight(math.max(95, totalHeight)) -- Minimum 95 to match original

    -- Calculate button widths: (cardWidth - left margin - right margin - 2 gaps) / 3
    local leftMargin = 10
    local rightMargin = 10
    local gapSize = 4
    local availableWidth = cardWidth - leftMargin - rightMargin - (gapSize * 2)
    local buttonWidth = math.floor(availableWidth / 3)

    -- Set all button widths
    inviteBtn:SetWidth(buttonWidth)
    whisperBtn:SetWidth(buttonWidth)
    ignoreBtn:SetWidth(buttonWidth)

    -- Position buttons at the bottom in a row
    inviteBtn:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", leftMargin, 6)
    whisperBtn:SetPoint("LEFT", inviteBtn, "RIGHT", gapSize, 0)
    ignoreBtn:SetPoint("LEFT", whisperBtn, "RIGHT", gapSize, 0)

    return card
end

-- Animate new job card
function LockSmithPro.Dashboard:AnimateNewJob(card)
    -- Flash border
    local flashCount = 0
    card:SetScript("OnUpdate", function(self, elapsed)
        flashCount = flashCount + elapsed * 4 -- 4 flashes per second

        if flashCount < 4 then -- Flash for 1 second
            local alpha = (math.sin(flashCount * math.pi) + 1) / 2
            card:SetBackdropBorderColor(1, 0.5 + alpha * 0.5, 0, 1)
        else
            card:SetBackdropBorderColor(0.5, 0.2, 0.2, 1) -- Reset to normal
            self:SetScript("OnUpdate", nil)
        end
    end)
end

-- ================================
-- Stats Tab
-- ================================

function LockSmithPro.Dashboard.ConfirmStatsReset()
    StaticPopupDialogs["LockSmithPro_RESET_STATS"] = {
        text = "Reset session and lifetime statistics? This cannot be undone.",
        button1 = "Reset Stats",
        button2 = "Cancel",
        OnAccept = function()
            LockSmithPro.Statistics:ResetStats()
            LockSmithPro.Dashboard:UpdateJobBoardStatus()
            if not forever or currentTab ~= "stats" then LockSmithPro.Dashboard:UpdateStatsTab() end
            LockSmithPro.UI:RefreshVisibleSettingsStats()
            print("|cff00ff00LockSmithPro:|r Statistics reset!")
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("LockSmithPro_RESET_STATS")
end

local function CreateLedgerHeading(parent, text, y)
    local band = CreateFrame("Frame", nil, parent)
    band:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, y)
    band:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, y)
    band:SetHeight(24)
    PaintLedgerBand(band)
    local title = band:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", band, "LEFT", 9, 0)
    title:SetText(text)
    return band
end

local function CreateLedgerPanel(parent, title, y, height)
    local panel = CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    panel:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
    panel:SetHeight(height)
    CreateLedgerHeading(panel, title, -4)
    return panel
end

local function CreateLedgerMetrics(panel, metrics)
    local positions = {"TOPLEFT", "TOP", "TOPRIGHT"}
    local offsets = {62, 0, -62}
    local values = {}
    for i, label in ipairs(metrics) do
        local column = (i - 1) % 3 + 1
        local y = i <= 3 and -36 or -76
        local heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        heading:SetPoint("TOP", panel, positions[column], offsets[column], y)
        heading:SetText(label)
        local value = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        value:SetPoint("TOP", heading, "BOTTOM", 0, -4)
        values[i] = value
    end
    return values
end

local function HistoryRate(session)
    local elapsed = tonumber(session.elapsed) or 0
    return elapsed > 0 and math.floor((tonumber(session.gold) or 0) * 3600 / elapsed) or 0
end

local function HistoryDate(format, session, fallback)
    local endedAt = tonumber(session.endedAt)
    return endedAt and date(format, endedAt) or (fallback or "Unknown")
end

local function LayoutHistoryBars(chart)
    if not chart.barCount or chart.barCount == 0 then return end
    local spacing = math.max(18, (chart:GetWidth() - 24) / chart.barCount)
    local barWidth = math.min(44, spacing - 8)
    for i = 1, chart.barCount do
        local bar = chart.bars[i]
        bar:ClearAllPoints()
        bar:SetPoint("BOTTOM", chart, "BOTTOMLEFT", 12 + (i - 0.5) * spacing, 12)
        bar:SetWidth(barWidth)
        bar.fill:SetWidth(barWidth)
    end
end

local function UpdateSessionHistory(content)
    local history = LockSmithProDB.stats.sessionHistory
    local chart = content.historyChart
    local showChart = #history >= 2
    chart:SetShown(showChart)
    local chartCount = math.min(8, #history)
    chart.barCount = chartCount
    LayoutHistoryBars(chart)
    local peak = 1
    for i = 1, chartCount do peak = math.max(peak, HistoryRate(history[i])) end
    for i, bar in ipairs(chart.bars) do
        local session = showChart and history[chartCount - i + 1]
        if session then
            bar.session = session
            bar.fill:SetHeight(math.max(2, 53 * HistoryRate(session) / peak))
            bar.label:SetText(HistoryDate("%d", session, "—"))
            bar:Show()
        else
            bar:Hide()
        end
    end

    local list = content.historyList
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", content.historyBody, "TOPLEFT", 0, showChart and -126 or 0)
    list:SetPoint("TOPRIGHT", content.historyBody, "TOPRIGHT", 0, showChart and -126 or 0)
    for i, row in ipairs(list.rows) do
        local session = history[i]
        row.session = session
        if session then
            row.when:SetText(HistoryDate("%d %b  %H:%M", session))
            row.elapsed:SetText(LockSmithPro.Statistics:GetSessionTimeText(tonumber(session.elapsed) or 0))
            row.gold:SetText(CoinText(tonumber(session.gold) or 0))
            row.rate:SetText(CoinText(HistoryRate(session)))
            row:Show()
        else
            row:Hide()
        end
    end
    list.empty:SetShown(#history == 0)
    list:SetHeight(55 + math.max(1, #history) * 23)
    content.historyBody:SetHeight((showChart and 126 or 0) + list:GetHeight())
end

local function CreateHistoryPage(content)
    local scroll = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -36)
    scroll:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -25, 5)
    local body = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(body)
    local function Resize() body:SetWidth(math.max(1, scroll:GetWidth())) end
    scroll:HookScript("OnSizeChanged", Resize)
    scroll:HookScript("OnShow", Resize)
    Resize()
    content.historyBody = body
    content.historyScroll = scroll

    local chart = CreateLedgerPanel(body, "Gold / hour · Last 8 sessions", 0, 118)
    content.historyChart = chart
    chart.bars = {}
    for i = 1, 8 do
        local bar = CreateFrame("Frame", nil, chart)
        bar:SetHeight(69)
        bar:EnableMouse(true)
        bar.fill = bar:CreateTexture(nil, "ARTWORK")
        bar.fill:SetWidth(24)
        bar.fill:SetPoint("BOTTOM", bar, "BOTTOM", 0, 13)
        bar.fill:SetColorTexture(i == 8 and 0.81 or 0.66, 0.50, 0.23)
        bar.label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        bar.label:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
        bar:SetScript("OnEnter", function(self)
            local session = self.session
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(HistoryDate("%d %b %Y", session))
            GameTooltip:AddLine("Gold / hour  " .. CoinText(HistoryRate(session)))
            GameTooltip:Show()
        end)
        bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
        chart.bars[i] = bar
    end
    chart:HookScript("OnSizeChanged", LayoutHistoryBars)
    local list = CreateLedgerPanel(body, "Completed sessions", -126, 80)
    content.historyList = list
    list.rows = {}
    local function Columns(row, font)
        return JobText(row, font, "LEFT", 10, "RIGHT", -282),
            JobText(row, font, "RIGHT", -276, "RIGHT", -215),
            JobText(row, font, "RIGHT", -207, "RIGHT", -110),
            JobText(row, font, "RIGHT", -104, "RIGHT", -8)
    end
    local header = CreateFrame("Frame", nil, list)
    header:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -28)
    header:SetPoint("TOPRIGHT", list, "TOPRIGHT", -4, -28)
    header:SetHeight(23)
    local when, elapsed, gold, rate = Columns(header, "GameFontNormalSmall")
    when:SetText("Ended")
    elapsed:SetText("Elapsed")
    gold:SetText("Tips")
    rate:SetText("Gold / hour")
    for i = 1, 20 do
        local row = CreateFrame("Frame", nil, list)
        row:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -(i - 1) * 23)
        row:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -(i - 1) * 23)
        row:SetHeight(23)
        row.when, row.elapsed, row.gold, row.rate = Columns(row, "GameFontHighlightSmall")
        row:EnableMouse(true)
        row:SetScript("OnEnter", function(self)
            local session = self.session
            if not session then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(HistoryDate("%d %b %Y, %H:%M", session))
            GameTooltip:AddLine("Tips  " .. CoinText(tonumber(session.gold) or 0))
            GameTooltip:AddLine("Gold / hour  " .. CoinText(HistoryRate(session)))
            GameTooltip:AddLine((tonumber(session.jobs) or 0) .. " jobs  ·  " .. (tonumber(session.boxes) or 0) .. " boxes")
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        MakeRule(row, 1, 0.5, 0.36, 0.23, 0.20)
        list.rows[i] = row
    end
    list.empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    list.empty:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -5)
    list.empty:SetText("Complete a job and stop the session to record it here.")
    scroll:Hide()
end

local function CreateLocationColumns(panel, y, font)
    local row = CreateFrame("Frame", nil, panel)
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, y)
    row:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, y)
    row:SetHeight(23)
    row.zone = JobText(row, font, "LEFT", 10, "RIGHT", -187)
    row.boxes = JobText(row, font, "RIGHT", -180, "RIGHT", -116)
    row.average = JobText(row, font, "RIGHT", -110, "RIGHT", -9)
    row.boxes:SetJustifyH("RIGHT")
    row.average:SetJustifyH("RIGHT")
    return row
end

local function UpdateLocationStats(panel, locations)
    local zones = {}
    for zone in pairs(locations) do zones[#zones + 1] = zone end
    table.sort(zones, function(a, b)
        if locations[a].boxes ~= locations[b].boxes then return locations[a].boxes > locations[b].boxes end
        return a < b
    end)

    for i, zone in ipairs(zones) do
        local row = panel.rows[i]
        if not row then
            row = CreateLocationColumns(panel, -51 - (i - 1) * 23, "GameFontHighlightSmall")
            MakeRule(row, 1, 0.5, 0.36, 0.23, 0.20)
            panel.rows[i] = row
        end
        local location = locations[zone]
        row.zone:SetText(zone)
        row.boxes:SetText(tostring(location.boxes))
        row.average:SetText(CoinText(math.floor(location.gold / location.jobs)))
        row:Show()
    end
    for i = #zones + 1, #panel.rows do panel.rows[i]:Hide() end
    panel.empty:SetShown(#zones == 0)
    panel:SetHeight(55 + math.max(1, #zones) * 23)
end

local function FadeLedgerPage(body)
    if ReduceUIMotion() then
        body:SetScript("OnUpdate", nil)
        body:SetAlpha(1)
        return
    end

    local started = GetTime()
    body:SetAlpha(0.5)
    body:SetScript("OnUpdate", function(self)
        local progress = math.min(1, (GetTime() - started) / 0.18)
        self:SetAlpha(1 - 0.5 * (1 - progress) ^ 2)
        if progress == 1 then self:SetScript("OnUpdate", nil) end
    end)
end

local function UpdateLedgerHighlights(content)
    local now = GetTime()
    local highlights = content.statHighlights
    local animate = content.statsScrollFrame:IsVisible() and not ReduceUIMotion()
    for label, start in pairs(highlights) do
        local strength = animate and math.max(0, 1 - (now - start) / 0.65) or 0
        label:SetTextColor(1, 1 - 0.21 * strength, 1 - 0.61 * strength)
        if strength == 0 then highlights[label] = nil end
    end
    if not next(highlights) then content:SetScript("OnUpdate", nil) end
end

local function SetLedgerValue(content, label, count, display, animate)
    local previous = label.ledgerCount
    label.ledgerCount = count
    label:SetText(display)
    if previous and count > previous and animate then
        content.statHighlights[label] = GetTime()
        label:SetTextColor(1, 0.79, 0.39)
        content:SetScript("OnUpdate", UpdateLedgerHighlights)
    elseif previous and count < previous and content.statHighlights[label] then
        content.statHighlights[label] = nil
        label:SetTextColor(1, 1, 1)
    end
end

local function InitializeForeverSession(content)
    ApplyForeverPageBackground(content)
    local scroll = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -36)
    scroll:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -25, 36)
    local body = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(body)
    local function ResizeBody() body:SetWidth(math.max(1, scroll:GetWidth())) end
    scroll:HookScript("OnShow", ResizeBody)
    scroll:HookScript("OnSizeChanged", ResizeBody)
    ResizeBody()
    content.statsScrollFrame = scroll
    content.statsScrollChild = body
    content.statHighlights = {}
    CreateHistoryPage(content)

    local session = CreateLedgerPanel(body, "This session", 0, 113)
    content.sessionValues = CreateLedgerMetrics(session, {"Elapsed", "Tips earned", "Gold / hour", "Jobs", "Boxes opened", "Average tip"})
    local lifetime = CreateLedgerPanel(body, "Lifetime totals", -120, 113)
    content.lifetimeValues = CreateLedgerMetrics(lifetime, {"Tips earned", "Completed jobs", "Boxes opened", "Average tip", "Last session", "Best session"})
    local records = CreateLedgerPanel(body, "Personal records", -240, 73)
    content.recordValues = CreateLedgerMetrics(records, {"Biggest tip", "Most session boxes", "Next milestone"})
    local locations = CreateLedgerPanel(body, "Locations", -320, 78)
    content.locationsPanel = locations
    locations.rows = {}
    local header = CreateLocationColumns(locations, -28, "GameFontNormalSmall")
    header.zone:SetText("Zone")
    header.boxes:SetText("Boxes")
    header.average:SetText("Avg. tip / job")
    locations.empty = locations:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    locations.empty:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -5)
    locations.empty:SetText("Locations appear after your next completed trade.")

    local boxes = CreateLedgerPanel(body, "Boxes opened by type", 0, 57)
    boxes:ClearAllPoints()
    boxes:SetPoint("TOPLEFT", locations, "BOTTOMLEFT", 0, -7)
    boxes:SetPoint("TOPRIGHT", locations, "BOTTOMRIGHT", 0, -7)
    content.boxListFrame = boxes
    content.boxListLines = {}
    local count = boxes:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    count:SetPoint("TOPRIGHT", boxes, "TOPRIGHT", -14, -11)
    count:SetText("Opened")
    local skill = boxes:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    skill:SetPoint("TOPRIGHT", boxes, "TOPRIGHT", -76, -11)
    skill:SetText("Skill")

    content.resetStatsBtn = MakePanelButton(content, "Reset Stats", 98, LockSmithPro.Dashboard.ConfirmStatsReset)
    content.resetStatsBtn:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -7, 5)
    local overview, history
    local function ShowHistory(show)
        if content.historyScroll:IsShown() == show then return end
        scroll:SetShown(not show)
        content.historyScroll:SetShown(show)
        content.resetStatsBtn:SetShown(not show)
        if show then
            overview:UnlockHighlight()
            history:LockHighlight()
            UpdateSessionHistory(content)
            FadeLedgerPage(content.historyBody)
        else
            history:UnlockHighlight()
            overview:LockHighlight()
            FadeLedgerPage(body)
        end
    end
    overview = MakePanelButton(content, "Overview", 83, function() ShowHistory(false) end)
    overview:SetPoint("TOPLEFT", content, "TOPLEFT", 6, -5)
    history = MakePanelButton(content, "History", 73, function() ShowHistory(true) end)
    history:SetPoint("LEFT", overview, "RIGHT", 6, 0)
    content.overviewBtn = overview
    content.historyBtn = history
    overview:LockHighlight()
    tabs.stats.onShow = function()
        LockSmithPro.Dashboard:UpdateStatsTab()
        FadeLedgerPage(content.historyScroll:IsShown() and content.historyBody or body)
    end
    LockSmithPro.Dashboard:UpdateStatsTab()
end

function LockSmithPro.Dashboard:InitializeStats(content)
    if forever then return InitializeForeverSession(content) end
    -- Create a scroll frame for ALL stats content
    local statsScrollFrame = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    statsScrollFrame:SetPoint("TOPLEFT", content, "TOPLEFT", 5, -5)
    statsScrollFrame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -30, 50)
    content.statsScrollFrame = statsScrollFrame

    -- Scroll child that will hold all stats content
    local scrollChild = CreateFrame("Frame", nil, statsScrollFrame)
    scrollChild:SetWidth(statsScrollFrame:GetWidth())
    statsScrollFrame:SetScrollChild(scrollChild)
    content.statsScrollChild = scrollChild

    -- Main stats cards (now parented to scrollChild)
    local card1 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Total Gold", "totalGold")
    card1:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, -10)
    card1:SetSize(180, 70)
    content.statCard1 = card1

    local card2 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Total Jobs", "totalJobs")
    card2:SetPoint("LEFT", card1, "RIGHT", 10, 0)
    card2:SetSize(180, 70)
    content.statCard2 = card2

    local card3 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Total Boxes", "totalBoxes")
    card3:SetPoint("TOPLEFT", card1, "BOTTOMLEFT", 0, -10)
    card3:SetSize(180, 70)
    content.statCard3 = card3

    local card4 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Average Tip", "avgTip")
    card4:SetPoint("LEFT", card3, "RIGHT", 10, 0)
    card4:SetSize(180, 70)
    content.statCard4 = card4

    local card5 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Last Session", "lastSession")
    card5:SetPoint("TOPLEFT", card3, "BOTTOMLEFT", 0, -10)
    card5:SetSize(180, 70)
    content.statCard5 = card5

    local card6 = LockSmithPro.Dashboard:CreateStatCard(scrollChild, "Best Session", "bestSession")
    card6:SetPoint("LEFT", card5, "RIGHT", 10, 0)
    card6:SetSize(180, 70)
    content.statCard6 = card6

    -- Per-box breakdown header
    local boxHeader = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    boxHeader:SetPoint("TOPLEFT", card5, "BOTTOMLEFT", 0, -25)
    boxHeader:SetText("|cffffcc00Boxes Opened|r")
    content.boxHeader = boxHeader

    -- Box list container (simple frame, no nested scroll)
    local boxListFrame = CreateFrame("Frame", nil, scrollChild)
    boxListFrame:SetPoint("TOPLEFT", boxHeader, "BOTTOMLEFT", 0, -10)
    boxListFrame:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -10, -280)
    boxListFrame:SetHeight(1) -- Will grow dynamically
    content.boxListFrame = boxListFrame
    content.boxListLines = {}

    -- Reset button at bottom of scroll content
    local resetBtn = CreateFrame("Button", nil, content, "GameMenuButtonTemplate")
    resetBtn:SetSize(150, 30)
    resetBtn:SetPoint("BOTTOM", content, "BOTTOM", 0, 10)
    resetBtn:SetText("Reset Stats")
    resetBtn:SetScript("OnClick", LockSmithPro.Dashboard.ConfirmStatsReset)

    -- Initial update
    LockSmithPro.Dashboard:UpdateStatsTab()

    -- Set up update ticker for skill level (every 5 seconds when tab visible)
    tabs.stats.onShow = function()
        -- Update layout based on current window width
        if mainFrame then
            LockSmithPro.Dashboard:UpdateStatsLayout(mainFrame:GetWidth(), mainFrame:GetHeight())
        end

        -- Update stat values
        LockSmithPro.Dashboard:UpdateStatsTab()

        if not tabs.stats.ticker then
            tabs.stats.ticker = C_Timer.NewTicker(5, function()
                if currentTab == "stats" then
                    -- Update skill level in stat cards
                    LockSmithPro.Dashboard:UpdateStatsTab()
                end
            end)
        end
    end
end

-- Create a stat card
function LockSmithPro.Dashboard:CreateStatCard(parent, title, statType)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    card:SetBackdropColor(0.15, 0.05, 0.05, 1)
    card:SetBackdropBorderColor(0.6, 0.2, 0.2, 1)

    -- Title
    local titleText = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    titleText:SetPoint("TOP", card, "TOP", 0, -8)
    titleText:SetText("|cffcccccc" .. title .. "|r")

    -- Value
    local valueText = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    valueText:SetPoint("CENTER", card, "CENTER", 0, -5)
    valueText:SetText("0")
    card.valueText = valueText
    card.statType = statType

    return card
end

function LockSmithPro.Dashboard:UpdateSessionValues(clockOnly)
    local content = tabs.stats and tabs.stats.content
    local values = content and content.sessionValues
    if not values then return end
    local stats = LockSmithPro.Statistics
    local elapsed = stats:GetSessionElapsed()
    values[1]:SetText(stats:GetSessionTimeText(elapsed))
    values[3]:SetText(CoinText(stats:GetSessionGoldPerHour(elapsed)))
    if clockOnly then return end

    local gold, boxes = stats:GetSessionGold(), stats:GetSessionBoxes()
    local animate = content.statsScrollFrame:IsVisible() and not ReduceUIMotion()
    SetLedgerValue(content, values[2], gold, CoinText(gold), animate)
    values[4]:SetText(tostring(stats:GetSessionJobs()))
    SetLedgerValue(content, values[5], boxes, tostring(boxes), animate)
    values[6]:SetText(CoinText(stats:GetSessionAverage()))
end

-- Update stats tab
function LockSmithPro.Dashboard:UpdateStatsTab()
    if not tabs.stats or not tabs.stats.content then return end

    local content = tabs.stats.content
    if forever then
        self:UpdateSessionValues()
        local stats = LockSmithProDB.stats
        local values = content.lifetimeValues
        values[1]:SetText(CoinText(stats.totalGold))
        values[2]:SetText(tostring(stats.totalJobs))
        values[3]:SetText(tostring(stats.totalBoxes))
        values[4]:SetText(CoinText(LockSmithPro.Statistics:GetAverageTip()))
        values[5]:SetText(CoinText(stats.lastSessionGold))
        values[6]:SetText(CoinText(stats.bestSessionGold))
        local records = content.recordValues
        local animate = content.statsScrollFrame:IsVisible() and not ReduceUIMotion()
        if not animate and next(content.statHighlights) then UpdateLedgerHighlights(content) end
        local milestone = (math.floor(stats.totalBoxes / 1000) + 1) * 1000
        if stats.totalBoxes < 100 then
            milestone = 100
        elseif stats.totalBoxes < 500 then
            milestone = 500
        end
        SetLedgerValue(content, records[1], stats.biggestTip, stats.biggestTip > 0 and CoinText(stats.biggestTip) or "—", animate)
        SetLedgerValue(content, records[2], stats.bestSessionBoxes, tostring(stats.bestSessionBoxes), animate)
        records[3]:SetText(stats.totalBoxes .. " / " .. milestone)
        UpdateLocationStats(content.locationsPanel, stats.locations)
        self:UpdateBoxStats()
        if content.historyScroll:IsShown() then UpdateSessionHistory(content) end
        return
    end

    -- Update stat cards
    for i = 1, 6 do
        local card = content["statCard" .. i]
        if card and card.valueText and card.statType then
            local value = ""
            local statType = card.statType

            if statType == "totalGold" then
                value = LockSmithPro.Utils:FormatGold(LockSmithProDB.stats.totalGold or 0)
            elseif statType == "totalJobs" then
                value = tostring(LockSmithProDB.stats.totalJobs or 0)
            elseif statType == "totalBoxes" then
                value = tostring(LockSmithProDB.stats.totalBoxes or 0)
            elseif statType == "avgTip" then
                value = LockSmithPro.Utils:FormatGold(LockSmithPro.Statistics:GetAverageTip())
            elseif statType == "lastSession" then
                value = LockSmithPro.Utils:FormatGold(LockSmithProDB.stats.lastSessionGold or 0)
            elseif statType == "bestSession" then
                value = LockSmithPro.Utils:FormatGold(LockSmithProDB.stats.bestSessionGold or 0)
            end

            card.valueText:SetText(value)
        end
    end

    -- Update per-box stats
    LockSmithPro.Dashboard:UpdateBoxStats()
end

-- Update box stats list
function LockSmithPro.Dashboard:UpdateBoxStats()
    if not tabs.stats or not tabs.stats.content then return end

    local boxListFrame = tabs.stats.content.boxListFrame
    local scrollChild = tabs.stats.content.statsScrollChild
    if not boxListFrame or not scrollChild then return end

    local boxListLines = tabs.stats.content.boxListLines
    if not boxListLines then
        boxListLines = {}
        tabs.stats.content.boxListLines = boxListLines
    end

    local yOffset = -5
    local lineHeight = 20
    local counts = LockSmithProDB.stats.boxesOpened or {}

    -- Get sorted box list
    local boxList = {}
    for key, count in pairs(counts) do
        if count > 0 then
            table.insert(boxList, {key = key, count = count})
        end
    end

    -- Sort by count descending
    table.sort(boxList, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.key < b.key
    end)

    if forever then
        if #boxList == 0 then boxList[1] = {} end
        for i, entry in ipairs(boxList) do
            local row = boxListLines[i]
            if not row then
                row = CreateFrame("Frame", nil, boxListFrame)
                row:SetPoint("TOPLEFT", boxListFrame, "TOPLEFT", 5, -29 - (i - 1) * 23)
                row:SetPoint("TOPRIGHT", boxListFrame, "TOPRIGHT", -5, -29 - (i - 1) * 23)
                row:SetHeight(23)
                row.label = JobText(row, "GameFontHighlight", "LEFT", 9, "RIGHT", -122)
                row.skill = JobText(row, "GameFontHighlightSmall", "RIGHT", -112, "RIGHT", -71)
                row.skill:SetJustifyH("RIGHT")
                row.count = JobText(row, "GameFontHighlight", "RIGHT", -58, "RIGHT", -9)
                row.count:SetJustifyH("RIGHT")
                MakeRule(row, 1, 0.5, 0.36, 0.23, 0.20)
                boxListLines[i] = row
            end
            local data = entry.key and LockSmithPro.BoxDatabase[entry.key]
            row.label:SetText(data and data.name or entry.key or "No boxes recorded yet")
            row.skill:SetText(data and data.skill and data.skill > 0 and tostring(data.skill) or "")
            row.count:SetText(entry.count and tostring(entry.count) or "")
            row:Show()
        end
        for i = #boxList + 1, #boxListLines do boxListLines[i]:Hide() end
        boxListFrame:SetHeight(34 + #boxList * 23)
        scrollChild:SetHeight(327 + tabs.stats.content.locationsPanel:GetHeight() + boxListFrame:GetHeight())
        return
    end

    for _, line in ipairs(boxListLines) do line:Hide() end

    -- Create text lines
    for i, boxData in ipairs(boxList) do
        local data = LockSmithPro.BoxDatabase[boxData.key]
        local skill = data and data.skill or 0
        local name = data and data.name or boxData.key
        local label = (skill > 0 and ("|cffffcc00" .. skill .. "|r - ") or "") .. name

        local line = boxListLines[i]
        if not line then
            line = boxListFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            boxListLines[i] = line
        end
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", boxListFrame, "TOPLEFT", 10, yOffset)
        line:SetText(label .. ": |cff00ff00" .. boxData.count .. "|r")
        line:Show()

        yOffset = yOffset - lineHeight
    end

    -- Update box list frame height
    local boxListHeight = math.max(1, #boxList * lineHeight + 10)
    boxListFrame:SetHeight(boxListHeight)

    -- Update total scroll child height: stat cards (3 rows * 80) + box header (40) + box list + padding
    local totalHeight = 240 + 40 + boxListHeight + 50
    scrollChild:SetHeight(totalHeight)
end

-- Update stats tab layout for responsive design
function LockSmithPro.Dashboard:UpdateStatsLayout(width, _)
    if not tabs.stats or not tabs.stats.content then return end

    local content = tabs.stats.content
    local scrollChild = content.statsScrollChild
    local boxHeader = content.boxHeader

    if not scrollChild then return end

    -- Update scroll child width to match scroll frame
    if forever then
        -- Resolve the anchored scroll frame after its parent finishes resizing.
        C_Timer.After(0, function()
            scrollChild:SetWidth(math.max(1, content.statsScrollFrame:GetWidth()))
        end)
        return
    end
    if content.statsScrollFrame then
        scrollChild:SetWidth(content.statsScrollFrame:GetWidth())
    end

    -- Calculate how many columns can fit based on width
    -- We need to work with the scroll child's actual width (which accounts for scrollbar)
    local scrollChildWidth = scrollChild:GetWidth() or (width - 30)
    local minCardWidth = 150
    local cardSpacing = 10
    local leftMargin = 10
    local rightMargin = 10
    local availableWidth = scrollChildWidth - leftMargin - rightMargin

    local numColumns = 1
    if availableWidth >= (minCardWidth * 3 + cardSpacing * 2) then
        numColumns = 3
    elseif availableWidth >= (minCardWidth * 2 + cardSpacing) then
        numColumns = 2
    end

    -- Calculate actual card width to fill available space
    local cardWidth = math.floor((availableWidth - (cardSpacing * (numColumns - 1))) / numColumns)

    -- Arrange cards in grid
    local numCards = 6
    local numRows = math.ceil(numCards / numColumns)

    for i = 1, numCards do
        local card = content["statCard" .. i]
        if card then
            card:ClearAllPoints()

            -- Calculate row and column for this card (0-indexed for easier math)
            local row = math.floor((i - 1) / numColumns)
            local col = (i - 1) % numColumns

            if col == 0 then
                -- First card in row
                if row == 0 then
                    card:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, -10)
                else
                    local prevRowFirstCard = content["statCard" .. (row * numColumns + 1 - numColumns)]
                    card:SetPoint("TOPLEFT", prevRowFirstCard, "BOTTOMLEFT", 0, -10)
                end
            else
                -- Not first card in row - anchor to left neighbor
                local leftNeighbor = content["statCard" .. (i - 1)]
                card:SetPoint("LEFT", leftNeighbor, "RIGHT", cardSpacing, 0)
            end

            -- Set width (or use anchors for single column mode)
            if numColumns == 1 then
                card:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -rightMargin, row == 0 and -10 or 0)
            else
                card:SetWidth(cardWidth)
            end
        end
    end

    -- Position box header below the last row of cards
    local lastRowFirstCardIndex = (numRows - 1) * numColumns + 1
    local lastRowFirstCard = content["statCard" .. lastRowFirstCardIndex]

    if boxHeader and lastRowFirstCard then
        boxHeader:ClearAllPoints()
        boxHeader:SetPoint("TOPLEFT", lastRowFirstCard, "BOTTOMLEFT", 0, -25)
    end

    -- Update box list frame positioning
    if content.boxListFrame then
        local headerYOffset = -(numRows * 80 + (numRows - 1) * 10 + 10 + 25)
        content.boxListFrame:ClearAllPoints()
        content.boxListFrame:SetPoint("TOPLEFT", boxHeader, "BOTTOMLEFT", 0, -10)
        content.boxListFrame:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -10, headerYOffset - 10)
    end

    -- Refresh box stats to recalculate scroll child height
    LockSmithPro.Dashboard:UpdateBoxStats()
end

-- ================================
-- Settings Tab
-- ================================

-- Helper function to create a multi-line scrollable editbox with auto-sizing
local function CreateMultiLineEditBox(parent, name, y, maxHeight, text, onTextChanged, parentScrollFrame)
    local minHeight = 30  -- Minimum height (single line)

    local frame = CreateFrame("ScrollFrame", name .. "Scroll", parent, "UIPanelScrollFrameTemplate")
    -- Use anchors for responsive width
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)

    -- Enable mouse wheel scroll passthrough to parent scroll frame
    if parentScrollFrame then
        frame:EnableMouseWheel(true)
        frame:SetScript("OnMouseWheel", function(self, delta)
            -- Check if we're at the scroll limits
            local scrollRange = self:GetVerticalScrollRange()
            local currentScroll = self:GetVerticalScroll()

            -- If scrolling up and already at top, OR scrolling down and already at bottom
            if (delta > 0 and currentScroll <= 0) or (delta < 0 and currentScroll >= scrollRange) or scrollRange == 0 then
                -- Pass the scroll to parent
                local parentScroll = parentScrollFrame:GetVerticalScroll()
                local parentRange = parentScrollFrame:GetVerticalScrollRange()
                local newScroll = math.max(0, math.min(parentRange, parentScroll - (delta * 20)))
                parentScrollFrame:SetVerticalScroll(newScroll)
            else
                -- Scroll within this frame
                local newScroll = math.max(0, math.min(scrollRange, currentScroll - (delta * 20)))
                self:SetVerticalScroll(newScroll)
            end
        end)
    end

    local editBox = CreateFrame("EditBox", name, frame)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    editBox:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
    frame:SetScrollChild(editBox)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetJustifyH("LEFT")
    editBox:SetJustifyV("TOP")
    editBox:SetTextInsets(5, 5, 3, 3)

    local measurement = frame:CreateFontString(nil, "ARTWORK")
    measurement:SetFontObject(ChatFontNormal)
    measurement:SetWordWrap(true)
    measurement:SetNonSpaceWrap(true)
    measurement:Hide()

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    bg:SetColorTexture(0, 0, 0, 0.5)

    -- Function to update frame height based on content
    local function UpdateHeight()
        measurement:SetWidth(math.max(1, editBox:GetWidth() - 10))
        measurement:SetText(editBox:GetText())
        local textHeight = math.max(minHeight, measurement:GetStringHeight() + 6)
        local scrollbar = _G[frame:GetName() .. "ScrollBar"]

        -- Calculate appropriate height (clamp between min and max)
        local targetHeight = math.max(minHeight, math.min(textHeight + 10, maxHeight))
        -- The native EditBox owns clicks and drags throughout the visible field.
        editBox:SetHeight(math.max(textHeight, targetHeight))
        frame:SetHeight(targetHeight)
        frame:UpdateScrollChildRect()

        -- Auto-hide scrollbar when not needed
        if scrollbar then
            -- Check vertical scroll range to determine if scrollbar is needed
            local range = frame:GetVerticalScrollRange()
            if range > 0 then
                scrollbar:Show()
            else
                scrollbar:Hide()
                -- Reset scroll position when hiding scrollbar
                frame:SetVerticalScroll(0)
            end
        end
    end

    local function UpdateLayout()
        editBox:SetWidth(math.max(1, parent:GetWidth() - 20))
        UpdateHeight()
    end
    parent:HookScript("OnSizeChanged", UpdateLayout)
    UpdateLayout()
    editBox:SetText(text or "")
    UpdateHeight()

    -- Update height when text changes
    editBox:HookScript("OnTextChanged", function(self)
        if onTextChanged then
            onTextChanged(self)
        end
        UpdateHeight()
    end)

    editBox:SetScript("OnCursorChanged", function(_, _, y, _, height)
        if not y or not height then return end
        local scroll = frame:GetVerticalScroll()
        local top = -y
        local bottom = top + height - frame:GetHeight()
        local offset = math.min(top, math.max(scroll, bottom))
        frame:SetVerticalScroll(math.max(0, math.min(offset, frame:GetVerticalScrollRange())))
    end)
    LockSmithPro.UI:AddEditBoxFocusOutline(editBox, frame)

    frame:SetScript("OnShow", UpdateLayout)

    -- Use OnUpdate for initial setup (runs once after frame is shown)
    local hasInitialized = false
    frame:SetScript("OnUpdate", function(self)
        if not hasInitialized then
            hasInitialized = true
            UpdateLayout()
            self:SetScript("OnUpdate", nil) -- Remove OnUpdate after first run
        end
    end)

    return editBox
end

function LockSmithPro.Dashboard:InitializeSettings(content)
    if forever then
        ApplyForeverPageBackground(content)
        local divider = content:CreateTexture(nil, "ARTWORK")
        divider:SetPoint("TOPLEFT", content, "TOPLEFT", 6, -33)
        divider:SetPoint("TOPRIGHT", content, "TOPRIGHT", -7, -33)
        divider:SetHeight(1)
        divider:SetColorTexture(0.48, 0.38, 0.24, 0.65)
    end

    -- Scroll frame for settings
    local scrollFrame = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", content, "TOPLEFT", 5, forever and -39 or -5)
    scrollFrame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", forever and -25 or -30, 5)

    local scrollChild
    local sections = {}
    local activeSection
    local buildingSection
    local yOffset = -10
    local refreshActiveAd

    local function HighlightSection(section, selected)
        section.indicator:SetShown(selected)
        if selected then
            section.label:SetTextColor(1, 0.82, 0.44)
        else
            section.label:SetTextColor(0.77, 0.73, 0.66)
        end
    end

    local function SelectSection(section)
        if activeSection ~= section then
            if activeSection then
                HighlightSection(activeSection, false)
                activeSection.body:Hide()
            end
            activeSection = section
            HighlightSection(section, true)
            if section.scrolls then
                scrollFrame:SetScrollChild(section.body)
                section.body:SetWidth(math.max(1, scrollFrame:GetWidth()))
            end
            scrollFrame:SetShown(section.scrolls)
            section.body:Show()
            if section.scrolls then scrollFrame:SetVerticalScroll(0) end
        end
        for _, refresh in ipairs(section.refresh) do refresh() end
    end

    -- Function to update scrollChild width based on available space
    local function UpdateScrollChildWidth()
        if forever then
            if activeSection and activeSection.scrolls then
                activeSection.body:SetWidth(math.max(1, scrollFrame:GetWidth()))
            end
        else
            scrollChild:SetWidth(math.max(300, scrollFrame:GetWidth() - 20))
        end
    end

    -- Update width when shown and when parent resizes
    scrollFrame:SetScript("OnShow", UpdateScrollChildWidth)
    scrollFrame:SetScript("OnSizeChanged", UpdateScrollChildWidth)

    if not forever then
        scrollChild = CreateFrame("Frame", nil, scrollFrame)
        scrollFrame:SetScrollChild(scrollChild)
        UpdateScrollChildWidth()
    end

    local function BeginSection(label, width, fixed)
        if not forever then return end
        if scrollChild then scrollChild:SetHeight(-yOffset + 9) end
        local section = {refresh = {}, scrolls = not fixed}
        local previous = sections[#sections]
        section.button = CreateFrame("Button", nil, content)
        section.button:SetSize(width, 25)
        section.button:SetScript("OnClick", function() SelectSection(section) end)
        section.label = section.button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        section.label:SetPoint("CENTER", 0, 1)
        section.label:SetText(label)
        local hover = section.button:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(0.8, 0.59, 0.27, 0.11)
        section.indicator = section.button:CreateTexture(nil, "OVERLAY")
        section.indicator:SetHeight(2)
        section.indicator:SetPoint("BOTTOMLEFT", section.button, "BOTTOMLEFT", 8, -2)
        section.indicator:SetPoint("BOTTOMRIGHT", section.button, "BOTTOMRIGHT", -8, -2)
        section.indicator:SetColorTexture(0.98, 0.73, 0.31)
        HighlightSection(section, false)
        if previous then
            section.button:SetPoint("LEFT", previous.button, "RIGHT", 6, 0)
        else
            section.button:SetPoint("TOPLEFT", content, "TOPLEFT", 6, -6)
        end
        scrollChild = CreateFrame("Frame", nil, fixed and content or scrollFrame, "InsetFrameTemplate")
        if fixed then
            scrollChild:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT")
            scrollChild:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT")
        else
            scrollChild:SetWidth(math.max(1, scrollFrame:GetWidth()))
        end
        scrollChild:Hide()
        section.body = scrollChild
        sections[#sections + 1] = section
        buildingSection = section
        yOffset = -5
    end

    -- Helper function to create header
    local function CreateHeader(text)
        if forever then
            CreateLedgerHeading(scrollChild, text, yOffset)
            yOffset = yOffset - 30
            return
        end
        local header = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        header:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, yOffset)
        header:SetPoint("RIGHT", scrollChild, "RIGHT", -10, 0)
        header:SetJustifyH("LEFT")
        header:SetWordWrap(true)
        header:SetText("|cffffcc00" .. text .. "|r")
        yOffset = yOffset - 25
        return header
    end

    -- Helper function to create checkbox
    local function CreateCheckbox(label, dbKey, nestedTable, nestedKey, anchor, x, keepRow)
        local name = "LockSmithProDashboardSetting" .. (dbKey or nestedKey)
        local checkbox = CreateFrame("CheckButton", name, scrollChild, "ChatConfigCheckButtonTemplate")
        checkbox:SetPoint("TOPLEFT", scrollChild, anchor or "TOPLEFT", x or 10, yOffset)

        -- Set text (checkbox template creates a Text fontstring)
        local textWidget = _G[checkbox:GetName() .. "Text"]
        if textWidget then
            textWidget:SetText(label)
        end

        local setting = dbKey or nestedKey
        local function SettingsTable()
            return nestedTable and LockSmithProDB[nestedTable] or LockSmithProDB
        end
        local function Refresh()
            checkbox:SetChecked(SettingsTable()[setting])
        end
        checkbox:SetScript("OnClick", function(self)
            SettingsTable()[setting] = self:GetChecked()
            if nestedTable == "adChannels" and refreshActiveAd then refreshActiveAd() end
        end)
        Refresh()
        if buildingSection then table.insert(buildingSection.refresh, Refresh) end

        if not keepRow then yOffset = yOffset - 25 end
        return checkbox
    end

    local function CreateField(name, key, onChanged)
        local height = forever and 24 or 60
        local function SaveText(self)
            LockSmithProDB[key] = self:GetText()
            if onChanged then onChanged() end
        end

        local box
        if forever then
            box = CreateFrame("EditBox", name, scrollChild, "InputBoxTemplate")
            box:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 15, yOffset)
            box:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -10, yOffset)
            box:SetHeight(height)
            box:SetAutoFocus(false)
            box:SetAltArrowKeyMode(false)
            box:SetText(LockSmithProDB[key] or "")
            box:HookScript("OnTextChanged", function(self, userInput)
                if userInput then SaveText(self) end
            end)
            LockSmithPro.UI:AddEditBoxFocusOutline(box)
        else
            box = CreateMultiLineEditBox(scrollChild, name, yOffset, height, LockSmithProDB[key], SaveText, scrollFrame)
        end
        if buildingSection then
            table.insert(buildingSection.refresh, function()
                local saved = LockSmithProDB[key] or ""
                if box:GetText() ~= saved then box:SetText(saved) end
            end)
        end
        yOffset = yOffset - height - 10
        return box
    end

    local function Label(text, font, height)
        local label = scrollChild:CreateFontString(nil, "OVERLAY", font)
        label:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, yOffset)
        label:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -10, yOffset)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(true)
        label:SetText(text)
        yOffset = yOffset - height
    end

    local function CreateGeneralSettings()
        CreateHeader(forever and "Sound and raid markers" or "UI & Sound")
        CreateCheckbox("Play Sound Effects", "playSoundEffects")
        CreateCheckbox("Auto-mark Self with Star (Party Leader)", "autoMarkSelf")
        CreateCheckbox("Auto-mark Customers with Raid Icons", "autoMarkCustomers")
        CreateCheckbox("Show Debug Logs in Chat", "debugChat")
        yOffset = yOffset - 10
    end

    BeginSection("Requests", 72, true)
    CreateHeader(forever and "Monitor chat from" or "Channel Monitoring")
    if forever then
        CreateCheckbox("Services", "monitorServices", nil, nil, "TOPLEFT", 10, true)
        CreateCheckbox("Trade", "monitorTrade", nil, nil, "TOP", 0)
        CreateCheckbox("General", "monitorGeneral", nil, nil, "TOPLEFT", 10, true)
        CreateCheckbox("Looking For Group", "monitorLFG", nil, nil, "TOP", 0)
        CreateCheckbox("Say", "monitorSay", nil, nil, "TOPLEFT", 10, true)
        CreateCheckbox("Whispers", "monitorWhisper", nil, nil, "TOP", 0)
    else
        CreateCheckbox("Monitor Trade Channel", "monitorTrade")
        CreateCheckbox("Monitor General Channel", "monitorGeneral")
        CreateCheckbox("Monitor LFG Channel", "monitorLFG")
        CreateCheckbox("Monitor Say Channel", "monitorSay")
        CreateCheckbox("Monitor Whispers", "monitorWhisper")
    end
    yOffset = yOffset - 10

    if not forever then CreateGeneralSettings() end

    -- Job Board Filters
    CreateHeader("Job Board Filters")

    Label("Match any of these phrases (comma-separated)", "GameFontNormalSmall", 22)
    CreateField("LockSmithProIncludeBox", "includeKeywords")
    Label("Ignore requests with any of these phrases (comma-separated)", "GameFontNormalSmall", 27)
    CreateField("LockSmithProExcludeBox", "excludeKeywords")
    yOffset = yOffset - 10

    -- Advertisement Settings
    BeginSection("Advertising", 92)
    local adSection = buildingSection
    CreateHeader(forever and "Current ad" or "Advertisement")

    Label("Message  ·  %SPELL_LINK% inserts Pick Lock", "GameFontNormalSmall", 18)
    local preview, budget
    local function UpdateAdPreview()
        if not preview then return end
        local message, bytes, _, characters = LockSmithPro.Advertisement:GetPreview()
        preview:SetText(message ~= "" and message or "Enter a message above.")
        local count = characters .. (characters == 1 and " character" or " characters")
        if bytes > 255 then
            budget:SetText(count .. "  ·  Too long to send")
            budget:SetTextColor(1, 0.4, 0.33)
        else
            budget:SetText(count)
            budget:SetTextColor(0.8, 0.76, 0.66)
        end
        if refreshActiveAd then refreshActiveAd() end
    end
    local adMsgBox = CreateField("LockSmithProAdMsgBox", "adMessage", UpdateAdPreview)

    local function RestoreDefault()
        local default = LockSmithPro.DefaultSettings.adMessage
        LockSmithProDB.adMessage = default
        adMsgBox:SetText(default)
        UpdateAdPreview()
    end

    local function CreateAdReminder()
        local checkbox = CreateCheckbox(forever and "Ad reminder" or "Enable Auto-Advertisement Timer",
            "adTimerEnabled", nil, nil, nil, nil, forever)
        checkbox:SetScript("OnClick", function(self)
            LockSmithProDB.adTimerEnabled = self:GetChecked()
            if LockSmithProDB.adTimerEnabled and LockSmithPro:IsRunning() then
                LockSmithPro.Advertisement:StartAdTimer()
            else
                LockSmithPro.Advertisement:StopAdTimer()
            end
        end)

        local timerContainer = CreateFrame("Frame", nil, scrollChild)
        local timerValue = timerContainer:CreateFontString(nil, "OVERLAY", forever and "GameFontHighlight" or "GameFontNormalLarge")
        if forever then
            local checkboxLabel = _G[checkbox:GetName() .. "Text"]
            timerContainer:SetPoint("LEFT", checkboxLabel, "RIGHT", 14, 0)
            timerContainer:SetSize(90, 24)
            timerValue:SetPoint("CENTER")
            timerValue:SetWidth(34)
            timerValue:SetJustifyH("CENTER")
            yOffset = yOffset - 31
        else
            timerContainer:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 14, yOffset - 10)
            timerContainer:SetSize(300, 30)
            local label = timerContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            label:SetPoint("LEFT")
            label:SetText("Timer Interval:")
            timerValue:SetPoint("RIGHT", timerContainer, "RIGHT", -46, 0)
            yOffset = yOffset - 50
        end

        local function RefreshTimerValue()
            local value = (LockSmithProDB.adTimerInterval or 60) .. "s"
            timerValue:SetText(forever and value or ("|cff00ff00" .. value .. "|r"))
        end
        RefreshTimerValue()
        if buildingSection then table.insert(buildingSection.refresh, RefreshTimerValue) end

        local function AddIntervalButton(text, delta, side, opposite, offset)
            local button = CreateFrame("Button", nil, timerContainer, forever and "UIPanelButtonTemplate" or "GameMenuButtonTemplate")
            button:SetSize(forever and 22 or 30, forever and 20 or 25)
            button:SetPoint(side, timerValue, opposite, offset, 0)
            button:SetText(text)
            button:SetScript("OnClick", function()
                local current = LockSmithProDB.adTimerInterval or 60
                LockSmithProDB.adTimerInterval = math.max(30, math.min(600, current + delta))
                RefreshTimerValue()
                if LockSmithProDB.adTimerEnabled and LockSmithPro:IsRunning() then
                    LockSmithPro.Advertisement:RestartTimer()
                end
            end)
        end
        local gap = forever and 4 or 10
        AddIntervalButton("-", -10, "RIGHT", "LEFT", -gap)
        AddIntervalButton("+", 10, "LEFT", "RIGHT", gap)
    end

    if forever then
        local default = MakePanelButton(scrollChild, "Restore default", 116, RestoreDefault)
        default:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -9, -6)
        Label("Destinations for Send Ad", "GameFontNormalSmall", 18)
        CreateCheckbox("Services", nil, "adChannels", "services", "TOPLEFT", 10, true)
        CreateCheckbox("Trade", nil, "adChannels", "trade", "TOP", -46, true)
        CreateCheckbox("General", nil, "adChannels", "general", "TOPRIGHT", -108)
        CreateCheckbox("LFG", nil, "adChannels", "lfg", "TOPLEFT", 10, true)
        CreateCheckbox("Yell", nil, "adChannels", "yell", "TOP", -46)
        budget = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        budget:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -12, yOffset)
        Label("Chat preview", "GameFontNormalSmall", 17)
        preview = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        preview:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 12, yOffset)
        preview:SetPoint("BOTTOMRIGHT", scrollChild, "TOPRIGHT", -12, yOffset - 53)
        preview:SetJustifyH("LEFT")
        preview:SetJustifyV("TOP")
        preview:SetWordWrap(true)
        yOffset = yOffset - 57
        table.insert(adSection.refresh, UpdateAdPreview)

        CreateAdReminder()
        CreateHeader("Saved ads")
        local rows = {}
        local refreshPresets
        local listTop = -yOffset
        local list = CreateFrame("Frame", nil, scrollChild)
        list:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, yOffset)
        list:SetPoint("TOPRIGHT", scrollChild, "TOPRIGHT", -10, yOffset)
        local rowSpacing = 29

        local function Reveal(top, bottom)
            local current = scrollFrame:GetVerticalScroll()
            local offset = bottom - scrollFrame:GetHeight()
            if offset > current then
                scrollFrame:SetVerticalScroll(math.min(offset, scrollFrame:GetVerticalScrollRange()))
            elseif top < current then
                scrollFrame:SetVerticalScroll(top)
            end
        end

        refreshActiveAd = function()
            local activeSlot = LockSmithPro.Advertisement:GetActivePreset()
            for slot, row in pairs(rows) do
                local active = slot == activeSlot
                row.highlight:SetShown(active)
                row.marker:SetShown(active)
            end
        end

        local deleteDialog = "LockSmithPro_DELETE_AD_PRESET"
        StaticPopupDialogs[deleteDialog] = {
            text = 'Delete saved ad "%s"?',
            button1 = "Delete",
            button2 = "Cancel",
            OnAccept = function(_, data)
                if LockSmithProDB.adPresets[data.slot] == data.preset
                    and LockSmithPro.Advertisement:DeletePreset(data.slot) then
                    refreshPresets(true)
                    if adSection.body:IsVisible() then
                        scrollFrame:UpdateScrollChildRect()
                        scrollFrame:SetVerticalScroll(math.min(scrollFrame:GetVerticalScroll(), scrollFrame:GetVerticalScrollRange()))
                    end
                end
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }

        local function CreatePresetRow(slot)
            local row = CreateFrame("Frame", nil, list)
            row:SetHeight(28)
            row.highlight = row:CreateTexture(nil, "BACKGROUND")
            row.highlight:SetAllPoints()
            row.highlight:SetColorTexture(0.88, 0.64, 0.25, 0.20)
            local marker = row:CreateTexture(nil, "BORDER")
            marker:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
            marker:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 2)
            marker:SetWidth(2)
            marker:SetColorTexture(1, 0.78, 0.35)
            row.marker = marker

            local function MoveButton(label, template, direction)
                local button = CreateFrame("Button", nil, row, template)
                button:SetSize(23, 21)
                button:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:SetText(label)
                    GameTooltip:Show()
                end)
                button:SetScript("OnLeave", function() GameTooltip:Hide() end)
                button:SetScript("OnClick", function()
                    local position = LockSmithPro.Advertisement:MovePreset(slot, direction)
                    if not position then return end
                    refreshPresets(true)
                    Reveal(listTop + (position - 1) * rowSpacing, listTop + position * rowSpacing)
                end)
                return button
            end
            row.up = MoveButton("Move preset up", "UIPanelScrollUpButtonTemplate", -1)
            row.up:SetPoint("LEFT", row, "LEFT", 5, 0)
            row.down = MoveButton("Move preset down", "UIPanelScrollDownButtonTemplate", 1)
            row.down:SetPoint("LEFT", row.up, "RIGHT", 2, 0)

            local name = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
            name:SetHeight(22)
            name:SetPoint("LEFT", row.down, "RIGHT", 8, 0)
            name:SetAutoFocus(false)
            name:SetMaxLetters(24)
            LockSmithPro.UI:AddEditBoxFocusOutline(name)
            name:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
            name:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            row.name = name
            row.delete = MakePanelButton(row, "×", 24, function()
                local preset = LockSmithProDB.adPresets[slot]
                if not preset then return end
                local label = preset.name or ("Preset " .. slot)
                StaticPopup_Show(deleteDialog, label:gsub("|", "||"), nil, {slot = slot, preset = preset})
            end)
            row.delete:SetPoint("RIGHT", row, "RIGHT", -1, 0)
            row.delete:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText("Delete preset")
                GameTooltip:Show()
            end)
            row.delete:SetScript("OnLeave", function() GameTooltip:Hide() end)
            row.load = MakePanelButton(row, "Load", 55, function()
                if LockSmithPro.Advertisement:LoadPreset(slot) then
                    SelectSection(adSection)
                end
            end)
            row.load:SetPoint("RIGHT", row.delete, "LEFT", -5, 0)
            row.save = MakePanelButton(row, "Save current", 101, function()
                LockSmithPro.Advertisement:SavePreset(slot, name:GetText())
                name:ClearFocus()
                refreshPresets()
            end)
            row.save:SetPoint("RIGHT", row.load, "LEFT", -5, 0)
            name:SetPoint("RIGHT", row.save, "LEFT", -12, 0)
            rows[slot] = row
            return row
        end
        local add = MakePanelButton(list, "+ Add preset", 104, function()
            LockSmithPro.Advertisement:AddPreset()
            refreshPresets()
            scrollFrame:UpdateScrollChildRect()
            local bottom = listTop + list:GetHeight()
            Reveal(bottom - 30, bottom + 5)
        end)
        add:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 2, 2)
        refreshPresets = function(keepNames)
            local slots = LockSmithPro.Advertisement:GetPresetSlots()
            for slot, row in pairs(rows) do
                if not LockSmithProDB.adPresets[slot] then row:Hide() end
            end
            for i, slot in ipairs(slots) do
                local existing = rows[slot]
                local row = existing or CreatePresetRow(slot)
                local preset = LockSmithProDB.adPresets[slot]
                row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * rowSpacing)
                row:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -(i - 1) * rowSpacing)
                if not keepNames or not existing or not existing:IsShown() then row.name:SetText(preset.name or ("Preset " .. slot)) end
                row.load:SetEnabled(preset ~= nil and preset.message ~= nil)
                row.up:SetEnabled(i > 1)
                row.down:SetEnabled(i < #slots)
                row:Show()
            end
            list:SetHeight(#slots * rowSpacing + 30)
            adSection.body:SetHeight(listTop + list:GetHeight() + 9)
            refreshActiveAd()
        end
        table.insert(adSection.refresh, refreshPresets)
        content.presetRows, content.presetPreview, content.presetBudget = rows, preview, budget
        content.addPreset = add
        refreshPresets()
        yOffset = 9 - adSection.body:GetHeight()
    else
        local setDefaultBtn = CreateFrame("Button", nil, scrollChild, "GameMenuButtonTemplate")
        setDefaultBtn:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 10, yOffset)
        setDefaultBtn:SetSize(120, 25)
        setDefaultBtn:SetText("Set Default")
        setDefaultBtn:SetScript("OnClick", RestoreDefault)
        yOffset = yOffset - 35
        Label("Send Advertisement To:", "GameFontNormal", 22)
        CreateCheckbox("Trade", nil, "adChannels", "trade")
        CreateCheckbox("General", nil, "adChannels", "general")
        CreateCheckbox("LFG", nil, "adChannels", "lfg")
        CreateCheckbox("Yell", nil, "adChannels", "yell")
        yOffset = yOffset - 5
        CreateAdReminder()
    end

    -- Auto-Response Settings
    BeginSection("Replies", 61)
    CreateHeader(forever and "Invitations and replies" or "Auto-Response")
    CreateCheckbox("Auto-invite on Whisper", "autoInviteWhisper")
    CreateCheckbox(forever and "Auto-invite matching requests" or "Auto-invite matching requests (when permitted by the client)", "autoInviteOnMatch")
    CreateCheckbox("Show Popup on Any Whisper", "popupOnAnyWhisper")
    CreateCheckbox("Low Skill Whisper", "lowSkillWhisper")
    yOffset = yOffset - 5

    Label("Message    ·    %CURRENT% and %REQUIRED%", "GameFontNormalSmall", 22)
    CreateField("LockSmithProLowSkillBox", "lowSkillMessage")

    CreateCheckbox("Thank-You Whisper (after tip)", "thankYouWhisper")
    yOffset = yOffset - 5

    Label("Message    ·    %TIP% inserts the amount", "GameFontNormalSmall", 22)
    CreateField("LockSmithProThankYouBox", "thankYouMessage")
    if forever then Label("Use /ls thank to open a pending thank-you in chat.", "GameFontHighlightSmall", 22) end

    if forever then
        BeginSection("Preferences", 86)
        CreateGeneralSettings()
        content.settingsSections = sections
        tabs.settings.onShow = function() SelectSection(activeSection or sections[1]) end
    end
    scrollChild:SetHeight(math.abs(yOffset) + 20)
    if forever then SelectSection(sections[1]) end
end
