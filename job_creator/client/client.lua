--Fixed By DevKarimi Team

ESX = exports['es_extended']:getSharedObject()

local PlayerData = ESX.GetPlayerData() or {}
local bossGrades = {}
local isOnDuty = true

local wardrobes = {}
local registers = {}
local craftingStations = {}
local bossMenus = {}
local shops = {}
local sellers = {}
local dutyLocations = {}
local stashes = {}
local createdJobs = {}

local publicWardrobes = {}
local publicRegisters = {}
local publicCraftingStations = {}
local publicShops = {}
local publicSellers = {}
local publicStashes = {}

local spawnedSellers = {}
local spawnedShops = {}
local spawnedPublicSellers = {}
local spawnedPublicShops = {}

local jobZonesVersion = 0
local publicZonesVersion = 0
local jobTargetZones = {}
local publicTargetZones = {}

local function NormalizeString(value)
    if type(value) ~= 'string' then return nil end
    return value:lower():gsub('^%s+', ''):gsub('%s+$', '')
end

function NotifyClient(message, notifyType, duration)
    local nType = notifyType or 'info'
    if nType == 'primary' then nType = 'info' end

    if Config.Notify == 'ox_lib' then
        lib.notify({
            title = 'Job Creator',
            description = message,
            type = nType,
            duration = duration or 5000
        })
    elseif ESX and ESX.ShowNotification then
        ESX.ShowNotification(message, nType, duration or 5000)
    else
        lib.notify({
            title = 'Job Creator',
            description = message,
            type = nType,
            duration = duration or 5000
        })
    end
end

function GetCurrentPlayerData()
    local data = ESX.GetPlayerData()
    if data and data.job then
        PlayerData = data
    end
    return PlayerData
end

function IsClientBoss(jobName)
    local data = GetCurrentPlayerData()
    if not data or not data.job then return false end

    local job = data.job
    if jobName and job.name ~= jobName then
        return false
    end

    local customBoss = bossGrades[job.name]
    if customBoss and customBoss[tostring(job.grade)] then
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

local function OpenClothingMenu()
    if Config.Clothing == 'esx_skin' then
        TriggerEvent('esx_skin:openSaveableMenu')
    elseif Config.Clothing == 'illenium-appearance' then
        TriggerEvent('illenium-appearance:client:openClothingShop')
    elseif Config.Clothing == 'fivem-appearance' then
        exports['fivem-appearance']:openShop()
    end
end

local function ShouldUseTarget(setting)
    return setting and GetResourceState('ox_target') == 'started'
end

local function ClearTargetZones(list)
    if GetResourceState('ox_target') ~= 'started' then
        return
    end
    for _, zoneId in ipairs(list) do
        pcall(function()
            exports.ox_target:removeZone(zoneId)
        end)
    end
end

local function ClearPeds(pedMap)
    for _, ped in pairs(pedMap) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
end

function ParseCoords(coordString)
    local coords = {}
    for val in string.gmatch(tostring(coordString or ''), '[^,]+') do
        table.insert(coords, tonumber(val) or 0.0)
    end

    if #coords == 3 then
        return vector3(coords[1], coords[2], coords[3])
    end
    return vector4(coords[1] or 0.0, coords[2] or 0.0, coords[3] or 0.0, coords[4] or 0.0)
end

function ParseMarkerColor(colorString)
    local colors = {}
    for val in string.gmatch(tostring(colorString or ''), '[^,]+') do
        table.insert(colors, tonumber(val))
    end
    return colors[1] or 255, colors[2] or 200, colors[3] or 0, colors[4] or 255
end

local function SpawnStaticPed(modelName, coords, heading)
    local hash = GetHashKey(modelName or 'a_m_y_business_01')
    if not IsModelValid(hash) then
        hash = GetHashKey('a_m_y_business_01')
    end
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) and timeout < 500 do
        Wait(10)
        timeout = timeout + 1
    end
    if not HasModelLoaded(hash) then return nil end

    local ped = CreatePed(4, hash, coords.x, coords.y, coords.z - 1.0, heading or 0.0, false, true)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetModelAsNoLongerNeeded(hash)
    return ped
end

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    PlayerData = xPlayer or ESX.GetPlayerData() or {}
    TriggerServerEvent('jobcreator:server:loadLocations')
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
end)

RegisterNetEvent('esx:setJob', function(job)
    PlayerData.job = job
    if job and type(job.name) == 'string' and job.name:sub(1, 3) == 'off' then
        isOnDuty = false
    else
        isOnDuty = true
    end
end)

RegisterNetEvent('jobcreator:client:receiveBossGrades', function(gradesMap)
    bossGrades = gradesMap or {}
end)

RegisterNetEvent('jobcreator:client:setDutyState', function(state)
    isOnDuty = state and true or false
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    Wait(1000)
    PlayerData = ESX.GetPlayerData() or {}
    TriggerServerEvent('jobcreator:server:loadLocations')
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    jobZonesVersion = jobZonesVersion + 1
    publicZonesVersion = publicZonesVersion + 1
    ClearTargetZones(jobTargetZones)
    ClearTargetZones(publicTargetZones)
    ClearPeds(spawnedSellers)
    ClearPeds(spawnedShops)
    ClearPeds(spawnedPublicSellers)
    ClearPeds(spawnedPublicShops)
    lib.hideTextUI()
end)

RegisterCommand(Config.Commands.jobCreator, function()
    ESX.TriggerServerCallback('jobcreator:checkPermission', function(hasAccess)
        if not hasAccess then
            NotifyClient('You do not have access to /' .. Config.Commands.jobCreator .. '!', 'error')
            return
        end

        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'openPanel' })
        TriggerServerEvent('jobcreator:server:loadJobs')
        TriggerServerEvent('jobcreator:server:loadLocations')
        TriggerServerEvent('jobcreator:server:loadPublicLocations')
    end)
end, false)

RegisterNUICallback('closePanel', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('requestJobsList', function(_, cb)
    TriggerServerEvent('jobcreator:server:loadJobs')
    cb('ok')
end)

RegisterNUICallback('requestLocationsList', function(_, cb)
    TriggerServerEvent('jobcreator:server:loadLocations')
    cb('ok')
end)

RegisterNUICallback('createJob', function(data, cb)
    local jobData = {
        name = tostring(data.jobName or ''):lower():gsub('%s+', ''),
        label = data.jobLabel,
        defaultduty = data.defaultDuty or false,
        offdutyPay = data.offDutyPay or false,
        whitelisted = data.whitelisted or Config.DefaultJobSettings.whitelisted,
        grades = {}
    }

    if type(data.ranks) == 'table' then
        for i = 0, #data.ranks - 1 do
            local rank = data.ranks[i + 1]
            if rank then
                jobData.grades[tostring(i)] = {
                    name = rank.name,
                    payment = rank.payment,
                    isboss = rank.isboss or false
                }
            end
        end
    end

    TriggerServerEvent('jobcreator:server:createJob', jobData)
    cb('ok')
end)

RegisterNUICallback('editJob', function(data, cb)
    TriggerServerEvent('jobcreator:server:updateJob', data.id, data)
    cb('ok')
end)

RegisterNUICallback('deleteJob', function(data, cb)
    TriggerServerEvent('jobcreator:server:deleteJob', data.jobName)
    cb('ok')
end)

RegisterNUICallback('getJobData', function(data, cb)
    if createdJobs[data.jobName] then
        SendNUIMessage({
            action = 'populateJobEditForm',
            data = createdJobs[data.jobName]
        })
    end
    cb('ok')
end)

RegisterNUICallback('createLocation', function(data, cb)
    local coords = GetEntityCoords(PlayerPedId())
    local heading = GetEntityHeading(PlayerPedId())

    local locationData = {
        job = data.job,
        label = data.label,
        coords = { x = coords.x, y = coords.y, z = coords.z, w = heading }
    }

    if data.type == 'wardrobe' or data.type == 'register' or data.type == 'crafting' or data.type == 'bossmenu' or data.type == 'duty' or data.type == 'stash' then
        locationData.markerType = data.markerType or 2
        locationData.markerSize = data.markerSize or 0.3
        locationData.markerColor = string.format('%d,%d,%d,%d', data.colorR or 255, data.colorG or 200, data.colorB or 0, data.colorA or 255)
    end

    if data.type == 'shop' or data.type == 'seller' then
        locationData.pedModel = data.pedModel
    end

    if data.type == 'wardrobe' then
        TriggerServerEvent('jobcreator:server:createWardrobe', locationData)
    elseif data.type == 'register' then
        TriggerServerEvent('jobcreator:server:createRegister', locationData)
    elseif data.type == 'crafting' then
        TriggerServerEvent('jobcreator:server:createCraftingAndRecipe', locationData)
    elseif data.type == 'bossmenu' then
        TriggerServerEvent('jobcreator:server:createBossMenu', locationData)
    elseif data.type == 'shop' then
        TriggerServerEvent('jobcreator:server:createShopWithItems', locationData)
    elseif data.type == 'seller' then
        TriggerServerEvent('jobcreator:server:createSellerWithItems', locationData)
    elseif data.type == 'duty' then
        TriggerServerEvent('jobcreator:server:createDuty', locationData)
    elseif data.type == 'stash' then
        TriggerServerEvent('jobcreator:server:createStash', locationData)
    end

    cb('ok')
end)

RegisterNUICallback('deleteLocation', function(data, cb)
    TriggerServerEvent('jobcreator:server:removeLocation', data.id, data.type)
    cb('ok')
end)

RegisterNUICallback('submitShopItems', function(data, cb)
    for _, item in pairs(data.items or {}) do
        TriggerServerEvent('jobcreator:server:addShopItemOnCreate', data.shopId, item)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadLocations')
    cb('ok')
end)

RegisterNUICallback('submitSellerItems', function(data, cb)
    for _, item in pairs(data.items or {}) do
        TriggerServerEvent('jobcreator:server:addSellerItemOnCreate', data.sellerId, item)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadLocations')
    cb('ok')
end)

RegisterNUICallback('submitCraftingRecipes', function(data, cb)
    for _, recipe in pairs(data.recipes or {}) do
        TriggerServerEvent('jobcreator:server:addCraftingRecipe', data.craftingId, recipe)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadLocations')
    cb('ok')
end)

RegisterNUICallback('createPublicLocation', function(data, cb)
    local coords = GetEntityCoords(PlayerPedId())
    local heading = GetEntityHeading(PlayerPedId())

    local locationData = {
        label = data.label,
        coords = { x = coords.x, y = coords.y, z = coords.z, w = heading }
    }

    if data.type == 'wardrobe' or data.type == 'register' or data.type == 'crafting' or data.type == 'stash' then
        locationData.markerType = data.markerType or 2
        locationData.markerSize = data.markerSize or 0.3
        locationData.markerColor = string.format('%d,%d,%d,%d', data.colorR or 255, data.colorG or 200, data.colorB or 0, data.colorA or 255)
    end

    if data.type == 'shop' or data.type == 'seller' then
        locationData.pedModel = data.pedModel
    end

    if data.type == 'wardrobe' then
        TriggerServerEvent('jobcreator:server:createPublicWardrobe', locationData)
    elseif data.type == 'register' then
        TriggerServerEvent('jobcreator:server:createPublicRegister', locationData)
    elseif data.type == 'crafting' then
        TriggerServerEvent('jobcreator:server:createPublicCrafting', locationData)
    elseif data.type == 'shop' then
        TriggerServerEvent('jobcreator:server:createPublicShop', locationData)
    elseif data.type == 'seller' then
        TriggerServerEvent('jobcreator:server:createPublicSeller', locationData)
    elseif data.type == 'stash' then
        TriggerServerEvent('jobcreator:server:createPublicStash', locationData)
    end

    cb('ok')
end)

RegisterNUICallback('submitPublicShopItems', function(data, cb)
    for _, item in pairs(data.items or {}) do
        TriggerServerEvent('jobcreator:server:addPublicShopItem', data.shopId, item)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
    cb('ok')
end)

RegisterNUICallback('submitPublicSellerItems', function(data, cb)
    for _, item in pairs(data.items or {}) do
        TriggerServerEvent('jobcreator:server:addPublicSellerItem', data.sellerId, item)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
    cb('ok')
end)

RegisterNUICallback('submitPublicCraftingRecipes', function(data, cb)
    for _, recipe in pairs(data.recipes or {}) do
        TriggerServerEvent('jobcreator:server:addPublicCraftingRecipe', data.craftingId, recipe)
    end
    Wait(500)
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
    cb('ok')
end)

RegisterNUICallback('deletePublicLocation', function(data, cb)
    TriggerServerEvent('jobcreator:server:deletePublicLocation', data.id, data.type)
    cb('ok')
end)

RegisterNUICallback('requestPublicLocationsList', function(_, cb)
    TriggerServerEvent('jobcreator:server:loadPublicLocations')
    cb('ok')
end)

RegisterNetEvent('jobcreator:client:receiveJobs', function(jobs)
    createdJobs = jobs or {}

    local jobsArray = {}
    local activeCount = 0

    for jobName, jobData in pairs(createdJobs) do
        table.insert(jobsArray, {
            name = jobName,
            label = jobData.label,
            grades = jobData.grades,
            defaultduty = jobData.defaultduty,
            offdutyPay = jobData.offdutyPay
        })
        activeCount = activeCount + 1
    end

    SendNUIMessage({
        action = 'updateJobsList',
        jobs = jobsArray
    })

    SendNUIMessage({
        action = 'updateStats',
        stats = {
            jobs = {
                total = #jobsArray,
                active = activeCount
            }
        }
    })
end)

local function SpawnMarkerThread(versionCheck, coords, markerOpts, promptFn, icon, canInteractFn, onInteractFn, drawDist, interactDist)
    local drawDistance = drawDist or 10.0
    local interactDistance = interactDist or 2.5
    local markerType = markerOpts.type or 2
    local markerSize = markerOpts.size or 0.3
    local r, g, b, a = ParseMarkerColor(markerOpts.color or '255,200,0,255')

    CreateThread(function()
        local isShowing = false
        while versionCheck() do
            local sleep = 1000
            local ped = PlayerPedId()
            local pedCoords = GetEntityCoords(ped)
            local dist = #(pedCoords - vector3(coords.x, coords.y, coords.z))

            if dist < drawDistance and (not canInteractFn or canInteractFn()) then
                sleep = 0
                DrawMarker(markerType, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    markerSize, markerSize, markerSize, r, g, b, a, false, false, false, true, false, false, false)

                if dist < interactDistance then
                    local prompt = type(promptFn) == 'function' and promptFn() or promptFn
                    if not isShowing then
                        lib.showTextUI('[E] - ' .. prompt, {
                            position = 'left-center',
                            icon = icon
                        })
                        isShowing = true
                    end

                    if IsControlJustPressed(0, 38) then
                        lib.hideTextUI()
                        isShowing = false
                        onInteractFn()
                    end
                elseif isShowing then
                    lib.hideTextUI()
                    isShowing = false
                end
            elseif isShowing then
                lib.hideTextUI()
                isShowing = false
            end

            Wait(sleep)
        end

        if isShowing then
            lib.hideTextUI()
        end
    end)
end

local function AddTargetBox(zoneList, name, coords, label, icon, canInteractFn, onSelectFn, distance)
    local zoneId = exports.ox_target:addBoxZone({
        coords = vector3(coords.x, coords.y, coords.z),
        size = vec3(1.5, 1.5, 2.0),
        rotation = coords.w or 0.0,
        debug = false,
        options = {
            {
                name = name,
                icon = icon,
                label = label,
                distance = distance or 2.5,
                canInteract = canInteractFn,
                onSelect = onSelectFn
            }
        }
    })
    table.insert(zoneList, zoneId)
end

RegisterNetEvent('jobcreator:client:receiveLocations', function(data)
    jobZonesVersion = jobZonesVersion + 1
    local myVersion = jobZonesVersion

    ClearTargetZones(jobTargetZones)
    jobTargetZones = {}
    ClearPeds(spawnedSellers)
    spawnedSellers = {}
    ClearPeds(spawnedShops)
    spawnedShops = {}

    wardrobes = data.wardrobes or {}
    registers = data.registers or {}
    craftingStations = data.crafting or {}
    bossMenus = data.bossmenus or {}
    shops = data.shops or {}
    sellers = data.sellers or {}
    dutyLocations = data.duty or {}
    stashes = data.stashes or {}

    local allLocations = {}
    local function pushLocs(list, locType)
        for _, loc in pairs(list) do
            table.insert(allLocations, {
                id = loc.id,
                type = locType,
                label = loc.label,
                job_name = loc.job_name
            })
        end
    end

    pushLocs(wardrobes, 'wardrobe')
    pushLocs(registers, 'register')
    pushLocs(craftingStations, 'crafting')
    pushLocs(bossMenus, 'bossmenu')
    pushLocs(shops, 'shop')
    pushLocs(sellers, 'seller')
    pushLocs(dutyLocations, 'duty')
    pushLocs(stashes, 'stash')

    SendNUIMessage({
        action = 'updateLocationsList',
        locations = allLocations
    })

    SendNUIMessage({
        action = 'updateStats',
        stats = {
            locations = {
                total = #allLocations
            }
        }
    })

    Wait(50)
    if jobZonesVersion ~= myVersion then return end

    CreateLocationZones(myVersion)
    SpawnSellers(myVersion)
    SpawnShops(myVersion)
end)

function CreateLocationZones(myVersion)
    local isAlive = function() return jobZonesVersion == myVersion end

    for _, wardrobe in pairs(wardrobes) do
        local coords = ParseCoords(wardrobe.coords)
        local canUse = function()
            local pd = GetCurrentPlayerData()
            return pd.job and pd.job.name == wardrobe.job_name
        end
        local onUse = function() OpenClothingMenu() end

        if ShouldUseTarget(Config.Wardrobe.UseTarget) then
            AddTargetBox(jobTargetZones, 'jc_wardrobe_' .. wardrobe.id, coords, wardrobe.label, 'fa-solid fa-shirt', canUse, onUse, Config.Wardrobe.InteractDistance)
        else
            SpawnMarkerThread(isAlive, coords,
                { type = wardrobe.marker_type, size = wardrobe.marker_size, color = wardrobe.marker_color },
                wardrobe.label, 'shirt', canUse, onUse, Config.Wardrobe.DrawDistance, Config.Wardrobe.InteractDistance)
        end
    end

    for _, register in pairs(registers) do
        local coords = ParseCoords(register.coords)
        local canUse = function()
            local pd = GetCurrentPlayerData()
            return pd.job and pd.job.name == register.job_name
        end
        local onUse = function() OpenRegisterMenu(register) end

        if ShouldUseTarget(Config.Register.UseTarget) then
            AddTargetBox(jobTargetZones, 'jc_register_' .. register.id, coords, register.label, 'fa-solid fa-cash-register', canUse, onUse, Config.Register.InteractDistance)
        else
            SpawnMarkerThread(isAlive, coords,
                { type = register.marker_type, size = register.marker_size, color = register.marker_color },
                register.label, 'cash-register', canUse, onUse, Config.Register.DrawDistance, Config.Register.InteractDistance)
        end
    end

    for _, duty in pairs(dutyLocations) do
        local coords = ParseCoords(duty.coords)
        local canUse = function()
            local pd = GetCurrentPlayerData()
            if not pd.job then return false end
            return pd.job.name == duty.job_name or pd.job.name == ('off' .. duty.job_name)
        end
        local promptFn = function()
            local pd = GetCurrentPlayerData()
            local offByJob = pd.job and pd.job.name == ('off' .. duty.job_name)
            return (isOnDuty and not offByJob) and 'Clock Out' or 'Clock In'
        end
        local onUse = function()
            TriggerServerEvent('jobcreator:server:toggleDuty')
        end

        SpawnMarkerThread(isAlive, coords,
            { type = duty.marker_type, size = duty.marker_size, color = duty.marker_color },
            promptFn, 'clock', canUse, onUse, 10.0, 2.5)
    end

    for _, stash in pairs(stashes) do
        local coords = ParseCoords(stash.coords)
        local canUse = function()
            local pd = GetCurrentPlayerData()
            return pd.job and pd.job.name == stash.job_name
        end
        local onUse = function()
            TriggerServerEvent('jobcreator:server:openStash', 'job_stash', stash.id)
        end

        if ShouldUseTarget(Config.Wardrobe.UseTarget) then
            AddTargetBox(jobTargetZones, 'jc_stash_' .. stash.id, coords, stash.label, 'fa-solid fa-box', canUse, onUse, 2.5)
        else
            SpawnMarkerThread(isAlive, coords,
                { type = stash.marker_type, size = stash.marker_size, color = stash.marker_color },
                stash.label, 'box', canUse, onUse, 10.0, 2.5)
        end
    end

    for _, crafting in pairs(craftingStations) do
        local coords = ParseCoords(crafting.coords)
        local canUse = function()
            local pd = GetCurrentPlayerData()
            return pd.job and pd.job.name == crafting.job_name
        end
        local onUse = function()
            TriggerServerEvent('jobcreator:server:getCraftingRecipes', crafting.job_name, crafting.id)
        end

        if ShouldUseTarget(Config.Crafting.UseTarget) then
            AddTargetBox(jobTargetZones, 'jc_crafting_' .. crafting.id, coords, crafting.label, 'fa-solid fa-hammer', canUse, onUse, Config.Crafting.InteractDistance)
        else
            SpawnMarkerThread(isAlive, coords,
                { type = crafting.marker_type, size = crafting.marker_size, color = crafting.marker_color },
                crafting.label, 'hammer', canUse, onUse, Config.Crafting.DrawDistance, Config.Crafting.InteractDistance)
        end
    end

    for _, menu in pairs(bossMenus) do
        local coords = ParseCoords(menu.coords)
        local canUse = function()
            return IsClientBoss(menu.job_name)
        end
        local onUse = function()
            OpenBossMenu(menu.job_name)
        end

        if ShouldUseTarget(Config.Wardrobe.UseTarget) then
            AddTargetBox(jobTargetZones, 'jc_bossmenu_' .. menu.id, coords, menu.label, 'fa-solid fa-briefcase', canUse, onUse, Config.Wardrobe.InteractDistance)
        else
            SpawnMarkerThread(isAlive, coords,
                { type = menu.marker_type, size = menu.marker_size, color = menu.marker_color },
                menu.label, 'briefcase', canUse, onUse, Config.Wardrobe.DrawDistance, Config.Wardrobe.InteractDistance)
        end
    end
end

function SpawnSellers(myVersion)
    for _, seller in pairs(sellers) do
        local coords = ParseCoords(seller.coords)
        local ped = SpawnStaticPed(seller.ped_model, coords, seller.heading)
        if ped then
            spawnedSellers[seller.id] = ped
        end

        CreateThread(function()
            local isShowing = false
            while jobZonesVersion == myVersion do
                local sleep = 1000
                local dist = #(GetEntityCoords(PlayerPedId()) - vector3(coords.x, coords.y, coords.z))
                if dist < 3.0 then
                    sleep = 0
                    if dist < 2.5 then
                        if not isShowing then
                            lib.showTextUI('[E] - ' .. seller.label, { position = 'left-center', icon = 'user-tie' })
                            isShowing = true
                        end
                        if IsControlJustPressed(0, 38) then
                            lib.hideTextUI()
                            isShowing = false
                            TriggerServerEvent('jobcreator:server:getSellerItems', seller.id)
                        end
                    elseif isShowing then
                        lib.hideTextUI()
                        isShowing = false
                    end
                elseif isShowing then
                    lib.hideTextUI()
                    isShowing = false
                end
                Wait(sleep)
            end
            if isShowing then lib.hideTextUI() end
        end)
    end
end

function SpawnShops(myVersion)
    for _, shop in pairs(shops) do
        local coords = ParseCoords(shop.coords)
        local ped = SpawnStaticPed(shop.ped_model, coords, shop.heading)
        if ped then
            spawnedShops[shop.id] = ped
        end

        CreateThread(function()
            local isShowing = false
            while jobZonesVersion == myVersion do
                local sleep = 1000
                local dist = #(GetEntityCoords(PlayerPedId()) - vector3(coords.x, coords.y, coords.z))
                if dist < 3.0 then
                    sleep = 0
                    if dist < 2.5 then
                        if not isShowing then
                            lib.showTextUI('[E] - ' .. shop.label, { position = 'left-center', icon = 'shop' })
                            isShowing = true
                        end
                        if IsControlJustPressed(0, 38) then
                            lib.hideTextUI()
                            isShowing = false
                            TriggerServerEvent('jobcreator:server:getShopItems', shop.id)
                        end
                    elseif isShowing then
                        lib.hideTextUI()
                        isShowing = false
                    end
                elseif isShowing then
                    lib.hideTextUI()
                    isShowing = false
                end
                Wait(sleep)
            end
            if isShowing then lib.hideTextUI() end
        end)
    end
end

RegisterNetEvent('jobcreator:client:receivePublicLocations', function(data)
    publicZonesVersion = publicZonesVersion + 1
    local myVersion = publicZonesVersion

    ClearTargetZones(publicTargetZones)
    publicTargetZones = {}
    ClearPeds(spawnedPublicSellers)
    spawnedPublicSellers = {}
    ClearPeds(spawnedPublicShops)
    spawnedPublicShops = {}

    publicWardrobes = data.wardrobes or {}
    publicRegisters = data.registers or {}
    publicCraftingStations = data.crafting or {}
    publicShops = data.shops or {}
    publicSellers = data.sellers or {}
    publicStashes = data.stashes or {}

    local allPublicLocations = {}
    local function pushPub(list, locType)
        for _, loc in pairs(list) do
            table.insert(allPublicLocations, {
                id = loc.id,
                type = locType,
                label = loc.label
            })
        end
    end

    pushPub(publicWardrobes, 'wardrobe')
    pushPub(publicRegisters, 'register')
    pushPub(publicCraftingStations, 'crafting')
    pushPub(publicShops, 'shop')
    pushPub(publicSellers, 'seller')
    pushPub(publicStashes, 'stash')

    SendNUIMessage({
        action = 'updatePublicLocationsList',
        locations = allPublicLocations
    })

    Wait(50)
    if publicZonesVersion ~= myVersion then return end

    CreatePublicLocationZones(myVersion)
    SpawnPublicSellers(myVersion)
    SpawnPublicShops(myVersion)
end)

function CreatePublicLocationZones(myVersion)
    local isAlive = function() return publicZonesVersion == myVersion end

    for _, wardrobe in pairs(publicWardrobes) do
        local coords = ParseCoords(wardrobe.coords)
        SpawnMarkerThread(isAlive, coords,
            { type = wardrobe.marker_type, size = wardrobe.marker_size, color = wardrobe.marker_color },
            wardrobe.label, 'shirt', nil, OpenClothingMenu, 10.0, 2.5)
    end

    for _, register in pairs(publicRegisters) do
        local coords = ParseCoords(register.coords)
        SpawnMarkerThread(isAlive, coords,
            { type = register.marker_type, size = register.marker_size, color = register.marker_color },
            register.label, 'cash-register', nil, function()
                NotifyClient('Public register interaction - configure as needed', 'info')
            end, 10.0, 2.5)
    end

    for _, crafting in pairs(publicCraftingStations) do
        local coords = ParseCoords(crafting.coords)
        SpawnMarkerThread(isAlive, coords,
            { type = crafting.marker_type, size = crafting.marker_size, color = crafting.marker_color },
            crafting.label, 'hammer', nil, function()
                TriggerServerEvent('jobcreator:server:getPublicCraftingRecipes', crafting.id)
            end, 10.0, 2.5)
    end

    for _, stash in pairs(publicStashes) do
        local coords = ParseCoords(stash.coords)
        SpawnMarkerThread(isAlive, coords,
            { type = stash.marker_type, size = stash.marker_size, color = stash.marker_color },
            stash.label, 'box', nil, function()
                TriggerServerEvent('jobcreator:server:openStash', 'public_stash', stash.id)
            end, 10.0, 2.5)
    end
end

function SpawnPublicSellers(myVersion)
    for _, seller in pairs(publicSellers) do
        local coords = ParseCoords(seller.coords)
        local ped = SpawnStaticPed(seller.ped_model, coords, seller.heading)
        if ped then
            spawnedPublicSellers[seller.id] = ped
        end

        CreateThread(function()
            local isShowing = false
            while publicZonesVersion == myVersion do
                local sleep = 1000
                local dist = #(GetEntityCoords(PlayerPedId()) - vector3(coords.x, coords.y, coords.z))
                if dist < 3.0 then
                    sleep = 0
                    if dist < 2.5 then
                        if not isShowing then
                            lib.showTextUI('[E] - ' .. seller.label, { position = 'left-center', icon = 'user-tie' })
                            isShowing = true
                        end
                        if IsControlJustPressed(0, 38) then
                            lib.hideTextUI()
                            isShowing = false
                            TriggerServerEvent('jobcreator:server:getPublicSellerItems', seller.id)
                        end
                    elseif isShowing then
                        lib.hideTextUI()
                        isShowing = false
                    end
                elseif isShowing then
                    lib.hideTextUI()
                    isShowing = false
                end
                Wait(sleep)
            end
            if isShowing then lib.hideTextUI() end
        end)
    end
end

function SpawnPublicShops(myVersion)
    for _, shop in pairs(publicShops) do
        local coords = ParseCoords(shop.coords)
        local ped = SpawnStaticPed(shop.ped_model, coords, shop.heading)
        if ped then
            spawnedPublicShops[shop.id] = ped
        end

        CreateThread(function()
            local isShowing = false
            while publicZonesVersion == myVersion do
                local sleep = 1000
                local dist = #(GetEntityCoords(PlayerPedId()) - vector3(coords.x, coords.y, coords.z))
                if dist < 3.0 then
                    sleep = 0
                    if dist < 2.5 then
                        if not isShowing then
                            lib.showTextUI('[E] - ' .. shop.label, { position = 'left-center', icon = 'shop' })
                            isShowing = true
                        end
                        if IsControlJustPressed(0, 38) then
                            lib.hideTextUI()
                            isShowing = false
                            TriggerServerEvent('jobcreator:server:getPublicShopItems', shop.id)
                        end
                    elseif isShowing then
                        lib.hideTextUI()
                        isShowing = false
                    end
                elseif isShowing then
                    lib.hideTextUI()
                    isShowing = false
                end
                Wait(sleep)
            end
            if isShowing then lib.hideTextUI() end
        end)
    end
end

function OpenRegisterMenu(register)
    local pd = GetCurrentPlayerData()
    if not pd.job or pd.job.name ~= register.job_name then
        NotifyClient('You don\'t work here!', 'error')
        return
    end

    lib.registerContext({
        id = 'register_menu',
        title = register.label,
        options = {
            {
                title = 'Charge Customer',
                description = 'Create an invoice for a customer',
                icon = 'money-bill',
                onSelect = function()
                    ChargeCustomer(register.job_name)
                end
            },
            {
                title = 'Open Cash Register Stash',
                description = 'Access the cash register storage',
                icon = 'cash-register',
                onSelect = function()
                    TriggerServerEvent('jobcreator:server:openStash', 'register_stash', register.id)
                end
            }
        }
    })
    lib.showContext('register_menu')
end

function ChargeCustomer(jobName)
    local input = lib.inputDialog('Charge Customer', {
        { type = 'number', label = 'Player ID', description = 'ID of nearby player', required = true },
        { type = 'number', label = 'Amount', description = 'Amount to charge', required = true, min = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:requestPayment', input[1], input[2], jobName)
end

RegisterNetEvent('jobcreator:client:showPaymentDialog', function(_, amount, _)
    local alert = lib.alertDialog({
        header = 'Payment Request',
        content = 'You are being charged $' .. amount .. '. How would you like to pay?',
        centered = true,
        cancel = true,
        labels = {
            cancel = 'Decline',
            confirm = 'Choose Payment'
        }
    })

    if alert == 'confirm' then
        lib.registerContext({
            id = 'payment_method',
            title = 'Select Payment Method',
            options = {
                {
                    title = 'Pay with Cash',
                    description = '$' .. amount,
                    icon = 'money-bill',
                    onSelect = function()
                        TriggerServerEvent('jobcreator:server:processPayment', 'cash')
                    end
                },
                {
                    title = 'Pay with Bank',
                    description = '$' .. amount,
                    icon = 'credit-card',
                    onSelect = function()
                        TriggerServerEvent('jobcreator:server:processPayment', 'bank')
                    end
                }
            }
        })
        lib.showContext('payment_method')
    else
        TriggerServerEvent('jobcreator:server:declinePayment')
    end
end)

function OpenBossMenu(jobName)
    local pd = GetCurrentPlayerData()
    if IsClientBoss(jobName) then
        lib.registerContext({
            id = 'boss_menu_' .. jobName,
            title = (pd.job.label or jobName) .. ' - Boss Menu',
            options = {
                {
                    title = 'Manage Employees',
                    icon = 'users',
                    onSelect = function()
                        TriggerServerEvent('jobcreator:server:getEmployees', jobName)
                    end
                },
                {
                    title = 'Hire Employee',
                    icon = 'user-plus',
                    onSelect = function()
                        HireEmployee(jobName)
                    end
                },
                {
                    title = 'Society Management',
                    icon = 'money-bill',
                    onSelect = function()
                        TriggerServerEvent('jobcreator:server:getSocietyBalance', jobName)
                    end
                }
            }
        })
        lib.showContext('boss_menu_' .. jobName)
    else
        NotifyClient('You are not a boss!', 'error')
    end
end

RegisterNetEvent('jobcreator:client:openBossMenu', function(jobName)
    local pd = GetCurrentPlayerData()
    OpenBossMenu(jobName or (pd.job and pd.job.name))
end)

function HireEmployee(jobName)
    local input = lib.inputDialog('Hire Employee', {
        { type = 'number', label = 'Player ID', description = 'ID of nearby player', required = true },
        { type = 'number', label = 'Starting Grade', description = 'Starting grade level', required = true, min = 0 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:hireEmployee', input[1], jobName, input[2])
end

RegisterNetEvent('jobcreator:client:showSocietyMenu', function(jobName, balance)
    lib.registerContext({
        id = 'society_menu',
        title = 'Society Management',
        menu = 'boss_menu_' .. jobName,
        options = {
            {
                title = 'Society Balance',
                description = '$' .. balance,
                icon = 'wallet',
                disabled = true
            },
            {
                title = 'Deposit Money',
                description = 'Deposit cash to society',
                icon = 'arrow-up',
                onSelect = function()
                    DepositMoney(jobName)
                end
            },
            {
                title = 'Withdraw Money',
                description = 'Withdraw from society',
                icon = 'arrow-down',
                onSelect = function()
                    WithdrawMoney(jobName)
                end
            }
        }
    })
    lib.showContext('society_menu')
end)

function DepositMoney(jobName)
    local input = lib.inputDialog('Deposit Money', {
        { type = 'number', label = 'Amount', description = 'Amount to deposit', required = true, min = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:depositMoney', jobName, input[1])
end

function WithdrawMoney(jobName)
    local input = lib.inputDialog('Withdraw Money', {
        { type = 'number', label = 'Amount', description = 'Amount to withdraw', required = true, min = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:withdrawMoney', jobName, input[1])
end

RegisterNetEvent('jobcreator:client:showCrafting', function(recipes, craftingId, jobName)
    local options = {}

    for _, recipe in pairs(recipes or {}) do
        local parts = {}
        for item, amount in pairs(recipe.ingredients or {}) do
            table.insert(parts, item .. ' x' .. amount)
        end

        table.insert(options, {
            title = recipe.label,
            description = 'Requires: ' .. table.concat(parts, ', '),
            icon = 'hammer',
            onSelect = function()
                TriggerServerEvent('jobcreator:server:craftItem', recipe.id, craftingId, false)
            end
        })
    end

    if IsClientBoss(jobName) then
        table.insert(options, {
            title = 'Add Recipe',
            description = 'Create a new crafting recipe',
            icon = 'plus',
            iconColor = 'green',
            onSelect = function()
                AddCraftingRecipe(craftingId)
            end
        })
    end

    lib.registerContext({
        id = 'crafting_menu',
        title = 'Crafting Station',
        options = options
    })
    lib.showContext('crafting_menu')
end)

function AddCraftingRecipe(craftingId)
    local input = lib.inputDialog('Add Crafting Recipe', {
        { type = 'input', label = 'Item to Craft', description = 'Item spawn name (e.g., bread)', required = true },
        { type = 'input', label = 'Item Label', description = 'Display name', required = true },
        { type = 'number', label = 'Amount Crafted', description = 'How many you get', required = true, min = 1 },
        { type = 'number', label = 'Craft Duration (seconds)', description = 'Time to craft', required = true, min = 1, max = 60 }
    })

    if not input then return end

    local recipeData = {
        item = input[1],
        label = input[2],
        amount = input[3],
        time = input[4],
        ingredients = {}
    }

    local addingIngredients = true
    local ingredientCount = 0

    while addingIngredients and ingredientCount < 5 do
        local ingredientInput = lib.inputDialog('Add Ingredient (' .. (ingredientCount + 1) .. '/5)', {
            { type = 'input', label = 'Item Name', description = 'Item spawn name (e.g., water)', required = false },
            { type = 'number', label = 'Amount Required', description = 'How many needed', required = false, min = 1 }
        })

        if ingredientInput and ingredientInput[1] and ingredientInput[1] ~= '' then
            recipeData.ingredients[ingredientInput[1]] = ingredientInput[2] or 1
            ingredientCount = ingredientCount + 1

            if ingredientCount < 5 then
                local alert = lib.alertDialog({
                    header = 'Add Another Ingredient?',
                    content = 'You have ' .. (5 - ingredientCount) .. ' ingredient slots left. Add another?',
                    centered = true,
                    cancel = true
                })
                if alert ~= 'confirm' then
                    addingIngredients = false
                end
            else
                addingIngredients = false
            end
        else
            addingIngredients = false
        end
    end

    if next(recipeData.ingredients) == nil then
        NotifyClient('You must add at least 1 ingredient!', 'error')
        return
    end

    TriggerServerEvent('jobcreator:server:addCraftingRecipe', craftingId, recipeData)
end

RegisterNetEvent('jobcreator:client:startCrafting', function(recipe, _)
    NotifyClient('Crafting ' .. recipe.label .. '...', 'info')

    local success = lib.progressBar({
        duration = recipe.time * 1000,
        label = 'Crafting ' .. recipe.label,
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true,
            combat = true
        },
        anim = {
            dict = 'mini@repair',
            clip = 'fixing_a_player'
        }
    })

    TriggerServerEvent('jobcreator:server:finishCrafting', success)
end)

RegisterNetEvent('jobcreator:client:showShop', function(items, shopId)
    local options = {}

    for _, item in pairs(items or {}) do
        table.insert(options, {
            title = item.label,
            description = 'Price: $' .. item.price,
            icon = 'shopping-cart',
            onSelect = function()
                BuyShopItem(item, shopId, false)
            end
        })
    end

    if IsClientBoss() then
        table.insert(options, {
            title = 'Add Item',
            description = 'Add new item to shop',
            icon = 'plus',
            iconColor = 'green',
            onSelect = function()
                AddShopItem(shopId)
            end
        })

        if items and #items > 0 then
            table.insert(options, {
                title = 'Remove Item',
                description = 'Remove item from shop',
                icon = 'trash',
                iconColor = 'red',
                onSelect = function()
                    RemoveShopItemMenu(items, shopId)
                end
            })
        end
    end

    if #options == 0 then
        NotifyClient('Shop is empty!', 'info')
        return
    end

    lib.registerContext({
        id = 'shop_menu',
        title = 'Shop',
        options = options
    })
    lib.showContext('shop_menu')
end)

function BuyShopItem(item, shopId, isPublic)
    local input = lib.inputDialog('Purchase Item', {
        { type = 'number', label = 'Amount', description = 'How many to buy?', required = true, min = 1, default = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:buyShopItem', item.id, shopId, input[1], isPublic and true or false)
end

function AddShopItem(shopId)
    local input = lib.inputDialog('Add Shop Item', {
        { type = 'input', label = 'Item Spawn Name', description = 'e.g., water', required = true },
        { type = 'input', label = 'Item Label', description = 'Display name', required = true },
        { type = 'number', label = 'Price', description = 'Price per item', required = true, min = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:addShopItem', shopId, {
        item = input[1],
        label = input[2],
        price = input[3]
    })
end

function RemoveShopItemMenu(items, shopId)
    local options = {}

    for _, item in pairs(items) do
        table.insert(options, {
            title = item.label,
            description = 'Price: $' .. item.price,
            icon = 'trash',
            onSelect = function()
                local alert = lib.alertDialog({
                    header = 'Remove Item',
                    content = 'Are you sure you want to remove "' .. item.label .. '"?',
                    centered = true,
                    cancel = true
                })
                if alert == 'confirm' then
                    TriggerServerEvent('jobcreator:server:removeShopItem', item.id, shopId)
                end
            end
        })
    end

    lib.registerContext({
        id = 'remove_shop_item',
        title = 'Remove Shop Item',
        menu = 'shop_menu',
        options = options
    })
    lib.showContext('remove_shop_item')
end

RegisterNetEvent('jobcreator:client:showSellerShop', function(items, sellerId)
    local options = {}

    for _, item in pairs(items or {}) do
        table.insert(options, {
            title = item.label,
            description = 'Sell for: $' .. item.price,
            icon = 'hand-holding-dollar',
            onSelect = function()
                SellToSeller(item, sellerId, false)
            end
        })
    end

    if IsClientBoss() then
        table.insert(options, {
            title = 'Add Item',
            description = 'Add new item seller will buy',
            icon = 'plus',
            iconColor = 'green',
            onSelect = function()
                AddSellerItem(sellerId)
            end
        })

        if items and #items > 0 then
            table.insert(options, {
                title = 'Remove Item',
                description = 'Remove item from seller',
                icon = 'trash',
                iconColor = 'red',
                onSelect = function()
                    RemoveSellerItemMenu(items, sellerId)
                end
            })
        end
    end

    if #options == 0 then
        NotifyClient('Seller is not buying anything!', 'info')
        return
    end

    lib.registerContext({
        id = 'seller_menu',
        title = 'Sell Items',
        options = options
    })
    lib.showContext('seller_menu')
end)

function SellToSeller(item, sellerId, isPublic)
    local input = lib.inputDialog('Sell Item', {
        { type = 'number', label = 'Amount', description = 'How many to sell?', required = true, min = 1, default = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:sellToSeller', item.id, sellerId, input[1], isPublic and true or false)
end

function AddSellerItem(sellerId)
    local input = lib.inputDialog('Add Seller Item', {
        { type = 'input', label = 'Item Spawn Name', description = 'e.g., water', required = true },
        { type = 'input', label = 'Item Label', description = 'Display name', required = true },
        { type = 'number', label = 'Price', description = 'Price per item', required = true, min = 1 }
    })

    if not input then return end
    TriggerServerEvent('jobcreator:server:addSellerItem', sellerId, {
        item = input[1],
        label = input[2],
        price = input[3]
    })
end

function RemoveSellerItemMenu(items, sellerId)
    local options = {}

    for _, item in pairs(items) do
        table.insert(options, {
            title = item.label,
            description = 'Price: $' .. item.price,
            icon = 'trash',
            onSelect = function()
                local alert = lib.alertDialog({
                    header = 'Remove Item',
                    content = 'Are you sure you want to remove "' .. item.label .. '"?',
                    centered = true,
                    cancel = true
                })
                if alert == 'confirm' then
                    TriggerServerEvent('jobcreator:server:removeSellerItem', item.id, sellerId)
                end
            end
        })
    end

    lib.registerContext({
        id = 'remove_seller_item',
        title = 'Remove Seller Item',
        menu = 'seller_menu',
        options = options
    })
    lib.showContext('remove_seller_item')
end

RegisterNetEvent('jobcreator:client:showPublicShop', function(items, shopId)
    local options = {}
    for _, item in pairs(items or {}) do
        table.insert(options, {
            title = item.label,
            description = 'Price: $' .. item.price,
            icon = 'shopping-cart',
            onSelect = function()
                BuyShopItem(item, shopId, true)
            end
        })
    end

    if #options == 0 then
        NotifyClient('Shop is empty!', 'info')
        return
    end

    lib.registerContext({
        id = 'public_shop_menu',
        title = 'Public Shop',
        options = options
    })
    lib.showContext('public_shop_menu')
end)

RegisterNetEvent('jobcreator:client:showPublicSellerShop', function(items, sellerId)
    local options = {}
    for _, item in pairs(items or {}) do
        table.insert(options, {
            title = item.label,
            description = 'Sell for: $' .. item.price,
            icon = 'hand-holding-dollar',
            onSelect = function()
                SellToSeller(item, sellerId, true)
            end
        })
    end

    if #options == 0 then
        NotifyClient('Seller is not buying anything!', 'info')
        return
    end

    lib.registerContext({
        id = 'public_seller_menu',
        title = 'Public Seller',
        options = options
    })
    lib.showContext('public_seller_menu')
end)

RegisterNetEvent('jobcreator:client:showPublicCrafting', function(recipes, craftingId)
    local options = {}
    for _, recipe in pairs(recipes or {}) do
        local parts = {}
        for item, amount in pairs(recipe.ingredients or {}) do
            table.insert(parts, item .. ' x' .. amount)
        end

        table.insert(options, {
            title = recipe.label,
            description = 'Requires: ' .. table.concat(parts, ', '),
            icon = 'hammer',
            onSelect = function()
                TriggerServerEvent('jobcreator:server:craftItem', recipe.id, craftingId, true)
            end
        })
    end

    lib.registerContext({
        id = 'public_crafting_menu',
        title = 'Public Crafting',
        options = options
    })
    lib.showContext('public_crafting_menu')
end)

RegisterNetEvent('jobcreator:client:openOxStash', function(stashId)
    exports.ox_inventory:openInventory('stash', stashId)
end)

RegisterNetEvent('jobcreator:client:openESXStash', function(stashType, locId, stashLabel, stashItems, playerItems)
    lib.registerContext({
        id = 'jc_esx_stash_main',
        title = stashLabel or 'Stash',
        options = {
            {
                title = 'Deposit Item',
                description = 'Move an item from your inventory into storage',
                icon = 'arrow-down',
                onSelect = function()
                    local depOptions = {}
                    for _, it in ipairs(playerItems or {}) do
                        table.insert(depOptions, {
                            title = it.label .. ' (x' .. it.count .. ')',
                            icon = 'box',
                            onSelect = function()
                                local input = lib.inputDialog('Deposit ' .. it.label, {
                                    { type = 'number', label = 'Amount', required = true, min = 1, max = it.count, default = 1 }
                                })
                                if input and input[1] then
                                    TriggerServerEvent('jobcreator:server:depositStashItem', stashType, locId, it.name, input[1])
                                end
                            end
                        })
                    end

                    if #depOptions == 0 then
                        NotifyClient('You have no items to deposit!', 'info')
                        return
                    end

                    lib.registerContext({
                        id = 'jc_esx_stash_deposit',
                        title = 'Deposit Item',
                        menu = 'jc_esx_stash_main',
                        options = depOptions
                    })
                    lib.showContext('jc_esx_stash_deposit')
                end
            },
            {
                title = 'Withdraw Item',
                description = 'Take an item from storage into your inventory',
                icon = 'arrow-up',
                onSelect = function()
                    local wdOptions = {}
                    for _, it in ipairs(stashItems or {}) do
                        table.insert(wdOptions, {
                            title = it.label .. ' (x' .. it.count .. ')',
                            icon = 'box-open',
                            onSelect = function()
                                local input = lib.inputDialog('Withdraw ' .. it.label, {
                                    { type = 'number', label = 'Amount', required = true, min = 1, max = it.count, default = 1 }
                                })
                                if input and input[1] then
                                    TriggerServerEvent('jobcreator:server:withdrawStashItem', stashType, locId, it.item, input[1])
                                end
                            end
                        })
                    end

                    if #wdOptions == 0 then
                        NotifyClient('This stash is empty!', 'info')
                        return
                    end

                    lib.registerContext({
                        id = 'jc_esx_stash_withdraw',
                        title = 'Withdraw Item',
                        menu = 'jc_esx_stash_main',
                        options = wdOptions
                    })
                    lib.showContext('jc_esx_stash_withdraw')
                end
            }
        }
    })
    lib.showContext('jc_esx_stash_main')
end)

RegisterNetEvent('jobcreator:client:notify', function(_, description, nType)
    NotifyClient(description, nType)
end)

lib.callback.register('jobcreator:progressBar', function(time)
    return lib.progressCircle({
        duration = time,
        position = 'bottom',
        label = 'Crafting...',
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true,
            combat = true
        },
        anim = {
            dict = 'mini@repair',
            clip = 'fixing_a_player'
        }
    })
end)

RegisterNetEvent('jobcreator:client:startShopItemCreation', function(shopId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'shop', locationId = shopId, locationLabel = 'Shop Items' })
end)

RegisterNetEvent('jobcreator:client:startSellerItemCreation', function(sellerId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'seller', locationId = sellerId, locationLabel = 'Seller Items' })
end)

RegisterNetEvent('jobcreator:client:startRecipeCreation', function(craftingId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'crafting', locationId = craftingId, locationLabel = 'Crafting Recipes' })
end)

RegisterNetEvent('jobcreator:client:startPublicShopItemCreation', function(shopId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'public_shop', locationId = shopId, locationLabel = 'Public Shop Items' })
end)

RegisterNetEvent('jobcreator:client:startPublicSellerItemCreation', function(sellerId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'public_seller', locationId = sellerId, locationLabel = 'Public Seller Items' })
end)

RegisterNetEvent('jobcreator:client:startPublicRecipeCreation', function(craftingId)
    SendNUIMessage({ action = 'showItemsForm', locationType = 'public_crafting', locationId = craftingId, locationLabel = 'Public Crafting Recipes' })
end)

RegisterNetEvent('jobcreator:client:showEmployees', function(jobName, employees)
    if not employees or #employees == 0 then
        NotifyClient('No employees found for this job', 'info')
        return
    end

    local options = {}
    for _, employee in pairs(employees) do
        table.insert(options, {
            title = employee.name,
            description = 'Grade: ' .. employee.gradeName .. ' (Level ' .. employee.grade .. ')',
            icon = 'user',
            onSelect = function()
                ManageEmployeeMenu(employee, jobName)
            end
        })
    end

    lib.registerContext({
        id = 'employees_list',
        title = 'Manage Employees',
        menu = 'boss_menu_' .. jobName,
        options = options
    })
    lib.showContext('employees_list')
end)

function ManageEmployeeMenu(employee, jobName)
    lib.registerContext({
        id = 'manage_employee',
        title = employee.name,
        menu = 'employees_list',
        options = {
            {
                title = 'Change Grade',
                description = 'Promote or demote this employee',
                icon = 'arrow-up',
                onSelect = function()
                    TriggerServerEvent('jobcreator:server:getJobGrades', jobName, employee.identifier)
                end
            },
            {
                title = 'Fire Employee',
                description = 'Remove this employee from the job',
                icon = 'user-xmark',
                iconColor = 'red',
                onSelect = function()
                    local alert = lib.alertDialog({
                        header = 'Fire Employee',
                        content = 'Are you sure you want to fire ' .. employee.name .. '?',
                        centered = true,
                        cancel = true
                    })
                    if alert == 'confirm' then
                        TriggerServerEvent('jobcreator:server:fireEmployee', employee.identifier, jobName)
                    end
                end
            }
        }
    })
    lib.showContext('manage_employee')
end

RegisterNetEvent('jobcreator:client:showGradeSelection', function(grades, identifier, jobName)
    local options = {}
    local sortedKeys = {}
    for gradeKey in pairs(grades or {}) do
        local num = tonumber(gradeKey)
        if num then table.insert(sortedKeys, num) end
    end
    table.sort(sortedKeys)

    for _, num in ipairs(sortedKeys) do
        local gradeData = grades[tostring(num)]
        if gradeData then
            table.insert(options, {
                title = gradeData.name,
                description = 'Level ' .. num .. ' - $' .. (gradeData.payment or 0) .. (gradeData.isboss and ' (Boss)' or ''),
                icon = gradeData.isboss and 'crown' or 'user',
                onSelect = function()
                    TriggerServerEvent('jobcreator:server:setEmployeeGrade', identifier, jobName, num)
                end
            })
        end
    end

    lib.registerContext({
        id = 'grade_selection',
        title = 'Select Grade',
        menu = 'manage_employee',
        options = options
    })
    lib.showContext('grade_selection')
end)
