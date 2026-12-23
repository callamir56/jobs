--Fixed By DevKarimi Team

ESX = exports['es_extended']:getSharedObject()

BossGradesCache = {}
JobDefaultsCache = {}
DutyStates = {}
PendingPayments = {}
ActiveCrafts = {}

local function NormalizeString(value)
    if type(value) ~= 'string' then return nil end
    return value:lower():gsub('^%s+', ''):gsub('%s+$', '')
end

local function GetPlayerLicense(src)
    if GetPlayerIdentifierByType then
        local lic = GetPlayerIdentifierByType(src, 'license')
        if lic then return lic end
    end
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then
            return id
        end
    end
    return nil
end

local function IsGroupAllowed(group)
    local normalized = NormalizeString(group)
    if not normalized then return false end

    for _, allowed in ipairs(Config.AllowedGroups or {}) do
        if normalized == NormalizeString(allowed) then
            return true
        end
    end
    return false
end

function HasJobCreatorPermission(src)
    if src == 0 then return true end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return false end

    local mode = Config.PermissionMode or 'group_or_ace'

    if mode == 'group' or mode == 'group_or_ace' then
        local playerGroup = xPlayer.getGroup and xPlayer.getGroup() or nil
        if IsGroupAllowed(playerGroup) then
            return true
        end
    end

    if mode == 'ace' or mode == 'group_or_ace' then
        for _, allowed in ipairs(Config.AllowedGroups or {}) do
            local grp = NormalizeString(allowed)
            if grp and IsPlayerAceAllowed(src, 'group.' .. grp) then
                return true
            end
        end
    end

    if Config.AllowLicenseWhitelist then
        local license = GetPlayerLicense(src)
        if license then
            for _, allowedLicense in ipairs(Config.AllowedLicenses or {}) do
                if license == allowedLicense then
                    return true
                end
            end
        end
    end

    return false
end

function NotifyPlayer(src, message, notifyType, duration)
    if not src or src == 0 then
        print('[JobCreator] ' .. tostring(message))
        return
    end

    local nType = notifyType or 'info'
    if nType == 'primary' then nType = 'info' end

    if Config.Notify == 'ox_lib' then
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Job Creator',
            description = message,
            type = nType,
            duration = duration or 5000
        })
    else
        TriggerClientEvent('esx:showNotification', src, message, nType, duration or 5000)
    end
end

function IsPlayerBoss(xPlayer, jobName)
    if not xPlayer or not xPlayer.job then return false end

    local job = xPlayer.job
    if jobName and job.name ~= jobName then
        return false
    end

    local customBossGrades = BossGradesCache[job.name]
    if customBossGrades and customBossGrades[tostring(job.grade)] then
        return true
    end

    local gradeName = NormalizeString(job.grade_name)
    if gradeName then
        for _, bossName in ipairs(Config.BossGradeNames or {}) do
            if gradeName == NormalizeString(bossName) then
                return true
            end
        end
    end

    return false
end

function IsBossOrAdmin(src, jobName)
    if HasJobCreatorPermission(src) then return true end
    local xPlayer = ESX.GetPlayerFromId(src)
    return IsPlayerBoss(xPlayer, jobName)
end

function ParsePositiveInt(value, maxVal)
    local num = tonumber(value)
    if not num or num ~= num or num == math.huge or num == -math.huge then
        return nil
    end
    num = math.floor(num)
    if num < 1 then return nil end
    if maxVal and num > maxVal then return nil end
    return num
end

function SanitizeJobName(name)
    if type(name) ~= 'string' then return nil end
    local clean = name:lower():gsub('%s+', ''):gsub('[^a-z0-9_]', '')
    if clean == '' or #clean > 50 then return nil end
    return clean
end

function SanitizeGradeName(label, fallback)
    if type(label) ~= 'string' then return fallback end
    local slug = label:lower():gsub('%s+', '_'):gsub('[^a-z0-9_]', ''):gsub('_+', '_'):gsub('^_', ''):gsub('_$', '')
    if slug == '' then return fallback end
    return slug:sub(1, 50)
end

function GetPlayerItemCount(xPlayer, itemName)
    if not xPlayer or not itemName then return 0 end
    local item = xPlayer.getInventoryItem(itemName)
    if not item then return 0 end
    return item.count or 0
end

function CanPlayerCarry(xPlayer, itemName, amount)
    if not xPlayer then return false end
    if xPlayer.canCarryItem then
        local ok, result = pcall(function()
            return xPlayer.canCarryItem(itemName, amount)
        end)
        if ok then return result end
    end
    return true
end

function GetItemDisplayLabel(itemName, fallback)
    if ESX.GetItemLabel then
        local ok, label = pcall(function()
            return ESX.GetItemLabel(itemName)
        end)
        if ok and label and label ~= '' then
            return label
        end
    end
    return fallback or itemName
end

function GetSocietyBalance(jobName, cb)
    if Config.Society == 'esx_addonaccount' and GetResourceState('esx_addonaccount') == 'started' then
        local handled = false
        TriggerEvent('esx_addonaccount:getSharedAccount', 'society_' .. jobName, function(account)
            handled = true
            if account then
                cb(account.money or 0, true)
            else
                MySQL.Async.fetchAll('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(result)
                    local balance = result and result[1] and result[1].balance or 0
                    if not (result and result[1]) then
                        MySQL.Async.insert('INSERT IGNORE INTO jobcreator_society (job_name, balance) VALUES (?, 0)', { jobName })
                    end
                    cb(balance, false)
                end)
            end
        end)
        if handled then return end
    end

    MySQL.Async.fetchAll('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(result)
        local balance = result and result[1] and result[1].balance or 0
        if not (result and result[1]) then
            MySQL.Async.insert('INSERT IGNORE INTO jobcreator_society (job_name, balance) VALUES (?, 0)', { jobName })
        end
        cb(balance, false)
    end)
end

function AddSocietyMoney(jobName, amount, cb)
    if Config.Society == 'esx_addonaccount' and GetResourceState('esx_addonaccount') == 'started' then
        local handled = false
        TriggerEvent('esx_addonaccount:getSharedAccount', 'society_' .. jobName, function(account)
            handled = true
            if account then
                account.addMoney(amount)
                if cb then cb(true, account.money or 0) end
            else
                MySQL.Async.execute([[
                    INSERT INTO jobcreator_society (job_name, balance)
                    VALUES (?, ?)
                    ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)
                ]], { jobName, amount }, function()
                    if cb then
                        MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                            cb(true, bal or amount)
                        end)
                    end
                end)
            end
        end)
        if handled then return end
    end

    MySQL.Async.execute([[
        INSERT INTO jobcreator_society (job_name, balance)
        VALUES (?, ?)
        ON DUPLICATE KEY UPDATE balance = balance + VALUES(balance)
    ]], { jobName, amount }, function()
        if cb then
            MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                cb(true, bal or amount)
            end)
        end
    end)
end

function RemoveSocietyMoney(jobName, amount, cb)
    if Config.Society == 'esx_addonaccount' and GetResourceState('esx_addonaccount') == 'started' then
        local handled = false
        TriggerEvent('esx_addonaccount:getSharedAccount', 'society_' .. jobName, function(account)
            handled = true
            if account then
                if (account.money or 0) >= amount then
                    account.removeMoney(amount)
                    if cb then cb(true, account.money or 0) end
                else
                    if cb then cb(false, account.money or 0) end
                end
            else
                MySQL.Async.execute('UPDATE jobcreator_society SET balance = balance - ? WHERE job_name = ? AND balance >= ?', { amount, jobName, amount }, function(affected)
                    if affected and affected > 0 then
                        MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                            if cb then cb(true, bal or 0) end
                        end)
                    else
                        MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                            if cb then cb(false, bal or 0) end
                        end)
                    end
                end)
            end
        end)
        if handled then return end
    end

    MySQL.Async.execute('UPDATE jobcreator_society SET balance = balance - ? WHERE job_name = ? AND balance >= ?', { amount, jobName, amount }, function(affected)
        if affected and affected > 0 then
            MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                if cb then cb(true, bal or 0) end
            end)
        else
            MySQL.Async.fetchScalar('SELECT balance FROM jobcreator_society WHERE job_name = ?', { jobName }, function(bal)
                if cb then cb(false, bal or 0) end
            end)
        end
    end)
end

function GetPlayerDutyState(src, jobName)
    if DutyStates[src] and DutyStates[src][jobName] ~= nil then
        return DutyStates[src][jobName]
    end
    if JobDefaultsCache[jobName] and JobDefaultsCache[jobName].defaultduty ~= nil then
        return JobDefaultsCache[jobName].defaultduty
    end
    return Config.DefaultJobSettings.defaultduty
end

AddEventHandler('playerDropped', function()
    local src = source
    DutyStates[src] = nil
    PendingPayments[src] = nil
    ActiveCrafts[src] = nil
end)

ESX.RegisterServerCallback('jobcreator:checkPermission', function(source, cb)
    cb(HasJobCreatorPermission(source))
end)
