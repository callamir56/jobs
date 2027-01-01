
local onDuty = {}
local buyLocks = {}

local function GetXPlayer(src)
    return ESX.GetPlayerFromId(src)
end

local function IsEMSPlayer(xPlayer)
    return xPlayer ~= nil and xPlayer.job ~= nil and IsEMSJobName(xPlayer.job.name)
end

local function IsBossPlayer(xPlayer)
    if not xPlayer then return false end

    local group = (xPlayer.getGroup and xPlayer.getGroup()) or ''
    if group == 'admin' or group == 'superadmin' or group == 'owner' or group == 'god' then
        return true
    end

    if not IsEMSPlayer(xPlayer) then return false end
    if not xPlayer.job then return false end

    local gradeNum = tonumber(xPlayer.job.grade)
    local targetGrade = tonumber(Config.BossGrade or 4)
    if gradeNum == targetGrade then
        return true
    end

    for _, g in ipairs(Config.BossGrades or { 4 }) do
        if tonumber(g) and tonumber(g) == gradeNum then
            return true
        end
    end

    return false
end

local function IsOnDuty(src)
    local xPlayer = GetXPlayer(src)
    return onDuty[src] == true and IsEMSPlayer(xPlayer)
end

function GetOnDutyEMS()
    local list = {}
    for src, state in pairs(onDuty) do
        if state then
            local xPlayer = GetXPlayer(src)
            if IsEMSPlayer(xPlayer) then
                list[#list + 1] = src
            end
        end
    end
    return list
end
exports('GetOnDutyEMS', GetOnDutyEMS)
exports('IsOnDuty', IsOnDuty)

function Notify(src, desc)
    local xPlayer = GetXPlayer(src)
    if xPlayer and xPlayer.showNotification then
        xPlayer.showNotification(desc)
    else
        TriggerClientEvent('esx:showNotification', src, desc)
    end
end

local BroadcastDutyBlips

AddEventHandler('playerDropped', function()
    onDuty[source] = nil
    buyLocks[source] = nil
    BroadcastDutyBlips()
end)

lib.callback.register('ambulance:server:toggleDuty', function(src)
    local xPlayer = GetXPlayer(src)
    if not IsEMSPlayer(xPlayer) then return false end
    onDuty[src] = not onDuty[src]
    local state = onDuty[src]
    Player(src).state:set('emsDuty', state, true)
    TriggerClientEvent('ambulance:client:setDuty', src, state)
    print(('[ambulance-job] EMS duty update: %s (id %s) is now %s, broadcasting duty blips')
        :format(GetPlayerName(src), src, state and 'ON DUTY' or 'OFF DUTY'))
    BroadcastDutyBlips()
    return state
end)

local registeredStashes = {}

local function SanitizeId(identifier)
    return (identifier or 'unknown'):gsub('[^%w]', '_')
end

lib.callback.register('ambulance:server:registerStash', function(src, kind)
    local xPlayer = GetXPlayer(src)
    if not IsEMSPlayer(xPlayer) then return nil end

    local stashId, label, slots, weight, owner, groups

    if kind == 'shared' then
        if not IsOnDuty(src) then
            Notify(src, 'You must clock in first!', 'error')
            return nil
        end
        stashId = 'ambulance_shared'
        label = 'EMS Shared Storage'
        slots = Config.Stash.sharedSlots
        weight = Config.Stash.sharedWeight
        owner = nil
        groups = { [Config.JobName] = 0 }
    else
        stashId = 'ambulance_personal_' .. SanitizeId(xPlayer.identifier)
        label = 'EMS Personal Locker'
        slots = Config.Stash.personalSlots
        weight = Config.Stash.personalWeight
        owner = xPlayer.identifier
        groups = nil
    end

    if not registeredStashes[stashId] then
        local ok = pcall(function()
            exports.ox_inventory:RegisterStash(stashId, label, slots, weight, owner, groups)
        end)
        if ok then registeredStashes[stashId] = true end

    end

    return { id = stashId, slots = slots, weight = weight }
end)

local function AllowBankPayment()
    return (Config.PharmacyPayment or 'cash') == 'cash_then_bank'
end

local function GetPlayerCash(xPlayer)
    local v = xPlayer.getMoney and xPlayer.getMoney()
    if v ~= nil then
        return math.floor(tonumber(v) or 0)
    end
    local acc = xPlayer.getAccount and xPlayer.getAccount('money')
    return math.floor(tonumber(acc and acc.money) or 0)
end

local function GetPlayerBank(xPlayer)
    local acc = xPlayer.getAccount and xPlayer.getAccount('bank')
    return math.floor(tonumber(acc and acc.money) or 0)
end

local function GetAvailable(xPlayer)
    local available = GetPlayerCash(xPlayer)
    if AllowBankPayment() then
        available = available + GetPlayerBank(xPlayer)
    end
    return available
end

local function TryDeduct(xPlayer, amount)
    local cash = GetPlayerCash(xPlayer)
    if cash >= amount and xPlayer.removeMoney then
        xPlayer.removeMoney(amount)
        local now = GetPlayerCash(xPlayer)
        if now >= 0 and (cash - now) >= amount then
            return true, false
        end
    end

    if AllowBankPayment() then
        local bank = GetPlayerBank(xPlayer)
        if bank >= amount and xPlayer.removeAccountMoney then
            xPlayer.removeAccountMoney('bank', amount)
            local now = GetPlayerBank(xPlayer)
            if now >= 0 and (bank - now) >= amount then
                return true, true
            end
        end
    end

    return false, false
end

lib.callback.register('ambulance:server:buyPharmacyItem', function(src, itemName, count)
    if buyLocks[src] then
        return { success = false, message = 'Please wait' }
    end
    buyLocks[src] = true

    local function finish(result)
        buyLocks[src] = nil
        return result
    end

    local xPlayer = GetXPlayer(src)
    if not xPlayer or not IsEMSPlayer(xPlayer) then
        return finish({ success = false })
    end
    if Config.RequireDutyForPharmacy and not IsOnDuty(src) then
        Notify(src, 'You must clock in first!', 'error')
        return finish({ success = false })
    end

    count = math.floor(tonumber(count) or 1)
    if count < 1 or count > 20 then
        Notify(src, 'You can only buy up to 20 at a time!', 'error')
        return finish({ success = false })
    end

    local itemCfg
    for _, it in ipairs(Config.PharmacyItems) do
        if it.name == itemName then itemCfg = it break end
    end
    if not itemCfg then
        return finish({ success = false })
    end

    if (xPlayer.job.grade or 0) < (itemCfg.minGrade or 0) then
        Notify(src, 'Your grade is too low!', 'error')
        return finish({ success = false })
    end

    local total = itemCfg.price * count

    if GetAvailable(xPlayer) < total then
        Notify(src, ('Not enough money! (need: $%s)'):format(total), 'error')
        return finish({ success = false, message = 'Not enough money' })
    end

    if not exports.ox_inventory:CanCarryItem(src, itemName, count) then
        Notify(src, 'You cannot carry that much!', 'error')
        return finish({ success = false, message = 'Inventory full' })
    end

    local charged, usedBank = TryDeduct(xPlayer, total)
    if not charged then
        Notify(src, ('Not enough money! (need: $%s)'):format(total), 'error')
        return finish({ success = false, message = 'Not enough money' })
    end

    local ok = exports.ox_inventory:AddItem(src, itemName, count)
    if not ok then

        if usedBank then
            xPlayer.addAccountMoney('bank', total)
        else
            xPlayer.addMoney(total)
        end
        Notify(src, 'Failed to add item, payment refunded.', 'error')
        return finish({ success = false, message = 'Failed to add item' })
    end

    Notify(src, ('Bought %sx %s'):format(count, itemCfg.label or itemName), 'success')
    return finish({ success = true, count = count, item = itemName })
end)

MySQL.ready(function()
    pcall(function()
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS `society_ambulance_funds` (
                `name` VARCHAR(50) NOT NULL PRIMARY KEY,
                `money` INT(11) NOT NULL DEFAULT 50000
            )
        ]])
        MySQL.query.await([[
            INSERT IGNORE INTO `society_ambulance_funds` (`name`, `money`) VALUES ('society_ambulance', 50000)
        ]])
    end)

    pcall(function()
        local exists = MySQL.scalar.await('SELECT id FROM addon_account_data WHERE account_name = ? AND owner IS NULL', { Config.SocietyName or 'society_ambulance' })
        if not exists then
            MySQL.insert.await('INSERT INTO addon_account_data (account_name, money, owner) VALUES (?, 50000, NULL)', { Config.SocietyName or 'society_ambulance' })
        end
    end)
end)

local function GetSocietyMoney()

    local ok, m = pcall(function()
        return MySQL.scalar.await('SELECT money FROM addon_account_data WHERE account_name = ? AND owner IS NULL', { Config.SocietyName or 'society_ambulance' })
    end)
    if ok and m ~= nil then
        return tonumber(m) or 0
    end

    local ok2, m2 = pcall(function()
        return MySQL.scalar.await('SELECT money FROM society_ambulance_funds WHERE name = ?', { Config.SocietyName or 'society_ambulance' })
    end)
    if ok2 and m2 ~= nil then
        return tonumber(m2) or 0
    end

    return 50000
end

local function SetSocietyMoney(amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    pcall(function()
        MySQL.update.await('UPDATE addon_account_data SET money = ? WHERE account_name = ? AND owner IS NULL', { amount, Config.SocietyName or 'society_ambulance' })
    end)
    pcall(function()
        MySQL.update.await('UPDATE society_ambulance_funds SET money = ? WHERE name = ?', { amount, Config.SocietyName or 'society_ambulance' })
    end)
    return amount
end

local function GetGrades()
    local ok, rows = pcall(function()
        return MySQL.query.await(
            'SELECT grade, name, label, salary FROM job_grades WHERE job_name = ? ORDER BY grade ASC',
            { Config.JobName }
        )
    end)
    if ok and rows and #rows > 0 then
        return rows
    end
    return {
        { grade = 0, name = 'recruit', label = 'Recruit',          salary = 300 },
        { grade = 1, name = 'ems',     label = 'Paramedic',        salary = 500 },
        { grade = 2, name = 'senior',  label = 'Senior Paramedic',  salary = 700 },
        { grade = 3, name = 'chief',   label = 'Chief',            salary = 900 },
        { grade = 4, name = 'boss',    label = 'Boss',             salary = 1200 },
    }
end

local function GradeLabel(grade)
    grade = tonumber(grade) or 0
    for _, g in ipairs(GetGrades()) do
        if tonumber(g.grade) == grade then
            return g.label or g.name or ('Grade ' .. grade)
        end
    end
    return 'Grade ' .. grade
end

local function GetDutyBlipName(src, xPlayer)
    if xPlayer and xPlayer.getName then
        local ok, name = pcall(xPlayer.getName, xPlayer)
        if ok and name and name ~= '' then
            return name
        end
    end
    return GetPlayerName(src) or ('Player #' .. tostring(src))
end

local function BuildDutyBlipList()
    local list = {}
    for src in pairs(onDuty) do
        if onDuty[src] == true and GetPlayerPing(src) > 0 then
            local xPlayer = GetXPlayer(src)
            if xPlayer and IsEMSPlayer(xPlayer) then
                local grade = (xPlayer.job and xPlayer.job.grade) or 0
                local ped = GetPlayerPed(src)
                local coords = ped and ped ~= 0 and GetEntityCoords(ped) or nil
                list[#list + 1] = {
                    src = tonumber(src) or src,
                    name = GetDutyBlipName(src, xPlayer),
                    rank = (xPlayer.job and xPlayer.job.grade_label) or GradeLabel(grade),
                    coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil,
                }
            end
        end
    end
    return list
end

BroadcastDutyBlips = function()
    TriggerClientEvent('ambulance:client:dutyBlipsUpdate', -1, BuildDutyBlipList())
end

RegisterNetEvent('ambulance:server:requestDutyBlips', function()
    TriggerClientEvent('ambulance:client:dutyBlipsUpdate', source, BuildDutyBlipList())
end)

CreateThread(function()
    while true do
        Wait((Config.DutyBlip and Config.DutyBlip.updateInterval) or 2000)
        BroadcastDutyBlips()
    end
end)

lib.callback.register('ambulance:server:getBossData', function(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer or not IsBossPlayer(xPlayer) then return { success = false } end

    local societyMoney = GetSocietyMoney()
    local grades = GetGrades()

    local users = {}
    local ok, res = pcall(function()
        return MySQL.query.await('SELECT identifier, firstname, lastname, job_grade FROM users WHERE job = ?', { Config.JobName })
    end)
    if ok and res then
        users = res
    else
        local ok2, res2 = pcall(function()
            return MySQL.query.await('SELECT identifier, job_grade FROM users WHERE job = ?', { Config.JobName })
        end)
        if ok2 and res2 then users = res2 end
    end

    local employees = {}
    local onlineCount, dutyCount = 0, 0
    for _, u in ipairs(users) do
        local xp = ESX.GetPlayerFromIdentifier(u.identifier)
        local online = xp ~= nil
        local duty = online and onDuty[xp.source] == true or false
        if online then onlineCount = onlineCount + 1 end
        if duty then dutyCount = dutyCount + 1 end

        local empName = ''
        if xp and xp.getName then
            empName = xp.getName()
        elseif u.firstname or u.lastname then
            empName = ((u.firstname or '') .. ' ' .. (u.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
        end
        if empName == '' then
            empName = 'Employee #' .. tostring(u.identifier):sub(-4)
        end

        employees[#employees + 1] = {
            identifier = u.identifier,
            name = empName,
            grade = tonumber(u.job_grade) or 0,
            online = online,
            duty = duty,
            source = online and xp.source or nil,
        }
    end

    return {
        success = true,
        money = societyMoney,
        employees = employees,
        grades = grades,
        stats = { total = #employees, online = onlineCount, duty = dutyCount },
        me = xPlayer.identifier or 'admin',
    }
end)

local HospitalRankOutfits = {}
local HospitalNews = {
    {
        title = 'EMS Pillbox Medical Welcome',
        content = 'Welcome to the Pillbox Hill Medical Center Executive Management Desktop.',
        author = 'Chief Administration',
        date = os.date('%Y-%m-%d %H:%M')
    }
}

ESX.RegisterServerCallback('ambulance:getBossData', function(src, cb)
    local xPlayer = GetXPlayer(src)
    if not xPlayer or not IsBossPlayer(xPlayer) then
        cb({ employees = {}, grades = {}, societyMoney = 0, rankOutfits = {}, news = {} })
        return
    end

    local societyMoney = GetSocietyMoney()
    local grades = GetGrades()

    local users = {}
    local ok, res = pcall(function()
        return MySQL.query.await('SELECT identifier, firstname, lastname, job_grade FROM users WHERE job = ?', { Config.JobName })
    end)
    if ok and res then
        users = res
    else
        local ok2, res2 = pcall(function()
            return MySQL.query.await('SELECT identifier, job_grade FROM users WHERE job = ?', { Config.JobName })
        end)
        if ok2 and res2 then users = res2 end
    end

    local employees = {}
    for _, u in ipairs(users) do
        local xp = ESX.GetPlayerFromIdentifier(u.identifier)
        local online = xp ~= nil

        local empName = ''
        if xp and xp.getName then
            empName = xp.getName()
        elseif u.firstname or u.lastname then
            empName = ((u.firstname or '') .. ' ' .. (u.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
        end
        if empName == '' then
            empName = 'Employee #' .. tostring(u.identifier):sub(-4)
        end

        employees[#employees + 1] = {
            identifier = u.identifier,
            name = empName,
            grade = tonumber(u.job_grade) or 0,
            online = online,
            source = online and xp.source or nil,
        }
    end

    cb({
        employees = employees,
        grades = grades,
        societyMoney = societyMoney,
        rankOutfits = HospitalRankOutfits,
        news = HospitalNews
    })
end)

ESX.RegisterServerCallback('ambulance:promoteEmployee', function(src, cb, identifier)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    if not identifier or identifier == xPlayer.identifier then
        cb(false, 'You cannot change your own rank!')
        return
    end

    local currentGrade = 0
    local target = ESX.GetPlayerFromIdentifier(identifier)
    if target and target.job and target.job.name == Config.JobName then
        currentGrade = tonumber(target.job.grade) or 0
    else
        local dbGrade = MySQL.scalar.await('SELECT job_grade FROM users WHERE identifier = ? AND job = ?', { identifier, Config.JobName })
        currentGrade = tonumber(dbGrade) or 0
    end

    local newGrade = currentGrade + 1
    if newGrade > (tonumber(Config.BossGrade or 4)) then
        cb(false, 'Cannot promote beyond maximum rank!')
        return
    end

    if target then
        target.setJob(Config.JobName, newGrade)
        Notify(target.source, ('You were promoted to Grade %s!'):format(newGrade), 'success')
    else
        MySQL.update.await('UPDATE users SET job_grade = ? WHERE identifier = ? AND job = ?', { newGrade, identifier, Config.JobName })
    end
    cb(true, 'Employee promoted to Grade ' .. newGrade)
end)

ESX.RegisterServerCallback('ambulance:demoteEmployee', function(src, cb, identifier)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    if not identifier or identifier == xPlayer.identifier then
        cb(false, 'You cannot change your own rank!')
        return
    end

    local currentGrade = 0
    local target = ESX.GetPlayerFromIdentifier(identifier)
    if target and target.job and target.job.name == Config.JobName then
        currentGrade = tonumber(target.job.grade) or 0
    else
        local dbGrade = MySQL.scalar.await('SELECT job_grade FROM users WHERE identifier = ? AND job = ?', { identifier, Config.JobName })
        currentGrade = tonumber(dbGrade) or 0
    end

    local newGrade = currentGrade - 1
    if newGrade < 0 then
        cb(false, 'Cannot demote below Grade 0!')
        return
    end

    if target then
        target.setJob(Config.JobName, newGrade)
        Notify(target.source, ('You were demoted to Grade %s!'):format(newGrade), 'error')
    else
        MySQL.update.await('UPDATE users SET job_grade = ? WHERE identifier = ? AND job = ?', { newGrade, identifier, Config.JobName })
    end
    cb(true, 'Employee demoted to Grade ' .. newGrade)
end)

ESX.RegisterServerCallback('ambulance:fireEmployee', function(src, cb, identifier)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    if not identifier or identifier == xPlayer.identifier then
        cb(false, 'You cannot fire yourself!')
        return
    end

    local target = ESX.GetPlayerFromIdentifier(identifier)
    if target then
        onDuty[target.source] = nil
        Player(target.source).state:set('emsDuty', false, true)
        TriggerClientEvent('ambulance:client:setDuty', target.source, false)
        target.setJob('unemployed', 0)
        Notify(target.source, 'You got fired from EMS!', 'error')
    else
        MySQL.update.await('UPDATE users SET job = ?, job_grade = ? WHERE identifier = ?', { 'unemployed', 0, identifier })
    end
    cb(true, 'Employee fired!')
end)

ESX.RegisterServerCallback('ambulance:withdrawSociety', function(src, cb, amount)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or amount > (Config.BossComputer and Config.BossComputer.maxTransaction or 10000000) then
        cb(false, 'Invalid amount!')
        return
    end

    local currentTreasury = GetSocietyMoney()
    if currentTreasury < amount then
        cb(false, 'Insufficient society treasury funds!')
        return
    end

    local newTreasury = SetSocietyMoney(currentTreasury - amount)

    if xPlayer.addMoney then
        xPlayer.addMoney(amount)
    elseif xPlayer.addAccountMoney then
        xPlayer.addAccountMoney('money', amount)
    end

    TriggerClientEvent('esx:showNotification', src, ('Withdrew ~g~$%s~s~ from society treasury to cash pocket.'):format(amount))
    cb(true, 'Withdrawal completed successfully!', newTreasury)
end)

ESX.RegisterServerCallback('ambulance:depositSociety', function(src, cb, amount)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 or amount > (Config.BossComputer and Config.BossComputer.maxTransaction or 10000000) then
        cb(false, 'Invalid amount!')
        return
    end

    local pocketCash = (xPlayer.getMoney and xPlayer.getMoney()) or (xPlayer.getAccount and xPlayer.getAccount('money') and xPlayer.getAccount('money').money) or 0
    if pocketCash < amount then
        cb(false, 'You do not have enough cash in your pocket!')
        return
    end

    if xPlayer.removeMoney then
        xPlayer.removeMoney(amount)
    elseif xPlayer.removeAccountMoney then
        xPlayer.removeAccountMoney('money', amount)
    end

    local currentTreasury = GetSocietyMoney()
    local newTreasury = SetSocietyMoney(currentTreasury + amount)

    TriggerClientEvent('esx:showNotification', src, ('Deposited ~g~$%s~s~ from cash pocket into society treasury.'):format(amount))
    cb(true, 'Deposit completed successfully!', newTreasury)
end)

ESX.RegisterServerCallback('ambulance:saveRankOutfit', function(src, cb, grade, skin)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end
    grade = tonumber(grade)
    if not grade or not skin then cb(false, 'Invalid outfit or rank!') return end

    HospitalRankOutfits[grade] = { skin = skin }
    cb(true, 'Outfit saved for Grade ' .. grade)
end)

ESX.RegisterServerCallback('ambulance:getRankOutfit', function(src, cb, grade)
    grade = tonumber(grade)
    cb(HospitalRankOutfits[grade])
end)

ESX.RegisterServerCallback('ambulance:createNews', function(src, cb, title, content)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end

    title = tostring(title or ''):gsub('^%s*(.-)%s*$', '%1')
    content = tostring(content or ''):gsub('^%s*(.-)%s*$', '%1')

    if title == '' or content == '' then
        cb(false, 'Announcement title and content cannot be empty!')
        return
    end

    local author = (xPlayer.getName and xPlayer.getName()) or ('Chief #' .. src)
    local newsItem = {
        title = title,
        content = content,
        author = author,
        date = os.date('%Y-%m-%d %H:%M')
    }
    table.insert(HospitalNews, 1, newsItem)

    local announcementMsg = ('~r~[EMS Announcement]~s~ ~y~%s~s~\n%s'):format(title, content)
    TriggerClientEvent('esx:showNotification', -1, announcementMsg)

    cb(true, 'Announcement broadcasted successfully!')
end)

ESX.RegisterServerCallback('ambulance:updateRankLabel', function(src, cb, grade, label)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end

    grade = tonumber(grade)
    label = tostring(label or ''):gsub('^%s*(.-)%s*$', '%1')
    if not grade or label == '' then
        cb(false, 'Invalid rank label!')
        return
    end

    pcall(function()
        MySQL.update.await('UPDATE job_grades SET label = ? WHERE job_name = ? AND grade = ?', { label, Config.JobName, grade })
    end)

    cb(true, 'Rank label updated to: ' .. label)
end)

ESX.RegisterServerCallback('ambulance:hirePlayer', function(src, cb, targetId, grade)
    local xPlayer = GetXPlayer(src)
    if not IsBossPlayer(xPlayer) then cb(false, 'Not authorized!') return end

    targetId = tonumber(targetId)
    grade = tonumber(grade) or 0

    if not targetId then cb(false, 'Invalid target ID!') return end
    local target = ESX.GetPlayerFromId(targetId)
    if not target then cb(false, 'Player is not online!') return end

    if target.job and target.job.name == Config.JobName then
        cb(false, 'This person is already a member of EMS!')
        return
    end

    target.setJob(Config.JobName, grade)
    Notify(targetId, ('You have been hired into EMS as Grade %s!'):format(grade), 'success')
    cb(true, 'Player successfully hired!')
end)
