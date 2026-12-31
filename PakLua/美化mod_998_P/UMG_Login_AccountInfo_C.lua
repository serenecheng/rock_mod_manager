-- [S6 重建] UMG_Login_AccountInfo_C — 按 S6 运行时函数逐一重建, UID/水印中性化
-- 来源: 运行时转录 14 个方法重建 (upvalue 名已还原), S5 头部结构沿用
local UMG_Login_AccountInfo_C = _G.NRCPanelBase:Extend("UMG_Login_AccountInfo_C")
local UpdateUIModuleEvent = require("NewRoco.Modules.System.UpdateUIModule.UpdateUIModuleEvent")
local SystemSettingModuleEvent = require("NewRoco.Modules.System.SystemSetting.SystemSettingModuleEvent")
local DarkWatermark = require("NewRoco.Modules.System.UpdateUIModule.DarkWatermark")

function UMG_Login_AccountInfo_C:Initialize()
end

function UMG_Login_AccountInfo_C:OnConstruct()
  self.Marks = {}
  self:OnAddEventListener()
  -- [mod] UID 自定义: 轮询 UidText.txt, 非空=显示自定义内容, 空=隐藏
  self._uid_cur = nil
  local widget = self
  local function CFGP()
    return (_G.ROCO_CFG_DIR or ((type(os) == "table" and type(os.getenv) == "function" and os.getenv("USERPROFILE") or "C:/Users/WindH") .. "/Desktop/rocomods/example/config")) .. "/UidText.txt"
  end
  if _G.UpdateManager and type(_G.UpdateManager.Register) == "function" then
    local pump = {}
    local n = 0
    function pump:OnTick(dt)
      n = n + 1
      if 0 ~= n % 30 then
        return
      end
      pcall(function()
        local txt = ""
        local ferr = nil
        local f = io.open(CFGP(), "r")
        if f then
          txt = f:read("*l") or ""
          f:close()
        else
          ferr = "open-fail"
        end
        txt = txt:gsub("^%s*", ""):gsub("%s+$", "")
        txt = txt:match("^uid_text%s*=%s*(.-)%s*$") or txt
        if n == 30 then
          local df = io.open((type(os) == "table" and type(os.getenv) == "function" and os.getenv("USERPROFILE") or "C:/Users/WindH") .. "/Desktop/rocomods/example/log/uidpump.txt", "w")
          if df then
            df:write("read=" .. txt .. " err=" .. tostring(ferr) .. " applied=" .. tostring(widget._uid_cur) .. " tick=" .. n)
            df:close()
          end
        end
        if txt ~= widget._uid_cur then
          widget._uid_cur = txt
          if txt ~= "" then
            widget.UIDtext:SetVisibility(UE4.ESlateVisibility.SelfHitTestInvisible)
            widget.UIDtext:SetText(txt)
          else
            widget.UIDtext:SetText(" ")
            widget.UIDtext:SetVisibility(UE4.ESlateVisibility.Hidden)
          end
        end
      end)
    end
    self._uid_pump = pump
    _G.UpdateManager:Register(pump)
  end
end

function UMG_Login_AccountInfo_C:OnAddEventListener()
  self:RegisterEvent(self, UpdateUIModuleEvent.SetUiAlpha, self.ChangBG)
  self:RegisterEvent(self, UpdateUIModuleEvent.UpdateSvrTime, self.UpdateSvrTime)
  self:RegisterEvent(self, UpdateUIModuleEvent.UpdateLocation, self.UpdateLocation)
  self:RegisterEvent(self, UpdateUIModuleEvent.SetBattleId, self.SetBattleId)
  self:RegisterEvent(self, UpdateUIModuleEvent.UpdateWaterMark, self.UpdateWaterMark)
  _G.NRCEventCenter:RegisterEvent("UMG_Login_AccountInfo_C", self, SystemSettingModuleEvent.PlayerSettingUpdate, self.RefreshUidText)
end

function UMG_Login_AccountInfo_C:OnDisable()
end

function UMG_Login_AccountInfo_C:OnDestruct()
  if self._uid_pump and _G.UpdateManager and type(_G.UpdateManager.UnRegister) == "function" then
    pcall(function() _G.UpdateManager:UnRegister(self._uid_pump) end)
    self._uid_pump = nil
  end
  self:UnRegisterEvent(self, UpdateUIModuleEvent.SetUiAlpha, self.ChangBG)
  self:UnRegisterEvent(self, UpdateUIModuleEvent.UpdateSvrTime, self.UpdateSvrTime)
  self:UnRegisterEvent(self, UpdateUIModuleEvent.UpdateWaterMark, self.UpdateWaterMark)
  _G.NRCEventCenter:UnRegisterEvent(self, SystemSettingModuleEvent.PlayerSettingUpdate, self.RefreshUidText)
  if self.DelayWaterMarkId then
    _G.DelayManager:CancelDelayById(self.DelayWaterMarkId)
    self.DelayWaterMarkId = nil
  end
  if self.Marks then
    for k, v in pairs(self.Marks) do
      v:Destruct()
      v:ReleaseForce()
    end
    table.clear(self.Marks)
  end
end

function UMG_Login_AccountInfo_C:ChangBG()
  self.UIDtext:SetVisibility(UE4.ESlateVisibility.Hidden)
end

function UMG_Login_AccountInfo_C:OnActive()
  self.UIDtext:SetText(" ")
  if self.Text_SettingID then
    self.Text_SettingID:SetText(" ")
  else
    Log.Debug("UMG_Login_AccountInfo_C: Text_SettingID is empty or uninitialized")
  end
  self.Text_UIN:SetText(" ")
  self.Text_Gopenid:SetText(" ")
  self.Text_Time:SetText(" ")
  self.Text_X:SetText(" ")
  self.Text_Y:SetText(" ")
  self.Text_Z:SetText(" ")
  self.Text_BattleId:SetText(" ")
  self.MarkCanvas:SetVisibility(UE4.ESlateVisibility.Collapsed)
end

function UMG_Login_AccountInfo_C:RefreshUidText()
  -- [mod] UID 显示中性化: 恒空
  self.UIDtext:SetText(" ")
end

function UMG_Login_AccountInfo_C:RefreshAccountMark()
  -- [mod] 账号标记中性化: 只保留 UIDtext 空 + RefreshWaterMask(其内部已强制 Collapsed)
  if _G.DataModelMgr.PlayerDataModel and _G.DataModelMgr.PlayerDataModel.playerInfo then
    self:RefreshUidText()
    DarkWatermark.SetEnabled(self, true)
    self:RefreshWaterMask()
  else
    self.UIDtext:SetText(" ")
  end
end

function UMG_Login_AccountInfo_C:RefreshWaterMask()
  -- [mod] 截图水印网格: 恒 Collapsed, 不生成 MarkItem
  self.MarkCanvas:SetVisibility(UE4.ESlateVisibility.Collapsed)
end

function UMG_Login_AccountInfo_C:UpdateWaterMark()
  -- [mod] 恒 Collapsed (不依赖 GlobalConfig 开关)
  self.MarkCanvas:SetVisibility(UE4.ESlateVisibility.Collapsed)
end

function UMG_Login_AccountInfo_C:ShowLeftUpTips()
  return not _G.AppMain:GetFormalPipeline()
end

function UMG_Login_AccountInfo_C:SetBattleId(battleId)
  if self:ShowLeftUpTips() then
    self.Text_BattleId:SetText(battleId)
  end
end

function UMG_Login_AccountInfo_C:UpdateLocation(player)
  if self:ShowLeftUpTips() and player then
    local NowHeroPos = player:GetActorLocation()
    self.Text_X:SetText(string.format("X=" .. "%.2f", NowHeroPos.X) .. ",")
    self.Text_Y:SetText(string.format("Y=" .. "%.2f", NowHeroPos.Y) .. ",")
    self.Text_Z:SetText(string.format("Z=" .. "%.2f", NowHeroPos.Z))
  end
end

function UMG_Login_AccountInfo_C:UpdateSvrTime(svr_time)
  if self:ShowLeftUpTips() and svr_time then
    self.Text_Time:SetText(svr_time)
  end
end

return UMG_Login_AccountInfo_C
