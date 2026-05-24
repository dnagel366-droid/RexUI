-- ============================================================
-- RexUI_Config - Settings.lua
-- Rechter Einstellungsbereich der Konfiguration
-- ============================================================

local RexUI = _G["RexUI"]

if not RexUI or not RexUI.ConfigUI then
    return
end

local ConfigUI = RexUI.ConfigUI

local function CreateEditBox(parent, x, y, width, height, multiline)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width or 220, height or 28)
    box:SetPoint("TOPLEFT", x or 20, y or -100)
    box:SetAutoFocus(false)
    box:SetFontObject("GameFontNormal")
    box:SetTextInsets(8, 8, 6, 6)
    box:SetMultiLine(multiline == true)
    box:EnableMouse(true)

    if multiline then
        box:SetJustifyH("LEFT")
        box:SetJustifyV("TOP")
    end

    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })

    box:SetBackdropColor(0.08, 0.02, 0.12, 1)
    box:SetBackdropBorderColor(0.45, 0.12, 0.65, 0.90)
    box:SetTextColor(1, 1, 1, 1)

    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    return box
end

local function CreateLabel(parent, text, x, y)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", x or 20, y or -100)
    label:SetText(text or "")
    label:SetTextColor(RexUI:GetColor("text"))

    return label
end

-- ------------------------------------------------------------
-- EINSTELLUNGS PANEL
-- ------------------------------------------------------------

function ConfigUI:CreateSettingsPanel()

    local panel = CreateFrame("Frame", nil, self.Window, "BackdropTemplate")
    panel:SetSize(645, 520)
    panel:SetPoint("TOPRIGHT", -15, -60)

    RexUI:ApplyPanelStyle(panel)

panel:SetBackdropColor(0, 0, 0, 0)

panel:SetBackdropBorderColor(
    0.45,
    0.12,
    0.65,
    0.90
)

    self.Window.SettingsPanel = panel
end

-- ------------------------------------------------------------
-- INHALT LEEREN
-- ------------------------------------------------------------

function ConfigUI:ClearSettings()

    local panel = self.Window.SettingsPanel
    if not panel then return end

    if panel.ScrollFrame then
        panel.ScrollFrame:Hide()
        panel.ScrollFrame:SetParent(nil)
        panel.ScrollFrame = nil
    end

    if panel.Content then
        panel.Content:Hide()
        panel.Content:SetParent(nil)
        panel.Content = nil
    end
end

-- ------------------------------------------------------------
-- TITEL ERSTELLEN
-- ------------------------------------------------------------

function ConfigUI:CreateSettingsTitle(parent, text)

    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -20)
    title:SetText(text)
    title:SetTextColor(
    0.85,
    0.25,
    1.00,
    1
)

    return title
end

-- ------------------------------------------------------------
-- EINSTELLUNGEN AKTUALISIEREN
-- ------------------------------------------------------------

function ConfigUI:UpdateSettings(category)

    self:ClearSettings()

    local panel = self.Window.SettingsPanel
    if not panel then return end

    local profile = RexUI:GetProfile()
    if not profile then return end

    profile.general = profile.general or {}
    profile.comfort = profile.comfort or {}

    local scrollFrame, content = self:CreateScrollFrame(panel)

    content:SetWidth(600)
    content:SetHeight(900)

    panel.ScrollFrame = scrollFrame
    panel.Content = content

    category = category or "Allgemein"

    self:CreateSettingsTitle(content, category)

    if category == "Allgemein" then

        self:CreateDescription(
            content,
            "Grundlegende Einstellungen für RexUI.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

self:CreateButton(
    content,
     "UI entsperren / sperren",
    20,
    -120,
    220,
    32,
    function()

        if RexUI.ToggleUnlock then
            RexUI:ToggleUnlock()
        end
    end
)

self:CreateButton(
    content,
    "Blizzard EditMode öffnen",
    20,
    -165,
    220,
    32,
    function()

        if EditModeManagerFrame then

            ShowUIPanel(EditModeManagerFrame)

        end
    end
)

self:CreateCheckbox(
    content,
    "Minimap Button anzeigen",
    20,
    -225,
    profile.general.minimapButton == true,
    function(value)

        profile.general.minimapButton = value

        RexUI:PrintMessage(
            "Minimap Button anzeigen: "
            .. tostring(value)
        )
    end
)

self:CreateButton(
    content,
    "RexUI zurücksetzen",
    20,
    -285,
    220,
    32,
    function()

        StaticPopup_Show("REXUI_RESET")
    end
)

        return
		
    end
	

	-- ========================================================
    -- ACTIONBARS
    -- ========================================================

    if category == "Actionbars" then

        ConfigUI.selectedBar =
            ConfigUI.selectedBar
            or "Bar1"

        local AB = _G["RexUI"] and _G["RexUI"].ActionBars
        local MM = _G["RexUI"] and _G["RexUI"].MicroMenu
        local isMicroMenu = ConfigUI.selectedBar == "MicroMenu"

        if not isMicroMenu and not AB then
            self:CreateDescription(
                content,
                "ActionBars nicht geladen.",
                20,
                -55
            )
            return
        end

        local config
        if isMicroMenu then
            profile.microMenu = profile.microMenu or {}
            config = (MM and MM.GetConfig and MM:GetConfig()) or profile.microMenu
            if not config then return end
        else
            config = AB:GetConfig(ConfigUI.selectedBar)
            if not config then return end
        end

        self:CreateDescription(
            content,
            isMicroMenu and "Konfiguration der RexUI Micro-Menueleiste." or "Konfiguration der RexUI Actionbars.",
            20,
            -55
        )

        self:CreateDivider(
            content,
            20,
            -90,
            540
        )

        -- ----------------------------------------------------
        -- BAR BUTTONS
        -- ----------------------------------------------------

        local bars = {
            "Bar1",
            "Bar2",
            "Bar3",
            "Bar4",
            "Bar5",
            "Bar6",
            "Bar7",
            "Bar8",
            "PetBar",
			"StanceBar",
			"MicroMenu",
        }

        local startX = 20
        local startY = -120

        local buttonWidth = 120
        local buttonHeight = 28

        local spacing = 10

        for index, barName in ipairs(bars) do

            local row =
                math.floor((index - 1) / 3)

            local col =
                (index - 1) % 3

            local x =
                startX
                + (col * (buttonWidth + spacing))

            local y =
                startY
                - (row * 40)

            self:CreateButton(
                content,
                barName,
                x,
                y,
                buttonWidth,
                buttonHeight,
                function()

                    ConfigUI.selectedBar =
                        barName

                    ConfigUI:UpdateSettings(
                        "Actionbars"
                    )
                end
            )
        end

        -- ----------------------------------------------------
        -- SELECTED BAR TITLE
        -- ----------------------------------------------------

        local title =
            content:CreateFontString(
                nil,
                "OVERLAY",
                "GameFontNormalLarge"
            )

        title:SetPoint(
            "TOPLEFT",
            20,
            -310
        )

        title:SetText(
            ConfigUI.selectedBar
        )

        title:SetTextColor(
            RexUI:GetColor("highlight")
        )

        -- ----------------------------------------------------
        -- DIVIDER
        -- ----------------------------------------------------

        self:CreateDivider(
            content,
            20,
            -340,
            540
        )

        -- ----------------------------------------------------
        -- MICRO MENU CONTROLS
        -- ----------------------------------------------------

        if ConfigUI.selectedBar == "MicroMenu" then

            profile.microMenu =
                profile.microMenu or {}

            local function save(key, value)
                profile.microMenu[key] = value
                if MM and MM.Update then
                    MM:Update()
                end
            end

            self:CreateCheckbox(
                content,
                "Micro Menu aktivieren",
                20,
                -370,
                config.enabled ~= false,
                function(value)
                    save("enabled", value)
                end
            )

            self:CreateButton(
                content,
                "Blizzard Edit-Mode öffnen",
                20,
                -420,
                200,
                30,
                function()
                    if _G.EditModeManagerFrame then
                        _G.EditModeManagerFrame:Show()
                    end
                end
            )

            return
        end

        -- ----------------------------------------------------
        -- ENABLE
        -- ----------------------------------------------------

        self:CreateCheckbox(
            content,
            "Bar aktivieren",
            20,
            -370,
            config.enabled ~= false,
            function(value)

                -- Direkt auf AB.Config schreiben, nicht auf
                -- die lokale config-Kopie von GetConfig()
                AB.Config[ConfigUI.selectedBar] =
                    AB.Config[ConfigUI.selectedBar] or {}

                AB.Config[ConfigUI.selectedBar].enabled = value

                profile.actionbars =
                profile.actionbars or {}

                profile.actionbars[ConfigUI.selectedBar] =
                    profile.actionbars[ConfigUI.selectedBar] or {}

                profile.actionbars[ConfigUI.selectedBar].enabled =
                    value

                if AB.UpdateBar then
                    AB:UpdateBar(ConfigUI.selectedBar)
                end
            end
        )
		
-- ----------------------------------------------------
-- MOUSEOVER
-- ----------------------------------------------------

self:CreateCheckbox(
    content,
    "Mouseover",
    20,
    -405,
    config.mouseover == true,
    function(value)

        AB.Config[ConfigUI.selectedBar] = AB.Config[ConfigUI.selectedBar] or {}
        AB.Config[ConfigUI.selectedBar].mouseover = value
		
		profile.actionbars =
		profile.actionbars or {}

		profile.actionbars[ConfigUI.selectedBar] =
		profile.actionbars[ConfigUI.selectedBar] or {}

	profile.actionbars[ConfigUI.selectedBar].mouseover =
    value

        local bar = AB.Bars[ConfigUI.selectedBar]
        if not bar then return end

        if value then
            if AB.Mouseover and AB.Mouseover.Apply then
                AB.Mouseover:Apply(bar)
            end
        else
            if AB.Mouseover and AB.Mouseover.Remove then
                AB.Mouseover:Remove(bar)
            end
        end
    end
)


self:CreateCheckbox(
    content,
    "Vertikal",
    220,
    -405,
    config.vertical == true,
    function(value)
        AB.Config[ConfigUI.selectedBar] = AB.Config[ConfigUI.selectedBar] or {}
        AB.Config[ConfigUI.selectedBar].vertical = value

        profile.actionbars = profile.actionbars or {}
        profile.actionbars[ConfigUI.selectedBar] = profile.actionbars[ConfigUI.selectedBar] or {}
        profile.actionbars[ConfigUI.selectedBar].vertical = value

        if AB.UpdateBar then
            AB:UpdateBar(ConfigUI.selectedBar)
        end
    end
)


        -- ----------------------------------------------------
        -- BUTTONS
        -- ----------------------------------------------------

        self:CreateSlider(
            content,
            "Buttons",
            20,
            -470,
            1,
            12,
            config.buttons,
            1,
            function(value)

    AB.Config[ConfigUI.selectedBar] =
        AB.Config[ConfigUI.selectedBar] or {}

    AB.Config[ConfigUI.selectedBar].slots =
        math.floor(value)

    AB.Config[ConfigUI.selectedBar].buttons =
        math.floor(value)

    profile.actionbars =
        profile.actionbars or {}

    profile.actionbars[ConfigUI.selectedBar] =
        profile.actionbars[ConfigUI.selectedBar] or {}

    profile.actionbars[ConfigUI.selectedBar].slots =
        math.floor(value)

    profile.actionbars[ConfigUI.selectedBar].buttons =
        math.floor(value)

    if AB.UpdateBar then
        AB:UpdateBar(ConfigUI.selectedBar)
    end
end
        )

        self:CreateSlider(
            content,
            "Buttongrösse",
            20,
            -540,
            20,
            60,
            config.buttonSize,
            1,
function(value)

    AB.Config[ConfigUI.selectedBar] =
        AB.Config[ConfigUI.selectedBar] or {}

    AB.Config[ConfigUI.selectedBar].buttonSize =
        math.floor(value)

    profile.actionbars =
        profile.actionbars or {}

    profile.actionbars[ConfigUI.selectedBar] =
        profile.actionbars[ConfigUI.selectedBar] or {}

    profile.actionbars[ConfigUI.selectedBar].buttonSize =
        math.floor(value)

    if AB.UpdateBar then
        AB:UpdateBar(ConfigUI.selectedBar)
    end
end
        )

        self:CreateSlider(
            content,
            "Abstand",
            20,
            -610,
            0,
            20,
            config.spacing,
            1,
            function(value)

    AB.Config[ConfigUI.selectedBar] =
        AB.Config[ConfigUI.selectedBar] or {}

    AB.Config[ConfigUI.selectedBar].spacing =
        math.floor(value)

    profile.actionbars =
        profile.actionbars or {}

    profile.actionbars[ConfigUI.selectedBar] =
        profile.actionbars[ConfigUI.selectedBar] or {}

    profile.actionbars[ConfigUI.selectedBar].spacing =
        math.floor(value)

    if AB.UpdateBar then
        AB:UpdateBar(ConfigUI.selectedBar)
    end
end
        )

        self:CreateSlider(
            content,
            "Skalierung",
            20,
            -680,
            0.5,
            2,
            config.scale,
            0.05,
            function(value)
                AB.Config[ConfigUI.selectedBar] = AB.Config[ConfigUI.selectedBar] or {}
                AB.Config[ConfigUI.selectedBar].scale = value
				profile.actionbars =
    profile.actionbars or {}

profile.actionbars[ConfigUI.selectedBar] =
    profile.actionbars[ConfigUI.selectedBar] or {}

profile.actionbars[ConfigUI.selectedBar].scale =
    value
                if AB.UpdateBar then AB:UpdateBar(ConfigUI.selectedBar) end
            end
        )

        self:CreateSlider(
            content,
            "Reihen",
            20,
            -750,
            1,
            12,
            config.rows,
            1,
            function(value)
                AB.Config[ConfigUI.selectedBar] = AB.Config[ConfigUI.selectedBar] or {}
                AB.Config[ConfigUI.selectedBar].rows = math.floor(value)
				profile.actionbars =
    profile.actionbars or {}

profile.actionbars[ConfigUI.selectedBar] =
    profile.actionbars[ConfigUI.selectedBar] or {}

profile.actionbars[ConfigUI.selectedBar].rows =
    math.floor(value)
                if AB.UpdateBar then AB:UpdateBar(ConfigUI.selectedBar) end
            end
        )

        return
    end

    if category == "Taschen" then

        profile.bags = profile.bags or {}
        local bagCfg = profile.bags

        local function save(key, value)
            profile.bags[key] = value
        end

        local B = RexUI.Bags

        self:CreateHeader(content, "Taschen-Optionen", 20, -55)
        self:CreateDivider(content, 20, -85, 540)

        self:CreateSlider(
            content, "Skalierung",
            20, -120,
            0.5, 2, bagCfg.scale or 1, 0.05,
            function(v) save("scale", v) if B and B.Refresh then B:Refresh() end end
        )

        return
    end

    if category == "Blizzard Skin" then

        profile.blizzardSkin =
            profile.blizzardSkin or {}

        local skin =
            profile.blizzardSkin

        local function save(key, value)
            skin[key] = value

            if RexUI.BlizzardSkin
            and RexUI.BlizzardSkin.Refresh then
                RexUI.BlizzardSkin:Refresh()
            end
        end

        self:CreateDescription(
            content,
            "Gezielte RexUI-Skins für sichere Blizzard-Fenster.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

        self:CreateCheckbox(
            content,
            "Blizzard Skin aktivieren",
            20,
            -120,
            skin.enabled ~= false,
            function(value)
                save("enabled", value)
            end
        )

        self:CreateCheckbox(
            content,
            "ESC-Menue stylen",
            20,
            -165,
            skin.gameMenu ~= false,
            function(value)
                save("gameMenu", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Tooltips stylen",
            20,
            -205,
            skin.tooltips ~= false,
            function(value)
                save("tooltips", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Popups stylen",
            20,
            -245,
            skin.staticPopups ~= false,
            function(value)
                save("staticPopups", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Kontextmenues stylen",
            20,
            -285,
            skin.dropdownMenus ~= false,
            function(value)
                save("dropdownMenus", value)
            end
        )

        self:CreateCheckbox(
            content,
            "LFG-Queue-Popups stylen",
            20,
            -320,
            skin.lfgQueue ~= false,
            function(value)
                save("lfgQueue", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Quick-Keybind-Popup stylen",
            20,
            -355,
            skin.keybind ~= false,
            function(value)
                save("keybind", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Great Vault stylen",
            20,
            -390,
            skin.greatVault ~= false,
            function(value)
                save("greatVault", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Charakterfenster stylen",
            20,
            -425,
            skin.characterSheet ~= false,
            function(value)
                save("characterSheet", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Inspektionsfenster stylen",
            20,
            -460,
            skin.inspect ~= false,
            function(value)
                save("inspect", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Freundesliste stylen",
            20,
            -495,
            skin.friends ~= false,
            function(value)
                save("friends", value)
            end
        )

        self:CreateDivider(content, 20, -545, 540)

        self:CreateDescription(
            content,
            "Hinweis: Abschalten entfernt neue Skins nach Reload vollstaendig. Bereits offene Fenster können bis zum naechsten Öffnen so bleiben.",
            20,
            -580
        )

        return
    end

    if category == "Minimap" then

        profile.minimap = profile.minimap or {}

        local cfg = profile.minimap
        local MM = _G["RexUI"] and _G["RexUI"].Minimap

        local function save(key, value)
            cfg[key] = value
            if MM and MM.Update then
                MM:Update()
            end
        end

        self:CreateDescription(
            content,
            "Einstellungen für die RexUI-Minimap.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

        self:CreateCheckbox(
            content,
            "Minimap aktivieren",
            20,
            -120,
            cfg.enabled ~= false,
            function(value)
                save("enabled", value)
            end
        )

        self:CreateSlider(
            content,
            "Größe",
            20,
            -175,
            100,
            400,
            cfg.size or 160,
            5,
            function(value)
                save("size", math.floor(value))
            end
        )

        self:CreateSlider(
            content,
            "Randstärke",
            20,
            -250,
            0,
            4,
            cfg.borderSize or 1,
            1,
            function(value)
                save("borderSize", math.floor(value))
            end
        )

        self:CreateDivider(content, 20, -320, 540)

        self:CreateHeader(content, "Anzeige", 20, -350)

        self:CreateCheckbox(
            content,
            "Uhr anzeigen",
            20,
            -385,
            cfg.showClock ~= false,
            function(value)
                save("showClock", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Ortsname anzeigen",
            20,
            -425,
            cfg.showLocation ~= false,
            function(value)
                save("showLocation", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Scrollen zum Zoomen",
            20,
            -465,
            cfg.scrollZoom ~= false,
            function(value)
                save("scrollZoom", value)
            end
        )

        self:CreateDivider(content, 20, -520, 540)

        self:CreateHeader(content, "Indikatoren ausblenden", 20, -550)

        self:CreateCheckbox(
            content,
            "Tracking verstecken",
            20,
            -585,
            cfg.hideTracking == true,
            function(value)
                save("hideTracking", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Kalender verstecken",
            20,
            -625,
            cfg.hideCalendar == true,
            function(value)
                save("hideCalendar", value)
            end
        )

        self:CreateCheckbox(
            content,
            "Post verstecken",
            20,
            -665,
            cfg.hideMail == true,
            function(value)
                save("hideMail", value)
            end
        )

        self:CreateDivider(content, 20, -720, 540)

        self:CreateSlider(
            content,
            "Queue-Auge Skalierung",
            20,
            -755,
            50,
            300,
            (cfg.queueScale or 1) * 100,
            10,
            function(value)
                save("queueScale", value / 100)
                if MM and MM.Update then MM:Update() end
            end
        )

        return
    end

    if category == "Chat" then

        profile.blizzardSkin = profile.blizzardSkin or {}
        profile.blizzardSkin.chat = profile.blizzardSkin.chat or {}
        local chatCfg = profile.blizzardSkin.chat

        local function saveChat(key, value)
            profile.blizzardSkin.chat[key] = value
            if RexUI.BlizzardSkin and RexUI.BlizzardSkin.Refresh then
                RexUI.BlizzardSkin:Refresh()
            end
        end

        self:CreateHeader(content, "Chat-Optionen", 20, -55)
        self:CreateDivider(content, 20, -85, 540)

        self:CreateCheckbox(
            content, "Chat-Skin aktivieren",
            20, -120,
            chatCfg.enabled ~= false,
            function(v) saveChat("enabled", v) end
        )

        self:CreateDivider(content, 20, -175, 540)

        self:CreateHeader(content, "Durchsichtigkeit", 20, -205)

        self:CreateSlider(
            content, "Chat-Hintergrund",
            20, -240,
            0, 1, chatCfg.bgAlpha or 0.70, 0.05,
            function(v) saveChat("bgAlpha", v) end
        )

        self:CreateSlider(
            content, "Texteingabe-Hintergrund",
            20, -315,
            0, 1, chatCfg.ebAlpha or 0.50, 0.05,
            function(v) saveChat("ebAlpha", v) end
        )

        return
    end

    if category == "Profile" then

        local currentProfile = RexUI:GetCurrentProfile() or "Default"

        self:CreateDescription(
            content,
            "Profile speichern RexUI-Einstellungen pro Charakter. UI-Skalierung bleibt bei Blizzard.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

        local nameBox = CreateEditBox(content, 20, -135, 260, 28, false)
        nameBox:SetText("")

        self:CreateButton(content, "Neu als Kopie", 310, -135, 140, 30, function()
            local ok, message = RexUI:CreateProfile(nameBox:GetText(), true)
            RexUI:PrintMessage(message or (ok and "Profil erstellt." or "Profil konnte nicht erstellt werden."))
            ConfigUI:UpdateSettings("Profile")
        end)

        local y = -210
        local profiles = RexUI:GetProfileList()

        self:CreateDivider(content, 20, -175, 540)

        for _, profileName in ipairs(profiles or {}) do
            if profileName ~= "Default" then
                local label = profileName
                if profileName == currentProfile then
                    label = "* " .. label
                end

                self:CreateButton(content, label, 20, y, 190, 28, function()
                    RexUI:SetProfile(profileName)
                end)

                self:CreateButton(content, "Kopieren", 225, y, 100, 28, function()
                    RexUI:CopyProfile(profileName)
                end)

                self:CreateButton(content, "Löschen", 340, y, 100, 28, function()
                    local ok, message = RexUI:DeleteProfile(profileName)
                    RexUI:PrintMessage(message or (ok and "Profil gelöscht." or "Profil konnte nicht gelöscht werden."))
                    ConfigUI:UpdateSettings("Profile")
                end)

                y = y - 36
            end
        end

        return
    end

    if category == "Import / Export" then

        self:CreateDescription(
            content,
            "Exportiere das aktive Profil oder importiere einen RexUI-Profilstring. UI-Skalierung wird nicht exportiert.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

        CreateLabel(content, "Export-String", 20, -118)
        local exportBox = CreateEditBox(content, 20, -145, 540, 28, false)
        exportBox:SetText("")

        local function SelectExportString()
            exportBox:SetFocus()
            exportBox:SetCursorPosition(0)
            exportBox:HighlightText(0, -1)

            if C_Timer and C_Timer.After then
                C_Timer.After(0, function()
                    if exportBox and exportBox:IsShown() then
                        exportBox:SetFocus()
                        exportBox:SetCursorPosition(0)
                        exportBox:HighlightText(0, -1)
                    end
                end)
            end
        end

        self:CreateButton(content, "Aktives Profil exportieren", 20, -190, 220, 32, function()
            local exportString, message = RexUI:ExportProfile()
            if exportString then
                exportBox:SetText(exportString)
                SelectExportString()
                RexUI:PrintMessage("Profil exportiert. Strg+C kopiert den markierten String.")
            else
                RexUI:PrintMessage(message or "Export fehlgeschlagen.")
            end
        end)

        CreateLabel(content, "Import-Profilname", 20, -255)
        local importNameBox = CreateEditBox(content, 20, -280, 260, 28, false)
        importNameBox:SetText("")

        self:CreateDescription(
            content,
            "Name fuer das importierte Profil eintragen. So wird kein Export-Name wie Default uebernommen.",
            20,
            -318
        )

        CreateLabel(content, "Import-String", 20, -365)
        local importBox = CreateEditBox(content, 20, -390, 540, 150, true)
        importBox:SetText("")

        self:CreateButton(content, "Profil importieren", 20, -560, 170, 32, function()
            local ok, message = RexUI:ImportProfile(importBox:GetText(), importNameBox:GetText())
            if ok then
                RexUI:PrintMessage("Profil importiert: " .. tostring(message))
            else
                RexUI:PrintMessage(message or "Import fehlgeschlagen.")
            end
        end)

        return
    end

    if category == "Komfort" then

        self:CreateDescription(
            content,
            "Praktische Komfortfunktionen für den Alltag.",
            20,
            -55
        )

        self:CreateDivider(content, 20, -90, 540)

        self:CreateCheckbox(
            content,
            "Automatische Reparatur",
            20,
            -120,
            profile.comfort.autoRepair == true,
            function(value)
                profile.comfort.autoRepair = value
                RexUI:PrintMessage("Automatische Reparatur: " .. tostring(value))
            end
        )

        self:CreateCheckbox(
            content,
            "Graue Gegenstände verkaufen",
            20,
            -160,
            profile.comfort.sellJunk == true,
            function(value)
                profile.comfort.sellJunk = value
                RexUI:PrintMessage("Graue Gegenstände verkaufen: " .. tostring(value))
            end
        )

        self:CreateCheckbox(
            content,
            "Cinematics überspringen",
            20,
            -200,
            profile.comfort.skipCinematics == true,
            function(value)
                profile.comfort.skipCinematics = value
                RexUI:PrintMessage("Cinematics überspringen: " .. tostring(value))
            end
        )

        self:CreateCheckbox(
            content,
            "Talking Head ausblenden",
            20,
            -240,
            profile.comfort.hideTalkingHead == true,
            function(value)
                profile.comfort.hideTalkingHead = value
                RexUI:PrintMessage("Talking Head ausblenden: " .. tostring(value))
            end
        )

        self:CreateCheckbox(
            content,
            "Keystone automatisch einsetzen",
            20,
            -280,
            profile.comfort.autoInsertKeystone == true,
            function(value)
                profile.comfort.autoInsertKeystone = value
                RexUI:PrintMessage("Keystone automatisch einsetzen: " .. tostring(value))
            end
        )

        self:CreateCheckbox(
            content,
            "Actionbars sperren",
            20,
            -320,
            profile.comfort.actionbarLock ~= false,
            function(value)
                profile.comfort.actionbarLock = value

                local AB = RexUI.ActionBars
                if AB and AB.SetActionbarLocked then
                    AB:SetActionbarLocked(value)
                end

                RexUI:PrintMessage("Actionbars gesperrt: " .. tostring(value))
            end
        )

        self:CreateDivider(content, 20, -365, 540)

        local mode = profile.comfort.combatLogMode or "OFF"
        local modeText = "Aus"

        if mode == "RAID" then
            modeText = "Raid"
        elseif mode == "MPLUS" then
            modeText = "Mythic+"
        elseif mode == "BOTH" then
            modeText = "Raid + Mythic+"
        end

        self:CreateButton(
            content,
            "Kampflog: " .. modeText,
            20,
            -395,
            240,
            32,
            function()
                local currentMode = profile.comfort.combatLogMode or "OFF"

                if currentMode == "OFF" then
                    currentMode = "RAID"
                elseif currentMode == "RAID" then
                    currentMode = "MPLUS"
                elseif currentMode == "MPLUS" then
                    currentMode = "BOTH"
                else
                    currentMode = "OFF"
                end

                profile.comfort.combatLogMode = currentMode
                ConfigUI:UpdateSettings("Komfort")
            end
        )

        return
    end
end

