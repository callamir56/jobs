--Fixed By DevKarimi Team

RegisterNetEvent('jobcreator:server:loadLocations', function(targetSrc)
    local src = targetSrc or source

    local wardrobes = MySQL.query.await('SELECT * FROM jobcreator_wardrobes') or {}
    local registers = MySQL.query.await('SELECT * FROM jobcreator_registers') or {}
    local crafting = MySQL.query.await('SELECT * FROM jobcreator_crafting') or {}
    local bossmenus = MySQL.query.await('SELECT * FROM jobcreator_bossmenus') or {}
    local shops = MySQL.query.await('SELECT * FROM jobcreator_shops') or {}
    local sellers = MySQL.query.await('SELECT * FROM jobcreator_sellers') or {}
    local duty = MySQL.query.await('SELECT * FROM jobcreator_duty') or {}
    local stashes = MySQL.query.await('SELECT * FROM jobcreator_stashes') or {}

    TriggerClientEvent('jobcreator:client:receiveBossGrades', src, BossGradesCache)
    TriggerClientEvent('jobcreator:client:receiveLocations', src, {
        wardrobes = wardrobes,
        registers = registers,
        crafting = crafting,
        bossmenus = bossmenus,
        shops = shops,
        sellers = sellers,
        duty = duty,
        stashes = stashes
    })
end)

RegisterNetEvent('jobcreator:server:toggleDuty', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not xPlayer.job then return end

    local job = xPlayer.job
    local jobName = job.name

    if jobName:sub(1, 3) == 'off' then
        local onDutyName = jobName:sub(4)
        if ESX.DoesJobExist and ESX.DoesJobExist(onDutyName, job.grade) then
            xPlayer.setJob(onDutyName, job.grade)
            TriggerClientEvent('jobcreator:client:setDutyState', src, true)
            NotifyPlayer(src, 'You are now on duty.', 'success')
            return
        end
    elseif ESX.DoesJobExist and ESX.DoesJobExist('off' .. jobName, job.grade) then
        xPlayer.setJob('off' .. jobName, job.grade)
        TriggerClientEvent('jobcreator:client:setDutyState', src, false)
        NotifyPlayer(src, 'You are now off duty.', 'info')
        return
    end

    DutyStates[src] = DutyStates[src] or {}
    local newState = not GetPlayerDutyState(src, jobName)
    DutyStates[src][jobName] = newState

    TriggerClientEvent('jobcreator:client:setDutyState', src, newState)
    NotifyPlayer(src, newState and 'You clocked in (On Duty).' or 'You clocked out (Off Duty).', newState and 'success' or 'info')
end)

RegisterNetEvent('jobcreator:server:chargeCustomer', function(playerId, amount, jobName)
    local src = source
    local xEmployee = ESX.GetPlayerFromId(src)
    local targetId = ParsePositiveInt(playerId)
    local cleanAmount = ParsePositiveInt(amount)

    if not xEmployee or not targetId or not cleanAmount then
        NotifyPlayer(src, 'Invalid charge parameters!', 'error')
        return
    end

    local xTarget = ESX.GetPlayerFromId(targetId)
    if not xTarget then
        NotifyPlayer(src, 'Player not found!', 'error')
        return
    end

    if xEmployee.job.name ~= jobName then
        NotifyPlayer(src, 'You don\'t work here!', 'error')
        return
    end

    if xTarget.getAccount('bank').money < cleanAmount then
        NotifyPlayer(src, 'Customer doesn\'t have enough money!', 'error')
        return
    end

    xTarget.removeAccountMoney('bank', cleanAmount, 'charged-by-business')
    if Config.RegisterPaymentToSociety then
        AddSocietyMoney(jobName, cleanAmount)
    else
        xEmployee.addAccountMoney('bank', cleanAmount, 'business-payment')
    end

    NotifyPlayer(src, 'Customer charged $' .. cleanAmount, 'success')
    NotifyPlayer(xTarget.source, 'You were charged $' .. cleanAmount, 'error')
end)

RegisterNetEvent('jobcreator:server:getCraftingRecipes', function(jobName, craftingId)
    local src = source
    local cId = ParsePositiveInt(craftingId)
    local xPlayer = ESX.GetPlayerFromId(src)
    if not cId or not xPlayer then return end

    local station = MySQL.single.await('SELECT job_name FROM jobcreator_crafting WHERE id = ?', { cId })
    if not station or xPlayer.job.name ~= station.job_name then
        NotifyPlayer(src, 'You don\'t work here!', 'error')
        return
    end

    MySQL.Async.fetchAll('SELECT * FROM jobcreator_recipes WHERE crafting_id = ?', { cId }, function(result)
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

        TriggerClientEvent('jobcreator:client:showCrafting', src, recipes, cId, station.job_name)
    end)
end)

RegisterNetEvent('jobcreator:server:addCraftingRecipe', function(craftingId, recipeData)
    local src = source
    local cId = ParsePositiveInt(craftingId)
    local amount = ParsePositiveInt(recipeData and recipeData.amount)
    local craftTime = ParsePositiveInt(recipeData and recipeData.time, 300)
    if not cId or not amount or not craftTime or type(recipeData.item) ~= 'string' or recipeData.item == '' or type(recipeData.ingredients) ~= 'table' then
        NotifyPlayer(src, 'Invalid recipe data!', 'error')
        return
    end

    local station = MySQL.single.await('SELECT job_name FROM jobcreator_crafting WHERE id = ?', { cId })
    if not station or not IsBossOrAdmin(src, station.job_name) then
        NotifyPlayer(src, 'Not authorized!', 'error')
        return
    end

    MySQL.Async.insert(
        'INSERT INTO jobcreator_recipes (crafting_id, item, label, amount, time, ingredients) VALUES (?, ?, ?, ?, ?, ?)',
        { cId, recipeData.item, tostring(recipeData.label or recipeData.item), amount, craftTime, json.encode(recipeData.ingredients) },
        function(id)
            if id then
                MySQL.Async.execute('UPDATE jobcreator_crafting SET has_recipes = 1 WHERE id = ?', { cId }, function()
                    NotifyPlayer(src, 'Recipe added successfully!', 'success')
                    TriggerEvent('jobcreator:server:loadLocations', -1)
                end)
            else
                NotifyPlayer(src, 'Failed to add recipe!', 'error')
            end
        end
    )
end)

RegisterNetEvent('jobcreator:server:craftItem', function(recipeId, craftingId, isPublic)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local rId = ParsePositiveInt(recipeId)
    local cId = ParsePositiveInt(craftingId)
    if not xPlayer or not rId or not cId then return end

    if ActiveCrafts[src] then
        NotifyPlayer(src, 'You are already crafting!', 'error')
        return
    end

    local tbl = isPublic and 'jobcreator_public_recipes' or 'jobcreator_recipes'
    local row = MySQL.single.await('SELECT id, item, label, amount, time, ingredients FROM ' .. tbl .. ' WHERE id = ? AND crafting_id = ?', { rId, cId })
    if not row then
        NotifyPlayer(src, 'Recipe not found!', 'error')
        return
    end

    if not isPublic then
        local station = MySQL.single.await('SELECT job_name FROM jobcreator_crafting WHERE id = ?', { cId })
        if not station or xPlayer.job.name ~= station.job_name then
            NotifyPlayer(src, 'You don\'t work here!', 'error')
            return
        end
    end

    local ok, ingredients = pcall(json.decode, row.ingredients)
    if not ok or type(ingredients) ~= 'table' then
        NotifyPlayer(src, 'Recipe ingredients are corrupted!', 'error')
        return
    end

    local missingItems = {}
    for item, reqAmount in pairs(ingredients) do
        local needed = ParsePositiveInt(reqAmount) or 1
        if GetPlayerItemCount(xPlayer, item) < needed then
            table.insert(missingItems, item .. ' x' .. needed)
        end
    end

    if #missingItems > 0 then
        NotifyPlayer(src, 'Missing: ' .. table.concat(missingItems, ', '), 'error')
        return
    end

    if not CanPlayerCarry(xPlayer, row.item, row.amount) then
        NotifyPlayer(src, 'You cannot carry the crafted item!', 'error')
        return
    end

    local recipe = {
        id = row.id,
        item = row.item,
        label = row.label,
        amount = row.amount,
        time = row.time,
        ingredients = ingredients
    }

    ActiveCrafts[src] = {
        recipe = recipe,
        startedAt = os.time()
    }

    TriggerClientEvent('jobcreator:client:startCrafting', src, recipe, cId)
end)

RegisterNetEvent('jobcreator:server:finishCrafting', function(success)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local session = ActiveCrafts[src]
    ActiveCrafts[src] = nil

    if not xPlayer or not session then return end

    if not success then
        NotifyPlayer(src, 'Crafting cancelled!', 'error')
        return
    end

    local recipe = session.recipe
    local elapsed = os.time() - (session.startedAt or os.time())
    if elapsed < math.max(0, (recipe.time or 1) - 2) then
        NotifyPlayer(src, 'Crafting interrupted!', 'error')
        return
    end

    for item, reqAmount in pairs(recipe.ingredients) do
        local needed = ParsePositiveInt(reqAmount) or 1
        if GetPlayerItemCount(xPlayer, item) < needed then
            NotifyPlayer(src, 'You no longer have the required items!', 'error')
            return
        end
    end

    if not CanPlayerCarry(xPlayer, recipe.item, recipe.amount) then
        NotifyPlayer(src, 'You cannot carry the crafted item!', 'error')
        return
    end

    for item, reqAmount in pairs(recipe.ingredients) do
        local needed = ParsePositiveInt(reqAmount) or 1
        xPlayer.removeInventoryItem(item, needed)
    end

    xPlayer.addInventoryItem(recipe.item, recipe.amount)
    NotifyPlayer(src, 'Successfully crafted ' .. recipe.amount .. 'x ' .. recipe.label .. '!', 'success')
end)

RegisterNetEvent('jobcreator:server:getJobGrades', function(jobName, identifier)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    local esxJobs = ESX.GetJobs and ESX.GetJobs() or ESX.Jobs or {}
    local jobDef = esxJobs[jobName]
    if not jobDef or not jobDef.grades then return end

    local grades = {}
    local bossMap = BossGradesCache[jobName] or {}
    for gradeKey, gradeData in pairs(jobDef.grades) do
        local gName = tostring(gradeData.name or ''):lower()
        local isBoss = bossMap[tostring(gradeKey)] == true
        if not isBoss then
            for _, bossName in ipairs(Config.BossGradeNames or {}) do
                if gName == tostring(bossName):lower() then
                    isBoss = true
                    break
                end
            end
        end

        grades[tostring(gradeKey)] = {
            name = gradeData.label or gradeData.name or ('Grade ' .. gradeKey),
            payment = gradeData.salary or 0,
            isboss = isBoss
        }
    end

    TriggerClientEvent('jobcreator:client:showGradeSelection', src, grades, identifier, jobName)
end)

RegisterNetEvent('jobcreator:server:setEmployeeGrade', function(identifier, jobName, grade)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local gradeNum = math.max(0, math.floor(tonumber(grade) or 0))

    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    if type(identifier) ~= 'string' or identifier == '' then return end

    if ESX.DoesJobExist and not ESX.DoesJobExist(jobName, gradeNum) then
        NotifyPlayer(src, 'That grade does not exist!', 'error')
        return
    end

    local xTarget = ESX.GetPlayerFromIdentifier and ESX.GetPlayerFromIdentifier(identifier) or nil
    if xTarget then
        if xTarget.job.name ~= jobName then
            NotifyPlayer(src, 'Player does not work for your job!', 'error')
            return
        end
        xTarget.setJob(jobName, gradeNum)
        NotifyPlayer(xTarget.source, 'Your grade has been updated!', 'success')
    else
        MySQL.Async.execute('UPDATE users SET job_grade = ? WHERE identifier = ? AND job = ?', {
            gradeNum,
            identifier,
            jobName
        })
    end

    NotifyPlayer(src, 'Employee grade updated!', 'success')
end)

RegisterNetEvent('jobcreator:server:fireEmployee', function(identifier, jobName)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)

    if not xPlayer or not IsPlayerBoss(xPlayer, jobName) then
        NotifyPlayer(src, 'You are not a boss!', 'error')
        return
    end

    if type(identifier) ~= 'string' or identifier == '' then return end

    local xTarget = ESX.GetPlayerFromIdentifier and ESX.GetPlayerFromIdentifier(identifier) or nil
    if xTarget then
        if xTarget.job.name ~= jobName then
            NotifyPlayer(src, 'Player does not work for your job!', 'error')
            return
        end
        xTarget.setJob('unemployed', 0)
        NotifyPlayer(xTarget.source, 'You have been fired!', 'error')
    else
        MySQL.Async.execute("UPDATE users SET job = 'unemployed', job_grade = 0 WHERE identifier = ? AND job = ?", {
            identifier,
            jobName
        })
    end

    NotifyPlayer(src, 'Employee fired successfully!', 'success')
end)

RegisterNetEvent('jobcreator:server:requestPayment', function(targetId, amount, jobName)
    local src = source
    local xEmployee = ESX.GetPlayerFromId(src)
    local tId = ParsePositiveInt(targetId)
    local cleanAmount = ParsePositiveInt(amount)

    if not xEmployee or not tId or not cleanAmount then
        NotifyPlayer(src, 'Invalid payment request!', 'error')
        return
    end

    local xCustomer = ESX.GetPlayerFromId(tId)
    if not xCustomer then
        NotifyPlayer(src, 'Player not found!', 'error')
        return
    end

    if xEmployee.job.name ~= jobName then
        NotifyPlayer(src, 'You don\'t work here!', 'error')
        return
    end

    PendingPayments[tId] = {
        employeeId = src,
        amount = cleanAmount,
        jobName = jobName,
        expiresAt = os.time() + 60
    }

    TriggerClientEvent('jobcreator:client:showPaymentDialog', tId, src, cleanAmount, jobName)
end)

RegisterNetEvent('jobcreator:server:processPayment', function(paymentMethod)
    local src = source
    local req = PendingPayments[src]
    PendingPayments[src] = nil

    if not req or os.time() > req.expiresAt then
        NotifyPlayer(src, 'Payment request expired!', 'error')
        return
    end

    if paymentMethod ~= 'cash' and paymentMethod ~= 'bank' then return end

    local xCustomer = ESX.GetPlayerFromId(src)
    local xEmployee = ESX.GetPlayerFromId(req.employeeId)
    if not xCustomer then return end

    local hasFunds = false
    if paymentMethod == 'cash' then
        hasFunds = xCustomer.getMoney() >= req.amount
    else
        hasFunds = xCustomer.getAccount('bank').money >= req.amount
    end

    if not hasFunds then
        NotifyPlayer(src, 'You don\'t have enough money!', 'error')
        if xEmployee then
            NotifyPlayer(xEmployee.source, 'Customer doesn\'t have enough money!', 'error')
        end
        return
    end

    if paymentMethod == 'cash' then
        xCustomer.removeMoney(req.amount, 'business-payment')
    else
        xCustomer.removeAccountMoney('bank', req.amount, 'business-payment')
    end

    if Config.RegisterPaymentToSociety then
        AddSocietyMoney(req.jobName, req.amount)
    elseif xEmployee then
        xEmployee.addMoney(req.amount, 'business-sale')
    end

    NotifyPlayer(src, 'Paid $' .. req.amount .. ' with ' .. paymentMethod, 'success')
    if xEmployee then
        NotifyPlayer(xEmployee.source, 'Customer paid $' .. req.amount, 'success')
    end
end)

RegisterNetEvent('jobcreator:server:declinePayment', function()
    local src = source
    local req = PendingPayments[src]
    PendingPayments[src] = nil

    if req and req.employeeId then
        NotifyPlayer(req.employeeId, 'Customer declined payment!', 'error')
    end
end)

local function ResolveStashAccess(src, stashType, locId)
    local id = ParsePositiveInt(locId)
    if not id then return nil, nil end

    if stashType == 'public_stash' then
        local row = MySQL.single.await('SELECT id, label FROM jobcreator_public_stashes WHERE id = ?', { id })
        if not row then return nil, nil end
        return 'public_stash_' .. row.id, row.label or 'Public Stash'
    end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or not xPlayer.job then return nil, nil end

    if stashType == 'job_stash' then
        local row = MySQL.single.await('SELECT id, job_name, label FROM jobcreator_stashes WHERE id = ?', { id })
        if not row or xPlayer.job.name ~= row.job_name then return nil, nil end
        return row.job_name .. '_stash_' .. row.id, row.label or 'Job Stash'
    elseif stashType == 'register_stash' then
        local row = MySQL.single.await('SELECT id, job_name, label FROM jobcreator_registers WHERE id = ?', { id })
        if not row or xPlayer.job.name ~= row.job_name then return nil, nil end
        return row.job_name .. '_register_' .. row.id, row.label or 'Cash Register'
    end

    return nil, nil
end

RegisterNetEvent('jobcreator:server:openStash', function(stashType, locId, targetSrc)
    local src = targetSrc or source
    local stashId, stashLabel = ResolveStashAccess(src, stashType, locId)
    if not stashId then
        NotifyPlayer(src, 'You do not have access to this stash!', 'error')
        return
    end

    if Config.Inventory == 'ox_inventory' and GetResourceState('ox_inventory') == 'started' then
        exports.ox_inventory:RegisterStash(stashId, stashLabel, Config.Storage.slots, Config.Storage.maxweight, false)
        TriggerClientEvent('jobcreator:client:openOxStash', src, stashId)
    elseif Config.Inventory == 'qs-inventory' and GetResourceState('qs-inventory') == 'started' then
        TriggerClientEvent('inventory:client:SetCurrentStash', src, stashId)
        TriggerClientEvent('inventory:server:OpenInventory', src, 'stash', stashId, {
            maxweight = Config.Storage.maxweight,
            slots = Config.Storage.slots
        })
    else

        local xPlayer = ESX.GetPlayerFromId(src)
        if not xPlayer then return end

        local stashItems = MySQL.query.await('SELECT item, label, count FROM jobcreator_stash_items WHERE stash_id = ? AND count > 0 ORDER BY label ASC', { stashId }) or {}
        local playerItems = {}
        local inv = xPlayer.getInventory and xPlayer.getInventory() or {}
        for _, it in pairs(inv) do
            if it and it.count and it.count > 0 then
                table.insert(playerItems, {
                    name = it.name,
                    label = it.label or GetItemDisplayLabel(it.name, it.name),
                    count = it.count
                })
            end
        end

        TriggerClientEvent('jobcreator:client:openESXStash', src, stashType, locId, stashLabel, stashItems, playerItems)
    end
end)

RegisterNetEvent('jobcreator:server:depositStashItem', function(stashType, locId, itemName, amount)
    local src = source
    local qty = ParsePositiveInt(amount, 10000)
    if not qty or type(itemName) ~= 'string' or itemName == '' then return end

    local stashId = ResolveStashAccess(src, stashType, locId)
    if not stashId then
        NotifyPlayer(src, 'You do not have access to this stash!', 'error')
        return
    end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    local invItem = xPlayer.getInventoryItem(itemName)
    if not invItem or (invItem.count or 0) < qty then
        NotifyPlayer(src, 'You don\'t have enough of that item!', 'error')
        return
    end

    local label = invItem.label or GetItemDisplayLabel(itemName, itemName)
    xPlayer.removeInventoryItem(itemName, qty)

    MySQL.query.await([[
        INSERT INTO jobcreator_stash_items (stash_id, item, label, count)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE count = count + VALUES(count), label = VALUES(label)
    ]], { stashId, itemName, label, qty })

    NotifyPlayer(src, 'Deposited ' .. qty .. 'x ' .. label, 'success')
    TriggerEvent('jobcreator:server:openStash', stashType, locId, src)
end)

RegisterNetEvent('jobcreator:server:withdrawStashItem', function(stashType, locId, itemName, amount)
    local src = source
    local qty = ParsePositiveInt(amount, 10000)
    if not qty or type(itemName) ~= 'string' or itemName == '' then return end

    local stashId = ResolveStashAccess(src, stashType, locId)
    if not stashId then
        NotifyPlayer(src, 'You do not have access to this stash!', 'error')
        return
    end

    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return end

    if not CanPlayerCarry(xPlayer, itemName, qty) then
        NotifyPlayer(src, 'You cannot carry that many items!', 'error')
        return
    end

    local row = MySQL.single.await('SELECT label, count FROM jobcreator_stash_items WHERE stash_id = ? AND item = ?', { stashId, itemName })
    if not row or (row.count or 0) < qty then
        NotifyPlayer(src, 'Not enough items in stash!', 'error')
        return
    end

    local affected = MySQL.update.await('UPDATE jobcreator_stash_items SET count = count - ? WHERE stash_id = ? AND item = ? AND count >= ?', {
        qty, stashId, itemName, qty
    })

    if affected and affected > 0 then
        MySQL.query.await('DELETE FROM jobcreator_stash_items WHERE stash_id = ? AND item = ? AND count <= 0', { stashId, itemName })
        xPlayer.addInventoryItem(itemName, qty)
        NotifyPlayer(src, 'Withdrew ' .. qty .. 'x ' .. (row.label or itemName), 'success')
    else
        NotifyPlayer(src, 'Not enough items in stash!', 'error')
    end

    TriggerEvent('jobcreator:server:openStash', stashType, locId, src)
end)
