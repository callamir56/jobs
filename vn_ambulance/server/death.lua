
local function _US(key, ...)
    local lang = (Locales and (Locales[Config.Locale] or Locales['en'])) or {}
    local str = lang[key] or (Locales['en'] and Locales['en'][key]) or key
    local args = { ... }
    if #args > 0 then
        local ok, res = pcall(string.format, str, table.unpack(args))
        if ok then return res end
    end
    return str
end

local function GetXPlayer(src)
    return ESX.GetPlayerFromId(src)
end

-- SECURITY: never trust the client's target id alone — the doctor must
-- actually be standing next to the patient (see docs/SECURITY-NOTES.md).
local function IsInTreatmentRange(src, targetSrc, maxDist)
    src      = tonumber(src)
    targetSrc = tonumber(targetSrc)
    if not src or not targetSrc or src <= 0 or targetSrc <= 0 then return false end
    if src == targetSrc then return false end
    if GetPlayerPing(targetSrc) == 0 then return false end

    local doctorPed  = GetPlayerPed(src)
    local patientPed = GetPlayerPed(targetSrc)
    if not doctorPed or doctorPed == 0 or not patientPed or patientPed == 0 then return false end

    local dist = #(GetEntityCoords(doctorPed) - GetEntityCoords(patientPed))
    local limit = tonumber(maxDist) or 3.0
    return dist <= limit
end

local function Notify(src, msg)
    local xPlayer = GetXPlayer(src)
    if xPlayer and xPlayer.showNotification then
        xPlayer.showNotification(msg)
    else
        TriggerClientEvent('esx:showNotification', src, msg)
    end
end

local DistressCalls = {}

local DeathStates = {}

-- SECURITY: dispatch actions are EMS-only (accept / mark / complete).
local function IsEMS(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer then return false end
    return xPlayer.job ~= nil and IsEMSJobName(xPlayer.job.name)
end

local function GetAllEMSPlayers()
    local list = {}
    local jobName = Config.JobName or 'ambulance'
    local seen = {}

    if ESX.GetExtendedPlayers then
        local plys = ESX.GetExtendedPlayers('job', jobName)
        if plys and #plys > 0 then
            for _, xp in ipairs(plys) do
                if xp and xp.source and not seen[xp.source] then
                    seen[xp.source] = true
                    list[#list + 1] = xp
                end
            end
        end

        if #list == 0 then
            local allExt = ESX.GetExtendedPlayers() or {}
            for _, xp in pairs(allExt) do
                if xp and xp.job and xp.job.name == jobName and not seen[xp.source] then
                    seen[xp.source] = true
                    list[#list + 1] = xp
                end
            end
        end
    end

    if #list == 0 then
        for _, playerId in ipairs(ESX.GetPlayers() or {}) do
            local xPlayer = GetXPlayer(playerId)
            if xPlayer and xPlayer.job and xPlayer.job.name == jobName and not seen[xPlayer.source] then
                seen[xPlayer.source] = true
                list[#list + 1] = xPlayer
            end
        end
    end

    return list
end

-- One place that turns a DistressCalls entry into the payload the UI gets.
-- Status flow: pending → accepted → onscene → completed / cancelled
function GetActiveDispatchCalls()
    local list = {}
    for callerSrc, data in pairs(DistressCalls) do
        if data and data.src then
            list[#list + 1] = {
                src            = tonumber(data.src) or data.src,
                name           = data.name or 'Citizen',
                coords         = data.coords,
                time           = data.time or os.time(),
                status         = data.status or 'pending',
                acceptedBy     = data.acceptedBy and tonumber(data.acceptedBy) or data.acceptedBy,
                acceptedByName = data.acceptedByName,
                markedBy       = data.markedBy and tonumber(data.markedBy) or data.markedBy,
            }
        end
    end
    return list
end

local function BroadcastDispatch()
    local list     = GetActiveDispatchCalls()
    local ems      = GetAllEMSPlayers()
    for _, xMedic in ipairs(ems) do
        TriggerClientEvent('ambulance:client:updateDispatchCalls', xMedic.source, list)
    end
    return list
end

RegisterNetEvent('ambulance:server:setDeathState', function(state)
    local src = source
    local srcNum = tonumber(src) or src
    DeathStates[srcNum] = state

    if state == 'DOWNED' then
        Player(src).state:set('isDowned', true, true)
        Player(src).state:set('isFinished', false, true)
        Player(src).state:set('isDead', true, true)
    elseif state == 'FINISHED' then
        Player(src).state:set('isDowned', false, true)
        Player(src).state:set('isFinished', true, true)
        Player(src).state:set('isDead', true, true)

        if DistressCalls[srcNum] then
            DistressCalls[srcNum] = nil
            TriggerClientEvent('ambulance:client:removeDistressBlip', -1, srcNum)
            local emsPlayers = GetAllEMSPlayers()
            local updatedList = GetActiveDispatchCalls()
            for _, xMedic in ipairs(emsPlayers) do
                TriggerClientEvent('ambulance:client:updateDispatchCalls', xMedic.source, updatedList)
            end
        end
    else
        Player(src).state:set('isDowned', false, true)
        Player(src).state:set('isFinished', false, true)
        Player(src).state:set('isDead', false, true)

        if DistressCalls[srcNum] then
            DistressCalls[srcNum] = nil
            TriggerClientEvent('ambulance:client:removeDistressBlip', -1, srcNum)
            local emsPlayers = GetAllEMSPlayers()
            local updatedList = GetActiveDispatchCalls()
            for _, xMedic in ipairs(emsPlayers) do
                TriggerClientEvent('ambulance:client:updateDispatchCalls', xMedic.source, updatedList)
            end
        end
    end
end)

RegisterNetEvent('ambulance:server:sendDistress', function(clientCoords)
    local src = source
    local srcNum = tonumber(src) or src
    local callerName = GetPlayerName(src) or ('Player #' .. tostring(src))

    if DeathStates[srcNum] == 'FINISHED' or Player(src).state.isFinished then
        Notify(src, _US('distress_cannot'))
        return
    end

    local coords = clientCoords
    if not coords or not coords.x then
        local ped = GetPlayerPed(src)
        local pCoords = GetEntityCoords(ped)
        coords = { x = pCoords.x, y = pCoords.y, z = pCoords.z }
    end

    local callCoords = {
        x = coords.x,
        y = coords.y,
        z = coords.z
    }

    local callData = {
        src = srcNum,
        name = callerName,
        coords = callCoords,
        time = os.time(),
        status = 'pending',
        acceptedBy = nil,
        acceptedByName = nil,
        markedBy = nil,
    }

    DistressCalls[srcNum] = callData

    local emsPlayers = GetAllEMSPlayers()
    for _, xMedic in ipairs(emsPlayers) do
        Notify(xMedic.source, string.format(_US('ems_distress_call'), callerName, srcNum))
    end

    TriggerClientEvent('ambulance:client:distressAlert', -1, {
        targetSrc = srcNum,
        targetName = callerName,
        coords = callCoords
    })

    BroadcastDispatch()

    Notify(src, _US('distress_sent'))
end)

RegisterNetEvent('ambulance:server:getDispatchCalls', function()
    local src = source
    local list = GetActiveDispatchCalls()
    TriggerClientEvent('ambulance:client:openDispatchUI', src, list, src)
end)

lib.callback.register('ambulance:server:getDistressCalls', function(src)
    return GetActiveDispatchCalls()
end)

RegisterNetEvent('ambulance:server:acceptDistressCall', function(targetSrc)
    local src = source
    if not IsEMS(src) then return end
    targetSrc = tonumber(targetSrc)
    if not targetSrc or not DistressCalls[targetSrc] then return end

    local call = DistressCalls[targetSrc]

    if call.acceptedBy and tonumber(call.acceptedBy) ~= tonumber(src) then
        local doctorName = call.acceptedByName or ('Doctor #' .. tostring(call.acceptedBy))
        Notify(src, string.format(_US('f6_already_accepted'), doctorName))
        local list = GetActiveDispatchCalls()
        TriggerClientEvent('ambulance:client:updateDispatchCalls', src, list)
        return
    end

    local medicName = GetPlayerName(src) or ('Doctor #' .. tostring(src))
    DistressCalls[targetSrc].acceptedBy     = tonumber(src) or src
    DistressCalls[targetSrc].acceptedByName = medicName
    DistressCalls[targetSrc].status         = 'accepted'

    TriggerClientEvent('ambulance:client:createDistressBlip', src, targetSrc, call.coords, call.name)
    Notify(src, _US('f6_accepted_ems'))
    Notify(targetSrc, string.format(_US('f6_accepted_ply'), medicName))

    BroadcastDispatch()
end)

-- Medic arrived on scene / started treatment
RegisterNetEvent('ambulance:server:markDistressCall', function(targetSrc, state)
    local src = source
    if not IsEMS(src) then return end
    targetSrc = tonumber(targetSrc)
    if not targetSrc or not DistressCalls[targetSrc] then return end

    local call = DistressCalls[targetSrc]

    -- only the assigned medic (or any EMS if nobody took it yet) can mark it
    if call.acceptedBy and tonumber(call.acceptedBy) ~= tonumber(src) then
        Notify(src, string.format(_US('f6_already_accepted'),
            call.acceptedByName or ('Doctor #' .. tostring(call.acceptedBy))))
        return
    end

    call.acceptedBy     = call.acceptedBy or tonumber(src) or src
    call.acceptedByName = call.acceptedByName or GetPlayerName(src) or ('Doctor #' .. tostring(src))
    call.markedBy       = tonumber(src) or src
    call.status         = (state == 'onscene') and 'onscene' or 'accepted'

    Notify(src, 'Request marked: ' .. (call.status == 'onscene' and 'ON SCENE' or 'ACCEPTED'))
    Notify(targetSrc, 'EMS is on scene and treating you.')

    BroadcastDispatch()
end)

-- Treatment finished: close the request cleanly
RegisterNetEvent('ambulance:server:completeDistressCall', function(targetSrc)
    local src = source
    if not IsEMS(src) then return end
    targetSrc = tonumber(targetSrc)
    if not targetSrc or not DistressCalls[targetSrc] then return end

    local call = DistressCalls[targetSrc]
    DistressCalls[targetSrc] = nil

    TriggerClientEvent('ambulance:client:removeDistressBlip', -1, targetSrc)

    Notify(src, 'Request completed.')
    if GetPlayerPing(targetSrc) ~= 0 then
        Notify(targetSrc, 'Your medical request was completed by EMS.')
    end

    BroadcastDispatch()
end)

RegisterNetEvent('ambulance:server:cancelDistressCall', function(targetSrc)
    local src = source
    targetSrc = tonumber(targetSrc)
    if not targetSrc or not DistressCalls[targetSrc] then return end
    -- caller may cancel their own request, medics may clear any request
    if tonumber(src) ~= targetSrc and not IsEMS(src) then return end

    DistressCalls[targetSrc] = nil
    TriggerClientEvent('ambulance:client:removeDistressBlip', -1, targetSrc)
    Notify(src, _US('f6_call_removed'))

    BroadcastDispatch()
end)

RegisterNetEvent('ambulance:server:revivePatient', function(targetSrc)
    local src = source
    targetSrc = tonumber(targetSrc)
    if not targetSrc or GetPlayerPing(targetSrc) == 0 then return end

    local maxDist = (Config.JobMenu and Config.JobMenu.reviveDistance) or 3.0
    if not IsInTreatmentRange(src, targetSrc, maxDist + 1.5) then
        Notify(src, 'Patient is too far away — get closer to treat them.')
        return
    end

    local xDoctor = GetXPlayer(src)
    if not xDoctor or (xDoctor.job and xDoctor.job.name ~= (Config.JobName or 'ambulance')) then
        return
    end

    local requiredItem = (Config.Death.items and Config.Death.items.revive) or 'medikit'
    local hasItem = exports.ox_inventory:GetItemCount(src, requiredItem)
    if hasItem < 1 then
        Notify(src, string.format(_US('target_need_item'), requiredItem))
        return
    end

    exports.ox_inventory:RemoveItem(src, requiredItem, 1)

    TriggerClientEvent('ambulance:client:reviveNatural', targetSrc, GetPlayerName(src))

    DistressCalls[targetSrc] = nil
    TriggerClientEvent('ambulance:client:removeDistressBlip', -1, targetSrc)

    local reviveFee = Config.ReviveFee or 500
    local xPatient = GetXPlayer(targetSrc)
    if xPatient then
        local pCash = (xPatient.getMoney and xPatient.getMoney()) or 0
        if pCash >= reviveFee then
            xPatient.removeMoney(reviveFee)
        else
            local pBank = (xPatient.getAccount and xPatient.getAccount('bank') and xPatient.getAccount('bank').money) or 0
            if pBank >= reviveFee then
                xPatient.removeAccountMoney('bank', reviveFee)
            else
                xPatient.removeMoney(pCash)
                local diff = reviveFee - pCash
                if xPatient.removeAccountMoney then xPatient.removeAccountMoney('bank', diff) end
            end
        end
        TriggerClientEvent('esx:showNotification', targetSrc, ('You were revived by EMS and charged ~r~$%s~s~.'):format(reviveFee))
    end

    if xDoctor.addMoney then
        xDoctor.addMoney(reviveFee)
    elseif xDoctor.addAccountMoney then
        xDoctor.addAccountMoney('money', reviveFee)
    end
    TriggerClientEvent('esx:showNotification', src, ('You revived the patient and received ~g~$%s~s~ in cash.'):format(reviveFee))
end)

RegisterNetEvent('ambulance:server:healPatient', function(targetSrc)
    local src = source
    targetSrc = tonumber(targetSrc)
    if not targetSrc or GetPlayerPing(targetSrc) == 0 then return end

    local maxDist = (Config.JobMenu and Config.JobMenu.reviveDistance) or 3.0
    if not IsInTreatmentRange(src, targetSrc, maxDist + 1.5) then
        Notify(src, 'Patient is too far away — get closer to treat them.')
        return
    end

    local xDoctor = GetXPlayer(src)
    if not xDoctor or (xDoctor.job and xDoctor.job.name ~= (Config.JobName or 'ambulance')) then
        return
    end

    local requiredItem = (Config.Death.items and Config.Death.items.heal) or 'bandage'
    local hasItem = exports.ox_inventory:GetItemCount(src, requiredItem)
    if hasItem < 1 then
        Notify(src, string.format(_US('target_need_item'), requiredItem))
        return
    end

    exports.ox_inventory:RemoveItem(src, requiredItem, 1)

    TriggerClientEvent('ambulance:client:healedByDoctor', targetSrc, GetPlayerName(src))

    local healFee = Config.HealFee or 100
    local xPatient = GetXPlayer(targetSrc)
    if xPatient then
        local pCash = (xPatient.getMoney and xPatient.getMoney()) or 0
        if pCash >= healFee then
            xPatient.removeMoney(healFee)
        else
            local pBank = (xPatient.getAccount and xPatient.getAccount('bank') and xPatient.getAccount('bank').money) or 0
            if pBank >= healFee then
                xPatient.removeAccountMoney('bank', healFee)
            else
                xPatient.removeMoney(pCash)
            end
        end
        TriggerClientEvent('esx:showNotification', targetSrc, ('You were treated by EMS and charged ~r~$%s~s~.'):format(healFee))
    end

    if xDoctor.addMoney then
        xDoctor.addMoney(healFee)
    elseif xDoctor.addAccountMoney then
        xDoctor.addAccountMoney('money', healFee)
    end
    TriggerClientEvent('esx:showNotification', src, ('You treated the patient and received ~g~$%s~s~ in cash.'):format(healFee))
end)

lib.callback.register('ambulance:server:hospitalReviveFee', function(src)
    local srcNum = tonumber(src) or src
    local cfg = Config.ReviveNpc or {}
    local fee = math.floor(tonumber(cfg.cost) or 400)
    if fee <= 0 then return true end

    if DeathStates[srcNum] ~= 'DOWNED' and not Player(src).state.isDowned then
        return false
    end

    local xPlayer = GetXPlayer(src)
    if not xPlayer then return false end

    local cash = (xPlayer.getMoney and xPlayer.getMoney())
        or (xPlayer.getAccount and xPlayer.getAccount('money') and xPlayer.getAccount('money').money) or 0
    cash = math.floor(tonumber(cash) or 0)

    if cash < fee then
        print(('[ambulance-job] Hospital Revive fee REJECTED: player %s (id %s) has only $%s (need $%s)')
            :format(GetPlayerName(src), srcNum, cash, fee))
        Notify(src, ('Not enough money! (need: $%s)'):format(fee))
        return false
    end

    xPlayer.removeMoney(fee)

    local now = (xPlayer.getMoney and xPlayer.getMoney()) or 0
    now = math.floor(tonumber(now) or 0)
    if now < 0 or (cash - now) < fee then

        print(('[ambulance-job] Hospital Revive fee REJECTED: deduction verification failed for id %s'):format(srcNum))
        Notify(src, ('Not enough money! (need: $%s)'):format(fee))
        return false
    end

    print(('[ambulance-job] Hospital Revive fee PAID: player %s (id %s) paid $%s, cash left $%s')
        :format(GetPlayerName(src), srcNum, fee, now))
    return true
end)

RegisterNetEvent('ambulance:server:finishPlayer', function(targetSrc)
    local src = source
    targetSrc = tonumber(targetSrc)
    if not targetSrc or GetPlayerPing(targetSrc) == 0 then return end

    local isDowned = Player(targetSrc).state.isDowned
    if not isDowned then return end

    local pedA = GetPlayerPed(src)
    local pedB = GetPlayerPed(targetSrc)
    if not DoesEntityExist(pedA) or not DoesEntityExist(pedB) then return end

    local dist = #(GetEntityCoords(pedA) - GetEntityCoords(pedB))
    if dist > 5.0 then return end

    DistressCalls[targetSrc] = nil
    TriggerClientEvent('ambulance:client:removeDistressBlip', -1, targetSrc)

    Player(targetSrc).state:set('isDowned', false, true)
    Player(targetSrc).state:set('isFinished', true, true)
    Player(targetSrc).state:set('isDead', true, true)

    local killerName = GetPlayerName(src)
    TriggerClientEvent('ambulance:client:onFinished', targetSrc, killerName)

    print(('[ambulance-job] %s (id %s) executed %s (id %s)'):format(
        killerName, src, GetPlayerName(targetSrc), targetSrc
    ))
end)

RegisterNetEvent('ambulance:server:onHospitalRespawn', function()
    local src = source
    Player(src).state:set('isDowned', false, true)
    Player(src).state:set('isFinished', false, true)
    Player(src).state:set('isDead', false, true)

    DistressCalls[src] = nil
    TriggerClientEvent('ambulance:client:removeDistressBlip', -1, src)

    if Config.Death.clearInventoryOnRespawn then
        pcall(function()
            if exports.ox_inventory then
                exports.ox_inventory:ClearInventory(src)
            end
        end)

        local xPlayer = GetXPlayer(src)
        if xPlayer and xPlayer.inventory then
            for _, item in pairs(xPlayer.inventory) do
                if item.count and item.count > 0 then
                    pcall(function()
                        xPlayer.setInventoryItem(item.name, 0)
                    end)
                end
            end
        end
    end

    local fee = Config.Death.respawnFee or 0
    if fee > 0 then
        local xPlayer = GetXPlayer(src)
        if xPlayer then
            local bank = xPlayer.getAccount('bank').money
            local deduct = math.min(bank, fee)
            if deduct > 0 then
                xPlayer.removeAccountMoney('bank', deduct, 'Hospital medical bill')
                Notify(src, string.format(_US('respawn_bill'), deduct))
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local s = tonumber(source) or source
    DistressCalls[s] = nil
    DeathStates[s] = nil
end)
