
local bossOpen = false
local currentSkin = nil

function GetCurrentEMSJob()
    if PlayerData and PlayerData.job and PlayerData.job.name then
        return PlayerData.job
    end
    if ESX and ESX.PlayerData and ESX.PlayerData.job and ESX.PlayerData.job.name then
        PlayerData = ESX.PlayerData
        return ESX.PlayerData.job
    end
    if ESX and ESX.GetPlayerData then
        local pData = ESX.GetPlayerData()
        if pData and pData.job and pData.job.name then
            PlayerData = pData
            return pData.job
        end
    end
    return nil
end

function GetPlayerJobGradeBoss()
    local job = GetCurrentEMSJob()
    if not job then return 0 end
    local num = tonumber(job.grade)
    if num ~= nil then return num end
    if job.grade_name == 'boss' or job.name == 'boss' then return 4 end
    return 0
end

function IsPlayerAmbulanceBoss()
    if not Config.RequireJob then return true end
    local job = GetCurrentEMSJob()
    return job ~= nil and job.name == (Config.JobName or 'ambulance')
end

function OpenBossMenu()
    local isEms = IsPlayerAmbulanceBoss() or (IsEMS and IsEMS())
    if Config.RequireJob and not isEms then
        ESX.ShowNotification(_U('not_ems') or 'You are not EMS!')
        return
    end

    local grade = GetPlayerJobGradeBoss()
    local requiredGrade = tonumber(Config.BossGrade or 4)
    if grade < requiredGrade then
        ESX.ShowNotification('Only Boss (Grade '..requiredGrade..'+) can access Boss Menu! You are Grade '..tostring(grade))
        return
    end

    ESX.ShowNotification('Opening Boss Desktop...')
    bossOpen = true
    SetNuiFocus(true, true)

    -- PLT-style macOS desktop (html/macboss.js)
    local jobData = GetCurrentEMSJob() or {}
    SendNUIMessage({
        action     = 'openMacBoss',
        data       = { employees = {}, grades = {}, societyMoney = 0, rankOutfits = {}, news = {} },
        playerName = (PlayerData and PlayerData.name) or 'Doctor',
        rankLabel  = jobData.grade_label or jobData.label or 'EMS',
        jobLabel   = jobData.label or 'EMS',
    })
    local function fetchData(attempt)
        attempt = attempt or 1
        ESX.TriggerServerCallback('ambulance:getBossData', function(bossData)
            if bossData then
                SendNUIMessage({ action = 'updateBossData', data = bossData })
                if (not bossData.employees or #bossData.employees == 0) and attempt < 3 then
                    Citizen.SetTimeout(1000, function() fetchData(attempt+1) end)
                end
            else
                if attempt < 3 then Citizen.SetTimeout(1000, function() fetchData(attempt+1) end) end
            end
        end)
    end
    fetchData(1)
end

function OpenBossComputer()
    OpenBossMenu()
end

RegisterNetEvent('ambulance:client:openBossMenu', function()
    OpenBossMenu()
end)

exports('OpenBossMenu', OpenBossMenu)

function CloseBossMenu()
    bossOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeBoss' })
end

RegisterNUICallback('closeBoss', function(data, cb) CloseBossMenu() cb('ok') end)

RegisterNUICallback('bossPromote', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then ESX.ShowNotification(_U('not_authorized') or 'Not authorized!') cb('ok') return end
    ESX.TriggerServerCallback('ambulance:promoteEmployee', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, data.identifier) cb('ok')
end)

RegisterNUICallback('bossDemote', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:demoteEmployee', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, data.identifier) cb('ok')
end)

RegisterNUICallback('bossFire', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:fireEmployee', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, data.identifier) cb('ok')
end)

RegisterNUICallback('bossWithdraw', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:withdrawSociety', function(success, msg, newBalance)
        ESX.ShowNotification(msg)
        if success and newBalance then SendNUIMessage({ action = 'updateBossData', data = { societyMoney = newBalance } }) end
        Citizen.Wait(500) RefreshBossData()
    end, tonumber(data.amount)) cb('ok')
end)

RegisterNUICallback('bossDeposit', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:depositSociety', function(success, msg, newBalance)
        ESX.ShowNotification(msg)
        if success and newBalance then SendNUIMessage({ action = 'updateBossData', data = { societyMoney = newBalance } }) end
        Citizen.Wait(500) RefreshBossData()
    end, tonumber(data.amount)) cb('ok')
end)

RegisterNUICallback('bossGetCurrentOutfit', function(data, cb)
    TriggerEvent('skinchanger:getSkin', function(skin)
        currentSkin = skin
        ESX.ShowNotification('Current outfit captured! Now select a rank to save it.')
        SendNUIMessage({ action = 'updateBossData', data = { currentOutfit = skin } })
    end) cb('ok')
end)

RegisterNUICallback('bossSetRankOutfit', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    local grade = data.grade
    if not currentSkin then
        TriggerEvent('skinchanger:getSkin', function(skin) currentSkin = skin SaveRankOutfit(grade, skin) end)
    else SaveRankOutfit(grade, currentSkin) end
    cb('ok')
end)

function SaveRankOutfit(grade, skin)
    ESX.TriggerServerCallback('ambulance:saveRankOutfit', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, grade, skin)
end

RegisterNUICallback('bossPreviewOutfit', function(data, cb)
    local grade = data.grade
    ESX.TriggerServerCallback('ambulance:getRankOutfit', function(outfit)
        if outfit then TriggerEvent('skinchanger:loadClothes', outfit.skin, outfit.skin) ESX.ShowNotification('Previewing outfit for Grade '..grade)
        else ESX.ShowNotification('No outfit saved for this grade') end
    end, grade) cb('ok')
end)

RegisterNUICallback('bossCreateNews', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:createNews', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, data.title, data.content) cb('ok')
end)

RegisterNUICallback('bossUpdateRank', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:updateRankLabel', function(success, msg)
        ESX.ShowNotification(msg) if success then RefreshBossData() end
    end, data.grade, data.label) cb('ok')
end)

RegisterNUICallback('bossHire', function(data, cb)
    if GetPlayerJobGradeBoss() < (Config.BossGrade or 4) then cb('ok') return end
    ESX.TriggerServerCallback('ambulance:hirePlayer', function(success, msg)
        ESX.ShowNotification(msg)
        SendNUIMessage({ action = 'updateBossData', data = { hireResult = msg } })
        if success then Citizen.Wait(1000) RefreshBossData() end
    end, tonumber(data.targetId), tonumber(data.grade)) cb('ok')
end)

RegisterNUICallback('bossRefresh', function(data, cb) RefreshBossData() cb('ok') end)

function RefreshBossData()
    ESX.TriggerServerCallback('ambulance:getBossData', function(bossData)
        if bossData then SendNUIMessage({ action = 'updateBossData', data = bossData }) end
    end)
end

CreateThread(function()
    while true do Citizen.Wait(10000)
        if bossOpen then
            local time = GetClockHours()..':'..string.format('%02d', GetClockMinutes())
            SendNUIMessage({ action = 'updateClock', time = time })
        end
    end
end)
