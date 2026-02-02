-- このアドオンのすべての機能をまとめるテーブル
local addon = {}

-- UI要素を保持するテーブル
local ui = {}

-- ファイルパス設定
local WIDGET_INPUT_PATH = "JPEN_Translator/to_translate_widget.txt"
local WIDGET_OUTPUT_PATH = "JPEN_Translator/translated_widget.txt"

-- Base64デコード関数
function dec(data)
    local b='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    data = string.gsub(data, '[^'..b..'=]', '')
    return (data:gsub('.', function(x)
        if (x == '=') then return '' end
        local r,f='',(b:find(x)-1)
        for i=6,1,-1 do r=r..(f%2^i-f%2^(i-1)>0 and '1' or '0') end
        return r;
    end):gsub('%d%d%d?%d?%d?%d?%d?%d?', function(x)
        if (#x ~= 8) then return '' end
        local c=0
        for i=1,8 do c=c+(x:sub(i,i)=='1' and 2^(8-i) or 0) end
        return string.char(c)
    end))
end

-- 翻訳結果をチェックして表示する、唯一の関数
local function displayTranslationResult()
    local result = api.File:Read(WIDGET_OUTPUT_PATH)
    
    if result and result.translated_text and result.translated_text ~= "" then
        if ui.outputBox then
            local decoded_text = dec(result.translated_text)
            ui.outputBox:SetText(decoded_text)
        end
    else
        -- 読み込めなかった場合、そのことを表示する
        if ui.outputBox then
            ui.outputBox:SetText("（翻訳結果の読み込みに失敗しました）")
        end
    end

    -- 処理の成否に関わらず、ボタンを元に戻す
    if ui.translateButton then
        ui.translateButton:SetText("翻訳")
        ui.translateButton:Enable(true)
    end
end

-- 「翻訳」ボタンがクリックされたときの処理
local function OnTranslateClick()
    -- 既に処理中なら何もしない
    if ui.translateButton and not ui.translateButton:IsEnabled() then
        return
    end

    local textToTranslate = ui.inputBox:GetText()
    if textToTranslate and textToTranslate ~= "" then
        -- ボタンを「翻訳中」にする
        ui.translateButton:SetText("翻訳中...")
        ui.translateButton:Enable(false)
        
        -- ファイルに書き出す
        local dataToWrite = { text_to_translate = textToTranslate }
        api.File:Write(WIDGET_INPUT_PATH, dataToWrite)

        -- ★★★ 新仕様: 2秒後 (2000ms) に結果をチェックする ★★★
        api:DoIn(1000, displayTranslationResult)

    else
        if ui.outputBox then ui.outputBox:SetText("") end
    end
end

-- 実際のUI作成処理を行う関数
local function CreateAndShowWindow()
    if ui.window then return end
    ui.window = api.Interface:CreateWindow("JPEN_Translator_Window", "日本語 -> 英語 翻訳")
    if not ui.window then return end
    ui.window:SetWidth(400)
    ui.window:SetHeight(250)
    ui.window:AddAnchor("CENTER", "UIParent", "CENTER", 0, 0)
    ui.inputBox = W_CTRL.CreateMultiLineEdit("jpen_input", ui.window)
    ui.inputBox:SetExtent(380, 80)
    ui.inputBox:AddAnchor("TOPLEFT", ui.window, "TOPLEFT", 10, 40)
    ui.translateButton = api.Interface:CreateWidget('button', "jpen_button", ui.window, true)
    api.Interface:ApplyButtonSkin(ui.translateButton, BUTTON_BASIC.DEFAULT)
    ui.translateButton:SetExtent(100, 30)
    ui.translateButton:AddAnchor("TOP", ui.inputBox, "BOTTOM", 0, 5)
    ui.translateButton:AddAnchor("CENTER_X", ui.window, "CENTER_X", 0, 0)
    ui.translateButton:SetHandler("OnClick", OnTranslateClick)
    ui.translateButton:SetText("翻訳")
    ui.outputBox = W_CTRL.CreateMultiLineEdit("jpen_output", ui.window)
    ui.outputBox:SetExtent(380, 80)
    ui.outputBox:AddAnchor("TOP", ui.translateButton, "BOTTOM", 0, 5)
    ui.outputBox:AddAnchor("CENTER_X", ui.window, "CENTER_X", 0, 0)
    function ui.window:OnHide()
        ui.window = nil
    end
    ui.window:SetHandler("OnHide", ui.window.OnHide)
    ui.window:Show(true)
end

-- UIの表示/非表示を切り替える関数
local function ToggleWindow()
    if not ui.window then
        CreateAndShowWindow()
    else
        if ui.window:IsShown() then ui.window:Show(false) else ui.window:Show(true) end
    end
end

-- アドオンがロードされたときに呼び出される関数
function addon.OnLoad()
    -- 初回起動時にファイルがなければ作成する
    local saveFile = api.File:Read(WIDGET_OUTPUT_PATH)
    if not saveFile then
        api.File:Write(WIDGET_OUTPUT_PATH, {})
    end

    ui.toggleButton = api.Interface:CreateWidget('button', 'jpen_toggle_button', "UIParent", true)
    ui.toggleButton:SetText("翻訳機")
    ui.toggleButton:SetExtent(100, 30)
    api.Interface:ApplyButtonSkin(ui.toggleButton, BUTTON_BASIC.DEFAULT)
    ui.toggleButton:AddAnchor("TOPRIGHT", "UIParent", "TOPRIGHT", -150, 150)
    ui.toggleButton:SetHandler("OnClick", ToggleWindow)
    ui.toggleButton:Show(true)
    
    -- OnUpdateによる常時監視は不要になったため、登録しない
    -- api.On("UPDATE", OnUpdate)

    api.Log:Info("JPEN_Translator: Loaded. Click the '翻訳機' button to toggle.")
end

-- アドオンがアンロードされたときに呼び出される関数
function addon.OnUnload()
    -- OnUpdateを登録していないので、解除も不要
end

-- アドオンの定義情報を返す
return {
    name = "JPEN Translator",
    desc = "Translates Japanese to English via an external script.",
    author = "gakkun & Gemini",
    version = "31.0 (2-Second Delay)",
    OnLoad = addon.OnLoad,
    OnUnload = addon.OnUnload
}

