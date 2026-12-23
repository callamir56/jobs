--Fixed By DevKarimi Team

local jobsHasWhitelisted = false
local hasAddonAccountTables = false

local LOCATION_TABLES = {
    wardrobe = 'jobcreator_wardrobes',
    register = 'jobcreator_registers',
    crafting = 'jobcreator_crafting',
    bossmenu = 'jobcreator_bossmenus',
    shop = 'jobcreator_shops',
    seller = 'jobcreator_sellers',
    duty = 'jobcreator_duty',
    stash = 'jobcreator_stashes',
}

local EDITABLE_LOCATION_TABLES = {
    wardrobe = 'jobcreator_wardrobes',
    register = 'jobcreator_registers',
    crafting = 'jobcreator_crafting',
    bossmenu = 'jobcreator_bossmenus',
    duty = 'jobcreator_duty',
    stash = 'jobcreator_stashes',
    shop = 'jobcreator_shops',
    seller = 'jobcreator_sellers',
}

local PUBLIC_LOCATION_TABLES = {
    wardrobe = 'jobcreator_public_wardrobes',
    register = 'jobcreator_public_registers',
    crafting = 'jobcreator_public_crafting',
    shop = 'jobcreator_public_shops',
    seller = 'jobcreator_public_sellers',
    stash = 'jobcreator_public_stashes',
}

local function SetupDatabase()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_jobs (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) UNIQUE NOT NULL,
            job_data LONGTEXT NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_wardrobes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_markers (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            marker_type VARCHAR(50) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_visual INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255',
            interaction_type VARCHAR(50) NOT NULL,
            interaction_data LONGTEXT
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_registers (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_duty (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_stashes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_stash_items (
            id INT AUTO_INCREMENT PRIMARY KEY,
            stash_id VARCHAR(100) NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            count INT NOT NULL DEFAULT 0,
            UNIQUE KEY stash_item (stash_id, item)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_seller_items (
            id INT AUTO_INCREMENT PRIMARY KEY,
            seller_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            price INT NOT NULL,
            KEY seller_id (seller_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_society (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) UNIQUE NOT NULL,
            balance INT DEFAULT 0
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_crafting (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255',
            has_recipes TINYINT DEFAULT 0
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    local hasRecipesCol = MySQL.query.await("SHOW COLUMNS FROM jobcreator_crafting LIKE 'has_recipes'")
    if not hasRecipesCol or #hasRecipesCol == 0 then
        pcall(function()
            MySQL.query.await('ALTER TABLE jobcreator_crafting ADD COLUMN has_recipes TINYINT DEFAULT 0')
        end)
    end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_bossmenus (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_wardrobes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_registers (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_crafting (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255',
            has_recipes TINYINT DEFAULT 0
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_shops (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            ped_model VARCHAR(50) DEFAULT 'a_m_y_business_01',
            heading FLOAT NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_sellers (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            ped_model VARCHAR(50) DEFAULT 'a_m_y_business_01',
            heading FLOAT NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_stashes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            marker_type INT DEFAULT 2,
            marker_size FLOAT DEFAULT 0.3,
            marker_color VARCHAR(50) DEFAULT '255,200,0,255'
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_shop_items (
            id INT AUTO_INCREMENT PRIMARY KEY,
            shop_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            price INT NOT NULL,
            KEY shop_id (shop_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_seller_items (
            id INT AUTO_INCREMENT PRIMARY KEY,
            seller_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            price INT NOT NULL,
            KEY seller_id (seller_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_public_recipes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            crafting_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            amount INT NOT NULL DEFAULT 1,
            time INT NOT NULL DEFAULT 5,
            ingredients LONGTEXT NOT NULL,
            KEY crafting_id (crafting_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_recipes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            crafting_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            amount INT NOT NULL DEFAULT 1,
            time INT NOT NULL DEFAULT 5,
            ingredients LONGTEXT NOT NULL,
            KEY crafting_id (crafting_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_shops (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            ped_model VARCHAR(50) DEFAULT 'a_m_y_business_01',
            heading FLOAT NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_sellers (
            id INT AUTO_INCREMENT PRIMARY KEY,
            job_name VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            coords VARCHAR(100) NOT NULL,
            ped_model VARCHAR(50) DEFAULT 'a_m_y_business_01',
            heading FLOAT NOT NULL
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS jobcreator_shop_items (
            id INT AUTO_INCREMENT PRIMARY KEY,
            shop_id INT NOT NULL,
            item VARCHAR(50) NOT NULL,
            label VARCHAR(100) NOT NULL,
            price INT NOT NULL,
            KEY shop_id (shop_id)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])

    local whitelistedCol = MySQL.query.await("SHOW COLUMNS FROM jobs LIKE 'whitelisted'")
    jobsHasWhitelisted = whitelistedCol and #whitelistedCol > 0 or false

    local addonTbl = MySQL.query.await("SHOW TABLES LIKE 'addon_account'")
    local addonDataTbl = MySQL.query.await("SHOW TABLES LIKE 'addon_account_data'")
    hasAddonAccountTables = (addonTbl and #addonTbl > 0) and (addonDataTbl and #addonDataTbl > 0) or false

    print('^2[JobCreator]^7 Database tables verified successfully!')
end

local function NormalizeGrades(rawGrades)
    local byLevel = {}
    local levels = {}

    if type(rawGrades) == 'table' then
        for k, v in pairs(rawGrades) do
            local level = tonumber(k)
            if level and type(v) == 'table' then
                level = math.floor(level)
                if level >= 0 and not byLevel[level] then
                    byLevel[level] = v
                    table.insert(levels, level)
                end
            end
        end
    end

    table.sort(levels)

    local highestBossLevel = nil
    for _, lvl in ipairs(levels) do
        if byLevel[lvl].isboss then
            highestBossLevel = lvl
        end
    end

    local normalizedGrades = {}
    local orderedRows = {}
    local bossGradesMap = {}
    local usedNames = {}

    for _, lvl in ipairs(levels) do
        local g = byLevel[lvl]
        local label = tostring(g.name or g.label or ('Grade ' .. lvl))
        local salary = math.max(0, math.floor(tonumber(g.payment or g.salary) or 0))
        local isBoss = g.isboss and true or false

        local gradeName
        if highestBossLevel ~= nil and lvl == highestBossLevel then
            gradeName = 'boss'
        else
            gradeName = SanitizeGradeName(g.grade_name or label, 'grade_' .. lvl)
            if gradeName == 'boss' and not isBoss then
                gradeName = 'grade_' .. lvl
            end
        end

        if usedNames[gradeName] then
            gradeName = (gradeName:sub(1, 44) .. '_' .. lvl)
        end
        usedNames[gradeName] = true

        normalizedGrades[tostring(lvl)] = {
            name = label,
            grade_name = gradeName,
            payment = salary,
            salary = salary,
            isboss = isBoss
        }

        table.insert(orderedRows, {
            grade = lvl,
            name = gradeName,
            label = label,
            salary = salary,
            isboss = isBoss
        })

        if isBoss then
            bossGradesMap[tostring(lvl)] = true
        end
    end

    return normalizedGrades, orderedRows, bossGradesMap
end

local function EnsureSocietyAccount(jobName, jobLabel)
    MySQL.query.await('INSERT IGNORE INTO jobcreator_society (job_name, balance) VALUES (?, 0)', { jobName })

    if hasAddonAccountTables and Config.Society == 'esx_addonaccount' then
        local societyName = 'society_' .. jobName
        MySQL.query.await('INSERT IGNORE INTO addon_account (name, label, shared) VALUES (?, ?, 1)', { societyName, jobLabel })
        local exists = MySQL.scalar.await('SELECT COUNT(*) FROM addon_account_data WHERE account_name = ? AND owner IS NULL', { societyName })
        if not exists or exists == 0 then
            MySQL.query.await('INSERT INTO addon_account_data (account_name, money, owner) VALUES (?, 0, NULL)', { societyName })
        end

        if GetResourceState('esx_society') == 'started' then
            pcall(function()
                TriggerEvent('esx_society:registerSociety', jobName, jobLabel, societyName, societyName, societyName, { type = 'public' })
            end)
        end
    end
end

local function SyncJobToESXDatabase(jobName, jobLabel, orderedRows, whitelisted, overwriteGrades)
    if jobsHasWhitelisted then
        MySQL.query.await([[
            INSERT INTO jobs (name, label, whitelisted)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE label = VALUES(label), whitelisted = VALUES(whitelisted)
        ]], { jobName, jobLabel, whitelisted and 1 or 0 })
    else
        MySQL.query.await([[
            INSERT INTO jobs (name, label)
            VALUES (?, ?)
            ON DUPLICATE KEY UPDATE label = VALUES(label)
        ]], { jobName, jobLabel })
    end

    local shouldWriteGrades = overwriteGrades
    if not shouldWriteGrades then
        local count = MySQL.scalar.await('SELECT COUNT(*) FROM job_grades WHERE job_name = ?', { jobName })
        shouldWriteGrades = (not count or count == 0)
    end

    if shouldWriteGrades then
        MySQL.query.await('DELETE FROM job_grades WHERE job_name = ?', { jobName })
        for _, row in ipairs(orderedRows) do
            MySQL.query.await([[
                INSERT INTO job_grades (job_name, grade, name, label, salary, skin_male, skin_female)
                VALUES (?, ?, ?, ?, ?, '{}', '{}')
            ]], { jobName, row.grade, row.name, row.label, row.salary })
        end
    end

    EnsureSocietyAccount(jobName, jobLabel)
end

local function RefreshESXJobs()
    if ESX.RefreshJobs then
        pcall(function()
            ESX.RefreshJobs()
        end)
    end
end

local function BroadcastBossGrades(targetSrc)
    TriggerClientEvent('jobcreator:client:receiveBossGrades', targetSrc or -1, BossGradesCache)
end

local function LoadCustomJobsOnStartup()
    local result = MySQL.query.await('SELECT job_name, job_data FROM jobcreator_jobs')
    if not result then return end

    BossGradesCache = {}
    JobDefaultsCache = {}

    for _, v in ipairs(result) do
        local ok, jobData = pcall(json.decode, v.job_data)
        if ok and type(jobData) == 'table' then
            local normalizedGrades, orderedRows, bossGradesMap = NormalizeGrades(jobData.grades)
            if #orderedRows > 0 then
                SyncJobToESXDatabase(v.job_name, jobData.label or v.job_name, orderedRows, jobData.whitelisted, false)
                BossGradesCache[v.job_name] = bossGradesMap
                JobDefaultsCache[v.job_name] = {
                    defaultduty = jobData.defaultduty ~= nil and jobData.defaultduty or Config.DefaultJobSettings.defaultduty,
                    offdutyPay = jobData.offdutyPay ~= nil and jobData.offdutyPay or Config.DefaultJobSettings.offdutyPay
                }
                print('^2[JobCreator]^7 Loaded job: ^3' .. v.job_name .. '^7 (' .. (jobData.label or v.job_name) .. ')')
            end
        end
    end

    RefreshESXJobs()
    BroadcastBossGrades(-1)
    print('^2[JobCreator]^7 Successfully loaded ' .. #result .. ' custom jobs into ESX!')
end

MySQL.ready(function()
    SetupDatabase()
    Wait(500)
    LoadCustomJobsOnStartup()
end)

local function RequireAdmin(src)
    if not HasJobCreatorPermission(src) then
        NotifyPlayer(src, 'You do not have permission to use Job Creator!', 'error')
        return false
    end
    return true
end

RegisterNetEvent('jobcreator:server:loadJobs', function(targetSrc)
    local src = targetSrc or source
    if not RequireAdmin(src) then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_jobs', {}, function(result)
        local jobs = {}
        for _, v in pairs(result or {}) do
            local ok, decoded = pcall(json.decode, v.job_data)
            if ok and type(decoded) == 'table' then
                local normalizedGrades = NormalizeGrades(decoded.grades)
                decoded.grades = normalizedGrades
                jobs[v.job_name] = decoded
            end
        end
        TriggerClientEvent('jobcreator:client:receiveJobs', src, jobs)
    end)
end)

RegisterNetEvent('jobcreator:server:getAllJobs', function(locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local allJobs = {}
    local esxJobs = ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {}
    for jobName, jobData in pairs(esxJobs) do
        allJobs[jobName] = jobData.label or jobName
    end

    TriggerClientEvent('jobcreator:client:showJobSelection', src, allJobs, locationType)
end)

RegisterNetEvent('jobcreator:server:createJob', function(jobData)
    local src = source
    if not RequireAdmin(src) then return end
    if type(jobData) ~= 'table' then return end

    local jobName = SanitizeJobName(jobData.name)
    if not jobName then
        NotifyPlayer(src, 'Invalid job name! Use letters, numbers, or underscores.', 'error')
        return
    end

    local jobLabel = tostring(jobData.label or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if jobLabel == '' then
        NotifyPlayer(src, 'Job label is required!', 'error')
        return
    end

    local normalizedGrades, orderedRows, bossGradesMap = NormalizeGrades(jobData.grades)
    if #orderedRows == 0 then
        NotifyPlayer(src, 'At least one rank/grade is required!', 'error')
        return
    end

    local storedData = {
        name = jobName,
        label = jobLabel,
        defaultduty = jobData.defaultduty ~= nil and (jobData.defaultduty and true or false) or Config.DefaultJobSettings.defaultduty,
        offdutyPay = jobData.offdutyPay ~= nil and (jobData.offdutyPay and true or false) or Config.DefaultJobSettings.offdutyPay,
        whitelisted = jobData.whitelisted ~= nil and (jobData.whitelisted and true or false) or Config.DefaultJobSettings.whitelisted,
        grades = normalizedGrades
    }

    local existing = MySQL.scalar.await('SELECT COUNT(*) FROM jobcreator_jobs WHERE job_name = ?', { jobName })
    if existing and existing > 0 then
        NotifyPlayer(src, 'A custom job with name "' .. jobName .. '" already exists!', 'error')
        return
    end

    local ok, err = pcall(function()
        MySQL.insert.await('INSERT INTO jobcreator_jobs (job_name, job_data) VALUES (?, ?)', {
            jobName,
            json.encode(storedData)
        })
        SyncJobToESXDatabase(jobName, jobLabel, orderedRows, storedData.whitelisted, true)
    end)

    if not ok then
        print('^1[JobCreator]^7 Failed to create job: ' .. tostring(err))
        NotifyPlayer(src, 'Failed to create job in database!', 'error')
        return
    end

    BossGradesCache[jobName] = bossGradesMap
    JobDefaultsCache[jobName] = {
        defaultduty = storedData.defaultduty,
        offdutyPay = storedData.offdutyPay
    }

    RefreshESXJobs()
    BroadcastBossGrades(-1)

    NotifyPlayer(src, 'Job "' .. jobName .. '" created successfully!', 'success')
    NotifyPlayer(src, 'Use: /setjob [id] ' .. jobName .. ' [grade]', 'info', 8000)
    TriggerEvent('jobcreator:server:loadJobs', src)

    print('^2[JobCreator]^7 Created new ESX job: ^3' .. jobName .. '^7 (' .. jobLabel .. ')')
end)

RegisterNetEvent('jobcreator:server:updateJob', function(jobName, jobData)
    local src = source
    if not RequireAdmin(src) then return end
    if type(jobData) ~= 'table' then return end

    local cleanName = SanitizeJobName(jobName)
    if not cleanName then
        NotifyPlayer(src, 'Invalid job name!', 'error')
        return
    end

    local jobLabel = tostring(jobData.label or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if jobLabel == '' then
        NotifyPlayer(src, 'Job label is required!', 'error')
        return
    end

    local normalizedGrades, orderedRows, bossGradesMap = NormalizeGrades(jobData.grades)
    if #orderedRows == 0 then
        NotifyPlayer(src, 'At least one rank/grade is required!', 'error')
        return
    end

    local storedData = {
        name = cleanName,
        label = jobLabel,
        defaultduty = jobData.defaultduty ~= nil and (jobData.defaultduty and true or false) or Config.DefaultJobSettings.defaultduty,
        offdutyPay = jobData.offdutyPay ~= nil and (jobData.offdutyPay and true or false) or Config.DefaultJobSettings.offdutyPay,
        whitelisted = jobData.whitelisted ~= nil and (jobData.whitelisted and true or false) or Config.DefaultJobSettings.whitelisted,
        grades = normalizedGrades
    }

    local affected = MySQL.update.await('UPDATE jobcreator_jobs SET job_data = ? WHERE job_name = ?', {
        json.encode(storedData),
        cleanName
    })

    if affected and affected > 0 then
        SyncJobToESXDatabase(cleanName, jobLabel, orderedRows, storedData.whitelisted, true)
        BossGradesCache[cleanName] = bossGradesMap
        JobDefaultsCache[cleanName] = {
            defaultduty = storedData.defaultduty,
            offdutyPay = storedData.offdutyPay
        }

        RefreshESXJobs()
        BroadcastBossGrades(-1)

        NotifyPlayer(src, 'Job updated successfully!', 'success')
        TriggerEvent('jobcreator:server:loadJobs', src)
    else
        NotifyPlayer(src, 'Failed to update job!', 'error')
    end
end)

RegisterNetEvent('jobcreator:server:deleteJob', function(jobName)
    local src = source
    if not RequireAdmin(src) then return end

    local cleanName = SanitizeJobName(jobName)
    if not cleanName or cleanName == 'unemployed' then
        NotifyPlayer(src, 'Cannot delete this job!', 'error')
        return
    end

    local affected = MySQL.update.await('DELETE FROM jobcreator_jobs WHERE job_name = ?', { cleanName })
    if not affected or affected == 0 then
        NotifyPlayer(src, 'Failed to delete job!', 'error')
        return
    end

    local xPlayers = ESX.GetExtendedPlayers and ESX.GetExtendedPlayers('job', cleanName) or {}
    for _, xTarget in ipairs(xPlayers) do
        xTarget.setJob('unemployed', 0)
        NotifyPlayer(xTarget.source, 'Your job was removed; you are now unemployed.', 'error')
    end

    MySQL.query.await("UPDATE users SET job = 'unemployed', job_grade = 0 WHERE job = ?", { cleanName })
    MySQL.query.await('DELETE FROM job_grades WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobs WHERE name = ?', { cleanName })

    MySQL.query.await('DELETE FROM jobcreator_recipes WHERE crafting_id IN (SELECT id FROM jobcreator_crafting WHERE job_name = ?)', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_shop_items WHERE shop_id IN (SELECT id FROM jobcreator_shops WHERE job_name = ?)', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_seller_items WHERE seller_id IN (SELECT id FROM jobcreator_sellers WHERE job_name = ?)', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_wardrobes WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_registers WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_crafting WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_bossmenus WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_shops WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_sellers WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_duty WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_stashes WHERE job_name = ?', { cleanName })
    MySQL.query.await('DELETE FROM jobcreator_society WHERE job_name = ?', { cleanName })

    if hasAddonAccountTables then
        local societyName = 'society_' .. cleanName
        MySQL.query.await('DELETE FROM addon_account_data WHERE account_name = ?', { societyName })
        MySQL.query.await('DELETE FROM addon_account WHERE name = ?', { societyName })
    end

    BossGradesCache[cleanName] = nil
    JobDefaultsCache[cleanName] = nil

    RefreshESXJobs()
    BroadcastBossGrades(-1)

    NotifyPlayer(src, 'Job deleted successfully!', 'success')
    TriggerEvent('jobcreator:server:loadJobs', src)
    TriggerEvent('jobcreator:server:loadLocations', -1)
end)

local function CreateMarkerLocation(src, tableName, data, successMsg, failMsg)
    if type(data) ~= 'table' or not data.coords then return end
    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then
        NotifyPlayer(src, 'Invalid location data!', 'error')
        return
    end

    local coordsString = string.format('%.2f,%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z, data.coords.w or 0.0)
    MySQL.Async.insert(
        'INSERT INTO ' .. tableName .. ' (job_name, label, coords, marker_type, marker_size, marker_color) VALUES (?, ?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tonumber(data.markerType) or 2, tonumber(data.markerSize) or 0.3, tostring(data.markerColor or '255,200,0,255') },
        function(id)
            if id then
                NotifyPlayer(src, successMsg, 'success')
                TriggerEvent('jobcreator:server:loadLocations', -1)
            else
                NotifyPlayer(src, failMsg, 'error')
            end
        end
    )
end

RegisterNetEvent('jobcreator:server:createWardrobe', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_wardrobes', data, 'Wardrobe created successfully!', 'Failed to create wardrobe!')
end)

RegisterNetEvent('jobcreator:server:createRegister', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_registers', data, 'Register created successfully!', 'Failed to create register!')
end)

RegisterNetEvent('jobcreator:server:createCrafting', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_crafting', data, 'Crafting station created successfully!', 'Failed to create crafting station!')
end)

RegisterNetEvent('jobcreator:server:createBossMenu', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_bossmenus', data, 'Boss menu created successfully!', 'Failed to create boss menu!')
end)

RegisterNetEvent('jobcreator:server:createDuty', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_duty', data, 'Duty location created successfully!', 'Failed to create duty location!')
end)

RegisterNetEvent('jobcreator:server:createStash', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreateMarkerLocation(src, 'jobcreator_stashes', data, 'Stash created successfully!', 'Failed to create stash!')
end)

RegisterNetEvent('jobcreator:server:createCraftingAndRecipe', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then
        NotifyPlayer(src, 'Invalid crafting station data!', 'error')
        return
    end

    local coordsString = string.format('%.2f,%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z, data.coords.w or 0.0)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_crafting (job_name, label, coords, marker_type, marker_size, marker_color) VALUES (?, ?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tonumber(data.markerType) or 2, tonumber(data.markerSize) or 0.3, tostring(data.markerColor or '255,200,0,255') },
        function(craftingId)
            if craftingId then
                TriggerClientEvent('jobcreator:client:startRecipeCreation', src, craftingId)
            else
                NotifyPlayer(src, 'Failed to create crafting station!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:getEmployees', function(jobName)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    local esxJobs = ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {}
    local jobDef = esxJobs[jobName]

    MySQL.Async.fetchAll('SELECT identifier, firstname, lastname, job, job_grade FROM users WHERE job = ?', { jobName }, function(result)
        local employees = {}
        for _, v in pairs(result or {}) do
            local gradeKey = tostring(v.job_grade or 0)
            local gradeLabel = (jobDef and jobDef.grades and jobDef.grades[gradeKey] and jobDef.grades[gradeKey].label) or ('Grade ' .. gradeKey)
            local fullName = ((v.firstname or '') .. ' ' .. (v.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
            if fullName == '' then fullName = v.identifier end

            table.insert(employees, {
                identifier = v.identifier,
                name = fullName,
                grade = tonumber(v.job_grade) or 0,
                gradeName = gradeLabel
            })
        end

        TriggerClientEvent('jobcreator:client:showEmployees', src, jobName, employees)
    end)
end)

RegisterNetEvent('jobcreator:server:hireEmployee', function(playerId, jobName, grade)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local targetId = ParsePositiveInt(playerId)
    local gradeNum = math.max(0, math.floor(tonumber(grade) or 0))

    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    if not targetId then
        NotifyPlayer(src, 'Invalid player ID!', 'error')
        return
    end

    local xTarget = ESX.GetPlayerFromId(targetId)
    if not xTarget then
        NotifyPlayer(src, 'Player not found!', 'error')
        return
    end

    if ESX.DoesJobExist and not ESX.DoesJobExist(jobName, gradeNum) then
        NotifyPlayer(src, 'That grade does not exist for this job!', 'error')
        return
    end

    xTarget.setJob(jobName, gradeNum)
    NotifyPlayer(src, 'Employee hired successfully!', 'success')
    NotifyPlayer(xTarget.source, 'You have been hired as ' .. (xTarget.job.grade_label or '') .. '!', 'success')
end)

RegisterNetEvent('jobcreator:server:getSocietyBalance', function(jobName)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    GetSocietyBalance(jobName, function(balance)
        TriggerClientEvent('jobcreator:client:showSocietyMenu', src, jobName, balance)
    end)
end)

RegisterNetEvent('jobcreator:server:depositMoney', function(jobName, amount)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local cleanAmount = ParsePositiveInt(amount)

    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    if not cleanAmount then
        NotifyPlayer(src, 'Invalid amount!', 'error')
        return
    end

    if xPlayer.getMoney() < cleanAmount then
        NotifyPlayer(src, 'Not enough cash!', 'error')
        return
    end

    xPlayer.removeMoney(cleanAmount, 'society-deposit')
    AddSocietyMoney(jobName, cleanAmount, function(_, newBalance)
        NotifyPlayer(src, 'Deposited $' .. cleanAmount, 'success')
        TriggerClientEvent('jobcreator:client:showSocietyMenu', src, jobName, newBalance)
    end)
end)

RegisterNetEvent('jobcreator:server:withdrawMoney', function(jobName, amount)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local cleanAmount = ParsePositiveInt(amount)

    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    if not cleanAmount then
        NotifyPlayer(src, 'Invalid amount!', 'error')
        return
    end

    RemoveSocietyMoney(jobName, cleanAmount, function(success, newBalance)
        if success then
            xPlayer.addMoney(cleanAmount, 'society-withdraw')
            NotifyPlayer(src, 'Withdrew $' .. cleanAmount, 'success')
            TriggerClientEvent('jobcreator:client:showSocietyMenu', src, jobName, newBalance)
        else
            NotifyPlayer(src, 'Not enough money in society!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:getWardrobes', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_wardrobes') or {}, 'wardrobe')
end)

RegisterNetEvent('jobcreator:server:getRegisters', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_registers') or {}, 'register')
end)

RegisterNetEvent('jobcreator:server:getCraftingStations', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_crafting') or {}, 'crafting')
end)

RegisterNetEvent('jobcreator:server:getBossMenus', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_bossmenus') or {}, 'bossmenu')
end)

RegisterNetEvent('jobcreator:server:getShops', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_shops') or {}, 'shop')
end)

RegisterNetEvent('jobcreator:server:getSellers', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_sellers') or {}, 'seller')
end)

RegisterNetEvent('jobcreator:server:getDutyLocations', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_duty') or {}, 'duty')
end)

RegisterNetEvent('jobcreator:server:getStashes', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showRemoveList', src, MySQL.query.await('SELECT * FROM jobcreator_stashes') or {}, 'stash')
end)

RegisterNetEvent('jobcreator:server:removeLocation', function(id, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local tableName = LOCATION_TABLES[locationType]
    local locId = ParsePositiveInt(id)
    if not tableName or not locId then
        NotifyPlayer(src, 'Invalid location!', 'error')
        return
    end

    if locationType == 'crafting' then
        MySQL.Async.execute('DELETE FROM jobcreator_recipes WHERE crafting_id = ?', { locId })
    elseif locationType == 'shop' then
        MySQL.Async.execute('DELETE FROM jobcreator_shop_items WHERE shop_id = ?', { locId })
    elseif locationType == 'seller' then
        MySQL.Async.execute('DELETE FROM jobcreator_seller_items WHERE seller_id = ?', { locId })
    end

    MySQL.Async.execute('DELETE FROM ' .. tableName .. ' WHERE id = ?', { locId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Location removed successfully!', 'success')
            TriggerEvent('jobcreator:server:loadLocations', -1)
        else
            NotifyPlayer(src, 'Failed to remove location!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:getWardrobesForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_wardrobes') or {}, 'wardrobe')
end)

RegisterNetEvent('jobcreator:server:getRegistersForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_registers') or {}, 'register')
end)

RegisterNetEvent('jobcreator:server:getCraftingForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_crafting') or {}, 'crafting')
end)

RegisterNetEvent('jobcreator:server:getBossMenusForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_bossmenus') or {}, 'bossmenu')
end)

RegisterNetEvent('jobcreator:server:getShopsForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_shops') or {}, 'shop')
end)

RegisterNetEvent('jobcreator:server:getSellersForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_sellers') or {}, 'seller')
end)

RegisterNetEvent('jobcreator:server:getDutyForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_duty') or {}, 'duty')
end)

RegisterNetEvent('jobcreator:server:getStashesForEdit', function()
    local src = source
    if not RequireAdmin(src) then return end
    TriggerClientEvent('jobcreator:client:showEditList', src, MySQL.query.await('SELECT * FROM jobcreator_stashes') or {}, 'stash')
end)

RegisterNetEvent('jobcreator:server:updateLocationLabel', function(id, newLabel, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local tableName = EDITABLE_LOCATION_TABLES[locationType]
    local locId = ParsePositiveInt(id)
    if not tableName or not locId or type(newLabel) ~= 'string' or newLabel == '' then return end

    MySQL.Async.execute('UPDATE ' .. tableName .. ' SET label = ? WHERE id = ?', { newLabel, locId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Label updated successfully!', 'success')
            TriggerEvent('jobcreator:server:loadLocations', -1)
        else
            NotifyPlayer(src, 'Failed to update label!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:updateLocationCoords', function(id, coords, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local tableName = EDITABLE_LOCATION_TABLES[locationType]
    local locId = ParsePositiveInt(id)
    if not tableName or not locId or not coords then return end

    local coordsString
    if locationType == 'shop' or locationType == 'seller' then
        coordsString = string.format('%.2f,%.2f,%.2f', coords.x, coords.y, coords.z)
        MySQL.Async.execute('UPDATE ' .. tableName .. ' SET coords = ?, heading = ? WHERE id = ?', { coordsString, coords.w or 0.0, locId }, function(affectedRows)
            if affectedRows and affectedRows > 0 then
                NotifyPlayer(src, 'Location moved successfully!', 'success')
                TriggerEvent('jobcreator:server:loadLocations', -1)
            else
                NotifyPlayer(src, 'Failed to move location!', 'error')
            end
        end)
    else
        coordsString = string.format('%.2f,%.2f,%.2f,%.2f', coords.x, coords.y, coords.z, coords.w or 0.0)
        MySQL.Async.execute('UPDATE ' .. tableName .. ' SET coords = ? WHERE id = ?', { coordsString, locId }, function(affectedRows)
            if affectedRows and affectedRows > 0 then
                NotifyPlayer(src, 'Location moved successfully!', 'success')
                TriggerEvent('jobcreator:server:loadLocations', -1)
            else
                NotifyPlayer(src, 'Failed to move location!', 'error')
            end
        end)
    end
end)

RegisterNetEvent('jobcreator:server:getAllJobsForEdit', function(locationId, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local allJobs = {}
    local esxJobs = ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {}
    for jobName, jobData in pairs(esxJobs) do
        allJobs[jobName] = jobData.label or jobName
    end

    TriggerClientEvent('jobcreator:client:showJobChangeDialog', src, locationId, locationType, allJobs)
end)

RegisterNetEvent('jobcreator:server:updateLocationJob', function(id, newJob, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local tableName = EDITABLE_LOCATION_TABLES[locationType]
    local locId = ParsePositiveInt(id)
    local cleanJob = SanitizeJobName(newJob)
    if not tableName or not locId or not cleanJob then return end

    MySQL.Async.execute('UPDATE ' .. tableName .. ' SET job_name = ? WHERE id = ?', { cleanJob, locId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Job changed successfully!', 'success')
            TriggerEvent('jobcreator:server:loadLocations', -1)
        else
            NotifyPlayer(src, 'Failed to change job!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:createShop', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_shops (job_name, label, coords, ped_model, heading) VALUES (?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(id)
            if id then
                NotifyPlayer(src, 'Shop created successfully!', 'success')
                TriggerEvent('jobcreator:server:loadLocations', -1)
            else
                NotifyPlayer(src, 'Failed to create shop!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:createShopWithItems', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_shops (job_name, label, coords, ped_model, heading) VALUES (?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(shopId)
            if shopId then
                TriggerClientEvent('jobcreator:client:startShopItemCreation', src, shopId)
            else
                NotifyPlayer(src, 'Failed to create shop!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:addShopItemOnCreate', function(shopId, itemData)
    local src = source
    if not RequireAdmin(src) then return end

    local sId = ParsePositiveInt(shopId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_shop_items (shop_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to shop!', 'success')
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:getShopItems', function(shopId, targetSrc)
    local src = targetSrc or source
    local sId = ParsePositiveInt(shopId)
    if not sId then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_shop_items WHERE shop_id = ?', { sId }, function(result)
        local items = {}
        for _, v in pairs(result or {}) do
            table.insert(items, {
                id = v.id,
                item = v.item,
                label = v.label,
                price = v.price
            })
        end
        TriggerClientEvent('jobcreator:client:showShop', src, items, sId)
    end)
end)

RegisterNetEvent('jobcreator:server:addShopItem', function(shopId, itemData)
    local src = source
    local sId = ParsePositiveInt(shopId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    local shop = MySQL.single.await('SELECT job_name FROM jobcreator_shops WHERE id = ?', { sId })
    if not shop or not IsBossOrAdmin(src, shop.job_name) then
        NotifyPlayer(src, 'Not authorized!', 'error')
        return
    end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_shop_items (shop_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to shop!', 'success')
                TriggerEvent('jobcreator:server:getShopItems', sId, src)
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:removeShopItem', function(itemId, shopId)
    local src = source
    local iId = ParsePositiveInt(itemId)
    local sId = ParsePositiveInt(shopId)
    if not iId or not sId then return end

    local shop = MySQL.single.await('SELECT job_name FROM jobcreator_shops WHERE id = ?', { sId })
    if not shop or not IsBossOrAdmin(src, shop.job_name) then
        NotifyPlayer(src, 'Not authorized!', 'error')
        return
    end

    MySQL.Async.execute('DELETE FROM jobcreator_shop_items WHERE id = ? AND shop_id = ?', { iId, sId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Item removed from shop!', 'success')
            TriggerEvent('jobcreator:server:getShopItems', sId, src)
        else
            NotifyPlayer(src, 'Failed to remove item!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:buyShopItem', function(itemId, shopId, amount, isPublic)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local iId = ParsePositiveInt(itemId)
    local sId = ParsePositiveInt(shopId)
    local qty = ParsePositiveInt(amount, 1000)

    if not xPlayer or not iId or not sId or not qty then return end

    local tbl = isPublic and 'jobcreator_public_shop_items' or 'jobcreator_shop_items'
    local row = MySQL.single.await('SELECT item, label, price FROM ' .. tbl .. ' WHERE id = ? AND shop_id = ?', { iId, sId })
    if not row or not row.price or row.price < 0 then
        NotifyPlayer(src, 'Item not found!', 'error')
        return
    end

    local totalPrice = row.price * qty
    if xPlayer.getMoney() < totalPrice then
        NotifyPlayer(src, 'Not enough cash!', 'error')
        return
    end

    if not CanPlayerCarry(xPlayer, row.item, qty) then
        NotifyPlayer(src, 'You cannot carry that many items!', 'error')
        return
    end

    xPlayer.removeMoney(totalPrice, 'shop-purchase')
    xPlayer.addInventoryItem(row.item, qty)
    NotifyPlayer(src, 'Purchased ' .. qty .. 'x ' .. (row.label or row.item) .. ' for $' .. totalPrice, 'success')
end)

RegisterNetEvent('jobcreator:server:createSeller', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_sellers (job_name, label, coords, ped_model, heading) VALUES (?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(id)
            if id then
                NotifyPlayer(src, 'Seller created successfully!', 'success')
                TriggerEvent('jobcreator:server:loadLocations', -1)
            else
                NotifyPlayer(src, 'Failed to create seller!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:createSellerWithItems', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local jobName = SanitizeJobName(data.job)
    local label = tostring(data.label or '')
    if not jobName or label == '' then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_sellers (job_name, label, coords, ped_model, heading) VALUES (?, ?, ?, ?, ?)',
        { jobName, label, coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(sellerId)
            if sellerId then
                TriggerClientEvent('jobcreator:client:startSellerItemCreation', src, sellerId)
            else
                NotifyPlayer(src, 'Failed to create seller!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:addSellerItemOnCreate', function(sellerId, itemData)
    local src = source
    if not RequireAdmin(src) then return end

    local sId = ParsePositiveInt(sellerId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_seller_items (seller_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to seller!', 'success')
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:getSellerItems', function(sellerId, targetSrc)
    local src = targetSrc or source
    local sId = ParsePositiveInt(sellerId)
    if not sId then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_seller_items WHERE seller_id = ?', { sId }, function(result)
        local items = {}
        for _, v in pairs(result or {}) do
            table.insert(items, {
                id = v.id,
                item = v.item,
                label = v.label,
                price = v.price
            })
        end
        TriggerClientEvent('jobcreator:client:showSellerShop', src, items, sId)
    end)
end)

RegisterNetEvent('jobcreator:server:addSellerItem', function(sellerId, itemData)
    local src = source
    local sId = ParsePositiveInt(sellerId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    local seller = MySQL.single.await('SELECT job_name FROM jobcreator_sellers WHERE id = ?', { sId })
    if not seller or not IsBossOrAdmin(src, seller.job_name) then
        NotifyPlayer(src, 'Not authorized!', 'error')
        return
    end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_seller_items (seller_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to seller!', 'success')
                TriggerEvent('jobcreator:server:getSellerItems', sId, src)
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:removeSellerItem', function(itemId, sellerId)
    local src = source
    local iId = ParsePositiveInt(itemId)
    local sId = ParsePositiveInt(sellerId)
    if not iId or not sId then return end

    local seller = MySQL.single.await('SELECT job_name FROM jobcreator_sellers WHERE id = ?', { sId })
    if not seller or not IsBossOrAdmin(src, seller.job_name) then
        NotifyPlayer(src, 'Not authorized!', 'error')
        return
    end

    MySQL.Async.execute('DELETE FROM jobcreator_seller_items WHERE id = ? AND seller_id = ?', { iId, sId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Item removed from seller!', 'success')
            TriggerEvent('jobcreator:server:getSellerItems', sId, src)
        else
            NotifyPlayer(src, 'Failed to remove item!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:sellToSeller', function(itemId, sellerId, amount, isPublic)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local iId = ParsePositiveInt(itemId)
    local sId = ParsePositiveInt(sellerId)
    local qty = ParsePositiveInt(amount, 1000)

    if not xPlayer or not iId or not sId or not qty then return end

    local tbl = isPublic and 'jobcreator_public_seller_items' or 'jobcreator_seller_items'
    local row = MySQL.single.await('SELECT item, label, price FROM ' .. tbl .. ' WHERE id = ? AND seller_id = ?', { iId, sId })
    if not row or not row.price or row.price < 0 then
        NotifyPlayer(src, 'Item not found!', 'error')
        return
    end

    local count = GetPlayerItemCount(xPlayer, row.item)
    if count < qty then
        NotifyPlayer(src, 'You don\'t have enough ' .. (row.label or row.item) .. '!', 'error')
        return
    end

    local totalPrice = row.price * qty
    xPlayer.removeInventoryItem(row.item, qty)
    xPlayer.addMoney(totalPrice, 'seller-sale')
    NotifyPlayer(src, 'Sold ' .. qty .. 'x ' .. (row.label or row.item) .. ' for $' .. totalPrice, 'success')
end)

RegisterNetEvent('jobcreator:server:loadPublicLocations', function(targetSrc)
    local src = targetSrc or source

    local wardrobes = MySQL.query.await('SELECT * FROM jobcreator_public_wardrobes') or {}
    local registers = MySQL.query.await('SELECT * FROM jobcreator_public_registers') or {}
    local crafting = MySQL.query.await('SELECT * FROM jobcreator_public_crafting') or {}
    local shops = MySQL.query.await('SELECT * FROM jobcreator_public_shops') or {}
    local sellers = MySQL.query.await('SELECT * FROM jobcreator_public_sellers') or {}
    local stashes = MySQL.query.await('SELECT * FROM jobcreator_public_stashes') or {}

    TriggerClientEvent('jobcreator:client:receivePublicLocations', src, {
        wardrobes = wardrobes,
        registers = registers,
        crafting = crafting,
        shops = shops,
        sellers = sellers,
        stashes = stashes
    })
end)

local function CreatePublicMarker(src, tableName, data, successMsg, failMsg)
    if type(data) ~= 'table' or not data.coords then return end
    local label = tostring(data.label or '')
    if label == '' then return end

    local coordsString = string.format('%.2f,%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z, data.coords.w or 0.0)
    MySQL.Async.insert(
        'INSERT INTO ' .. tableName .. ' (label, coords, marker_type, marker_size, marker_color) VALUES (?, ?, ?, ?, ?)',
        { label, coordsString, tonumber(data.markerType) or 2, tonumber(data.markerSize) or 0.3, tostring(data.markerColor or '255,200,0,255') },
        function(id)
            if id then
                NotifyPlayer(src, successMsg, 'success')
                TriggerEvent('jobcreator:server:loadPublicLocations', -1)
            else
                NotifyPlayer(src, failMsg, 'error')
            end
        end
    )
end

RegisterNetEvent('jobcreator:server:createPublicWardrobe', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreatePublicMarker(src, 'jobcreator_public_wardrobes', data, 'Public wardrobe created successfully!', 'Failed to create public wardrobe!')
end)

RegisterNetEvent('jobcreator:server:createPublicRegister', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreatePublicMarker(src, 'jobcreator_public_registers', data, 'Public register created successfully!', 'Failed to create public register!')
end)

RegisterNetEvent('jobcreator:server:createPublicStash', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    CreatePublicMarker(src, 'jobcreator_public_stashes', data, 'Public stash created successfully!', 'Failed to create public stash!')
end)

RegisterNetEvent('jobcreator:server:createPublicCrafting', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local coordsString = string.format('%.2f,%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z, data.coords.w or 0.0)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_crafting (label, coords, marker_type, marker_size, marker_color) VALUES (?, ?, ?, ?, ?)',
        { tostring(data.label or 'Public Crafting'), coordsString, tonumber(data.markerType) or 2, tonumber(data.markerSize) or 0.3, tostring(data.markerColor or '255,200,0,255') },
        function(craftingId)
            if craftingId then
                TriggerClientEvent('jobcreator:client:startPublicRecipeCreation', src, craftingId)
            else
                NotifyPlayer(src, 'Failed to create public crafting station!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:createPublicShop', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_shops (label, coords, ped_model, heading) VALUES (?, ?, ?, ?)',
        { tostring(data.label or 'Public Shop'), coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(shopId)
            if shopId then
                TriggerClientEvent('jobcreator:client:startPublicShopItemCreation', src, shopId)
            else
                NotifyPlayer(src, 'Failed to create public shop!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:createPublicSeller', function(data)
    local src = source
    if not RequireAdmin(src) then return end
    if type(data) ~= 'table' or not data.coords then return end

    local coordsString = string.format('%.2f,%.2f,%.2f', data.coords.x, data.coords.y, data.coords.z)
    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_sellers (label, coords, ped_model, heading) VALUES (?, ?, ?, ?)',
        { tostring(data.label or 'Public Seller'), coordsString, tostring(data.pedModel or 'a_m_y_business_01'), tonumber(data.coords.w) or 0.0 },
        function(sellerId)
            if sellerId then
                TriggerClientEvent('jobcreator:client:startPublicSellerItemCreation', src, sellerId)
            else
                NotifyPlayer(src, 'Failed to create public seller!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:addPublicShopItem', function(shopId, itemData)
    local src = source
    if not RequireAdmin(src) then return end

    local sId = ParsePositiveInt(shopId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_shop_items (shop_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to public shop!', 'success')
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:addPublicSellerItem', function(sellerId, itemData)
    local src = source
    if not RequireAdmin(src) then return end

    local sId = ParsePositiveInt(sellerId)
    local price = ParsePositiveInt(itemData and itemData.price)
    if not sId or not price or type(itemData.item) ~= 'string' or itemData.item == '' then return end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_seller_items (seller_id, item, label, price) VALUES (?, ?, ?, ?)',
        { sId, itemData.item, tostring(itemData.label or itemData.item), price },
        function(id)
            if id then
                NotifyPlayer(src, 'Item added to public seller!', 'success')
            else
                NotifyPlayer(src, 'Failed to add item!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:addPublicCraftingRecipe', function(craftingId, recipeData)
    local src = source
    if not RequireAdmin(src) then return end

    local cId = ParsePositiveInt(craftingId)
    local amount = ParsePositiveInt(recipeData and recipeData.amount)
    local craftTime = ParsePositiveInt(recipeData and recipeData.time, 300)
    if not cId or not amount or not craftTime or type(recipeData.item) ~= 'string' or type(recipeData.ingredients) ~= 'table' then return end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_public_recipes (crafting_id, item, label, amount, time, ingredients) VALUES (?, ?, ?, ?, ?, ?)',
        { cId, recipeData.item, tostring(recipeData.label or recipeData.item), amount, craftTime, json.encode(recipeData.ingredients) },
        function(id)
            if id then
                MySQL.Async.execute('UPDATE jobcreator_public_crafting SET has_recipes = 1 WHERE id = ?', { cId })
                NotifyPlayer(src, 'Recipe added to public crafting!', 'success')
            else
                NotifyPlayer(src, 'Failed to add recipe!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:deletePublicLocation', function(id, locationType)
    local src = source
    if not RequireAdmin(src) then return end

    local tableName = PUBLIC_LOCATION_TABLES[locationType]
    local locId = ParsePositiveInt(id)
    if not tableName or not locId then return end

    if locationType == 'crafting' then
        MySQL.Async.execute('DELETE FROM jobcreator_public_recipes WHERE crafting_id = ?', { locId })
    elseif locationType == 'shop' then
        MySQL.Async.execute('DELETE FROM jobcreator_public_shop_items WHERE shop_id = ?', { locId })
    elseif locationType == 'seller' then
        MySQL.Async.execute('DELETE FROM jobcreator_public_seller_items WHERE seller_id = ?', { locId })
    end

    MySQL.Async.execute('DELETE FROM ' .. tableName .. ' WHERE id = ?', { locId }, function(affectedRows)
        if affectedRows and affectedRows > 0 then
            NotifyPlayer(src, 'Public location removed successfully!', 'success')
            TriggerEvent('jobcreator:server:loadPublicLocations', -1)
        else
            NotifyPlayer(src, 'Failed to remove location!', 'error')
        end
    end)
end)

RegisterNetEvent('jobcreator:server:getPublicShopItems', function(shopId)
    local src = source
    local sId = ParsePositiveInt(shopId)
    if not sId then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_public_shop_items WHERE shop_id = ?', { sId }, function(result)
        local items = {}
        for _, v in pairs(result or {}) do
            table.insert(items, { id = v.id, item = v.item, label = v.label, price = v.price })
        end
        TriggerClientEvent('jobcreator:client:showPublicShop', src, items, sId)
    end)
end)

RegisterNetEvent('jobcreator:server:getPublicSellerItems', function(sellerId)
    local src = source
    local sId = ParsePositiveInt(sellerId)
    if not sId then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_public_seller_items WHERE seller_id = ?', { sId }, function(result)
        local items = {}
        for _, v in pairs(result or {}) do
            table.insert(items, { id = v.id, item = v.item, label = v.label, price = v.price })
        end
        TriggerClientEvent('jobcreator:client:showPublicSellerShop', src, items, sId)
    end)
end)

RegisterNetEvent('jobcreator:server:getPublicCraftingRecipes', function(craftingId)
    local src = source
    local cId = ParsePositiveInt(craftingId)
    if not cId then return end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_public_recipes WHERE crafting_id = ?', { cId }, function(result)
        local recipes = {}
        for _, v in pairs(result or {}) do
            local ok, ingredients = pcall(json.decode, v.ingredients)
            table.insert(recipes, {
                id = v.id,
                item = v.item,
                label = v.label,
                amount = v.amount,
                time = v.time,
                ingredients = (ok and type(ingredients) == 'table') and ingredients or {}
            })
        end
        TriggerClientEvent('jobcreator:client:showPublicCrafting', src, recipes, cId)
    end)
end)
