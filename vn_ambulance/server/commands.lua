
function _US(key, ...)
    local lang = (Locales and (Locales[Config.Locale] or Locales['en'])) or {}
    local str = lang[key] or (Locales['en'] and Locales['en'][key]) or key
    local args = { ... }
    if #args > 0 then
        local ok, res = pcall(string.format, str, table.unpack(args))
        if ok then return res end
    end
    return str
end

local function NotifyStaff(src, key, ...)
    local msg = _US(key, ...)
    local xPlayer = ESX.GetPlayerFromId(src)
    if xPlayer and xPlayer.showNotification then
        xPlayer.showNotification(msg)
    else
        TriggerClientEvent('esx:showNotification', src, msg)
    end
end

local function HasRevivePermission(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    if xPlayer and xPlayer.getGroup then
        local group = xPlayer.getGroup()
        for _, rank in ipairs(Config.AdminRanks or {}) do
            if group == rank then return true end
        end
    end
    if IsPlayerAceAllowed(src, Config.ReviveAce or 'ambulance.revive') then
        return true
    end
    return false
end
exports('HasRevivePermission', HasRevivePermission)

local function IsOnline(playerId)
    return GetPlayerPing(playerId) ~= 0
end

RegisterCommand(Config.ReviveCommand or 'revive', function(source, args)
    local src = source

    if src == 0 then
        local targetId = tonumber(args[1])
        if targetId and IsOnline(targetId) then
            TriggerClientEvent('ambulance:client:revive', targetId)
            print(('[ambulance-job] Console revived player %s'):format(targetId))
        else
            print('[ambulance-job] Usage from console: revive <playerId>')
        end
        return
    end

    if not HasRevivePermission(src) then
        NotifyStaff(src, 'no_permission')
        return
    end

    local targetId = tonumber(args[1]) or src
    if not IsOnline(targetId) then
        NotifyStaff(src, 'revive_offline')
        return
    end

    TriggerClientEvent('ambulance:client:revive', targetId)
    if targetId == src then
        NotifyStaff(src, 'revive_self')
    else
        NotifyStaff(src, 'revive_target', targetId)
    end
    print(('[ambulance-job] %s (id %s) revived player %s'):format(GetPlayerName(src), src, targetId))
end, false)

RegisterNetEvent('ambulance:server:revivePlayer', function(targetId)
    local src = source or 0
    targetId = tonumber(targetId)
    if not targetId or not IsOnline(targetId) then return end
    if src ~= 0 and src ~= '' then
        if not HasRevivePermission(src) then return end
    end
    TriggerClientEvent('ambulance:client:revive', targetId)
end)

exports('RevivePlayer', function(targetId)
    targetId = tonumber(targetId)
    if not targetId or not IsOnline(targetId) then return false end
    TriggerClientEvent('ambulance:client:revive', targetId)
    return true
end)
