
function _U(key, ...)
    local lang = (Locales and (Locales[Config.Locale] or Locales['en'])) or {}
    local str = lang[key] or (Locales['en'] and Locales['en'][key]) or key
    local args = { ... }
    if #args > 0 then
        local ok, res = pcall(string.format, str, table.unpack(args))
        if ok then return res end
    end
    return str
end

PlayerData = {}
onDuty = false

RegisterNetEvent('esx:playerLoaded', function(xPlayer)
    PlayerData = xPlayer
end)

RegisterNetEvent('esx:setJob', function(job)
    PlayerData.job = job
end)

AddEventHandler('onResourceStart', function(res)
    if res == GetCurrentResourceName() then
        PlayerData = ESX.GetPlayerData() or {}
    end
end)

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

function IsEMS()
    local job = GetCurrentEMSJob()
    return job ~= nil and IsEMSJobName(job.name)
end

function IsBoss()
    local job = GetCurrentEMSJob()
    if not job or job.name ~= (Config.JobName or 'ambulance') then return false end

    local gradeNum = tonumber(job.grade)
    local targetGrade = tonumber(Config.BossGrade or 4)
    if gradeNum == targetGrade or job.grade_name == 'boss' or job.name == 'boss' then
        return true
    end

    for _, g in ipairs(Config.BossGrades or { 4 }) do
        if tonumber(g) and tonumber(g) == gradeNum then
            return true
        end
    end

    return false
end

function IsOnDuty()
    return onDuty == true
end

RegisterNetEvent('ambulance:client:setDuty', function(state)
    local wasDuty = onDuty
    onDuty = state
    if state then
        ESX.ShowNotification(_U('duty_on'))
        TriggerServerEvent('ambulance:server:requestDutyBlips')
    else
        ESX.ShowNotification(_U('duty_off'))

        if ClearAllDutyBlips then
            ClearAllDutyBlips()
        end

        if wasDuty and inUniform then
            RemoveUniform(true)
        end
    end
end)

function ToggleDuty()
    if not IsEMS() then
        ESX.ShowNotification(_U('not_ems'))
        return
    end
    lib.callback.await('ambulance:server:toggleDuty', false)
end

inUniform = false
local savedSkin = nil
local savedAppearance = nil

local function IsOxAppearance()
    return GetResourceState('ox_appearance') == 'started'
end

local function IsMale()
    return IsPedModel(cache.ped, `mp_m_freemode_01`)
end

local function ApplyUniformParts(outfit)
    local ped = cache.ped

    if outfit.tshirt_1 then SetPedComponentVariation(ped, 8, outfit.tshirt_1, outfit.tshirt_2 or 0, 0) end
    if outfit.torso_1  then SetPedComponentVariation(ped, 11, outfit.torso_1, outfit.torso_2 or 0, 0) end
    if outfit.arms     then SetPedComponentVariation(ped, 3, outfit.arms, 0, 0) end
    if outfit.pants_1  then SetPedComponentVariation(ped, 4, outfit.pants_1, outfit.pants_2 or 0, 0) end
    if outfit.shoes_1  then SetPedComponentVariation(ped, 6, outfit.shoes_1, outfit.shoes_2 or 0, 0) end
    if outfit.mask_1   then SetPedComponentVariation(ped, 1, outfit.mask_1, outfit.mask_2 or 0, 0) end
    if outfit.bproof_1 then SetPedComponentVariation(ped, 9, outfit.bproof_1, outfit.bproof_2 or 0, 0) end
    if outfit.bags_1   then SetPedComponentVariation(ped, 5, outfit.bags_1, outfit.bags_2 or 0, 0) end
    if outfit.chain_1  then SetPedComponentVariation(ped, 7, outfit.chain_1, outfit.chain_2 or 0, 0) end
    if outfit.decals_1 then SetPedComponentVariation(ped, 10, outfit.decals_1, outfit.decals_2 or 0, 0) end

    if outfit.helmet_1 then SetPedPropIndex(ped, 0, outfit.helmet_1, outfit.helmet_2 or 0, true) else ClearPedProp(ped, 0) end
    if outfit.glasses_1 then SetPedPropIndex(ped, 1, outfit.glasses_1, outfit.glasses_2 or 0, true) else ClearPedProp(ped, 1) end
end

local function SaveCivilian()
    if IsOxAppearance() then
        savedAppearance = exports.ox_appearance:getPedAppearance(cache.ped)
    elseif GetResourceState('skinchanger') == 'started' then
        TriggerEvent('skinchanger:getSkin', function(skin) savedSkin = skin end)
    end
end

function WearUniform(key)
    local set = Config.Uniforms[key]
    if not set then return end
    if not inUniform then SaveCivilian() end
    local outfit = IsMale() and set.male or set.female
    ApplyUniformParts(outfit)
    inUniform = true
    ESX.ShowNotification(_U('uniform_wear'))
end

function RemoveUniform(silent)
    if IsOxAppearance() and savedAppearance then
        exports.ox_appearance:setPedAppearance(cache.ped, savedAppearance)
    elseif savedSkin and GetResourceState('skinchanger') == 'started' then
        TriggerEvent('skinchanger:loadSkin', savedSkin)
    else

        ESX.TriggerServerCallback('esx_skin:getPlayerSkin', function(skin)
            if skin then TriggerEvent('skinchanger:loadSkin', skin) end
        end)
    end
    inUniform = false
    savedSkin = nil
    savedAppearance = nil
    if not silent then
        ESX.ShowNotification(_U('uniform_remove'))
    end
end

function OpenCloakroom()
    if not IsEMS() then
        ESX.ShowNotification(_U('not_ems'))
        return
    end
    lib.registerContext({
        id = 'ems_cloakroom',
        title = _U('cloakroom_title'),
        options = {
            { title = _U('uniform_recruit'),  icon = 'shirt', onSelect = function() WearUniform('recruit') end },
            { title = _U('uniform_ems'),      icon = 'user-doctor', onSelect = function() WearUniform('ems') end },
            { title = _U('uniform_boss'),     icon = 'user-tie', onSelect = function() WearUniform('boss') end },
            { title = _U('uniform_civilian'), icon = 'person', onSelect = function() RemoveUniform(false) end },
        }
    })
    lib.showContext('ems_cloakroom')
end

function OpenStashMenu()
    if not IsEMS() then
        ESX.ShowNotification(_U('not_ems'))
        return
    end
    lib.registerContext({
        id = 'ems_stash',
        title = _U('stash_menu_title'),
        options = {
            {
                title = _U('stash_personal'),
                description = _U('stash_personal_d'),
                icon = 'box-open',
                onSelect = function() OpenStash('personal') end,
            },
            {
                title = _U('stash_shared'),
                description = _U('stash_shared_d'),
                icon = 'boxes-stacked',
                onSelect = function() OpenStash('shared') end,
            },
        }
    })
    lib.showContext('ems_stash')
end

function OpenStash(kind)
    local data = lib.callback.await('ambulance:server:registerStash', false, kind)
    if not data or not data.id then return end
    exports.ox_inventory:openInventory('stash', {
        id = data.id,
        slots = data.slots,
        weight = data.weight,
        maxWeight = data.weight,
    })
end

function OpenPharmacy()
    if not IsEMS() then
        ESX.ShowNotification(_U('not_ems'))
        return
    end
    if Config.RequireDutyForPharmacy and not IsOnDuty() then
        ESX.ShowNotification(_U('must_be_onduty'))
        return
    end
    local job = GetCurrentEMSJob()
    local myGrade = (job and tonumber(job.grade)) or 0
    local isFa = (Config.Locale == 'fa')
    local items = {}
    for _, item in ipairs(Config.PharmacyItems) do
        local locked = myGrade < (item.minGrade or 0)
        items[#items + 1] = {
            name = item.name,
            label = isFa and (item.label or item.name) or (item.labelEn or item.label or item.name),
            desc = isFa and (item.desc or '') or (item.descEn or item.desc or ''),
            price = item.price or 100,
            minGrade = item.minGrade or 0,
            locked = locked
        }
    end

    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openPharmacy',
        items = items,
        locale = Config.Locale or 'en'
    })
end

RegisterNUICallback('closePharmacy', function(_, cb)
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

RegisterNUICallback('buyPharmacyItem', function(data, cb)
    local itemName = data and data.name
    local count = tonumber(data and data.count) or 1
    if not itemName or count <= 0 then
        cb({ success = false, message = 'Invalid item' })
        return
    end

    local res = lib.callback.await('ambulance:server:buyPharmacyItem', false, itemName, count)
    cb(res or { success = false })
end)

RegisterCommand('pharmacy', function()
    OpenPharmacy()
end, false)

local pharmacyPed = nil
local pharmacyTargetReady = false

local function AttachPharmacyTarget(ped)
    if not Config.UseOxTarget or not exports.ox_target then return false end

    local ok, err = pcall(function()
        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'ems_pharmacy_npc',
                icon = 'fa-solid fa-pills',
                label = _U('pharmacy_point'),
                groups = { Config.JobName },
                distance = 3.0,
                canInteract = function()
                    return IsEMS()
                end,
                onSelect = function()
                    OpenPharmacy()
                end,
            }
        })
    end)

    if not ok then
        print(('[ambulance-job] Failed to register pharmacy ox_target option: %s'):format(tostring(err)))
        return false
    end

    print('[ambulance-job] Pharmacy NPC ox_target option registered.')
    return true
end

local function SpawnPharmacyNPC()
    if not Config.PharmacyPed or not Config.PharmacyPed.enabled then return false end
    if pharmacyPed and DoesEntityExist(pharmacyPed) then return true end

    local cfg = Config.PharmacyPed
    local modelHash = type(cfg.model) == 'number' and cfg.model or joaat(cfg.model)

    local ok, err = pcall(function()
        lib.requestModel(modelHash, 10000)
    end)
    if not ok or not HasModelLoaded(modelHash) then
        print(('[ambulance-job] Pharmacy NPC model failed to load: %s'):format(tostring(err or cfg.model)))
        return false
    end

    local coords = cfg.coords
    pharmacyPed = CreatePed(4, modelHash, coords.x, coords.y, coords.z, coords.w or 0.0, false, false)
    SetEntityAsMissionEntity(pharmacyPed, true, true)
    SetPedFleeAttributes(pharmacyPed, 0, false)
    SetPedCombatAttributes(pharmacyPed, 17, true)
    SetPedDiesWhenInjured(pharmacyPed, false)
    SetPedCanRagdollFromPlayerImpact(pharmacyPed, false)
    SetPedCanRagdoll(pharmacyPed, false)
    SetEntityInvincible(pharmacyPed, true)
    FreezeEntityPosition(pharmacyPed, true)
    SetBlockingOfNonTemporaryEvents(pharmacyPed, true)

    if cfg.scenario then
        TaskStartScenarioInPlace(pharmacyPed, cfg.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(modelHash)
    return true
end

local function EnsurePharmacyNPC()
    if not Config.PharmacyPed or not Config.PharmacyPed.enabled then return false end

    if not SpawnPharmacyNPC() then return false end

    if not pharmacyTargetReady then
        pharmacyTargetReady = AttachPharmacyTarget(pharmacyPed)
    end

    return (not Config.UseOxTarget) or pharmacyTargetReady
end

CreateThread(function()

    if Config.UseOxTarget then
        local waited = 0
        while not exports.ox_target and waited < 60000 do
            Wait(500)
            waited = waited + 500
        end
    end

    local ready = false
    for _ = 1, 30 do
        if EnsurePharmacyNPC() then
            ready = true
            break
        end
        Wait(1000)
    end

    if not ready and Config.PharmacyPed and Config.PharmacyPed.enabled then
        print('[ambulance-job] WARNING: pharmacy NPC / ox_target option could not be set up. Check Config.PharmacyPed.model and that ox_target is running.')
    end

    local coords = Config.Locations.bossComputer or vec3(306.32, -571.55, 43.40)
    local oldProp = GetClosestObjectOfType(coords.x, coords.y, coords.z, 2.0, `prop_laptop_01a`, false, false, false)
    if oldProp and DoesEntityExist(oldProp) then
        SetEntityAsMissionEntity(oldProp, true, true)
        DeleteObject(oldProp)
    end

    while true do
        Wait(10000)
        if not (Config.PharmacyPed and Config.PharmacyPed.enabled) then break end

        if pharmacyPed and not DoesEntityExist(pharmacyPed) then
            pharmacyPed = nil
            pharmacyTargetReady = false
            EnsurePharmacyNPC()
        elseif pharmacyPed and not pharmacyTargetReady and Config.UseOxTarget and exports.ox_target then
            pharmacyTargetReady = AttachPharmacyTarget(pharmacyPed)
        end
    end
end)

local revivePed = nil
local reviveTargetReady = false

local function AttachReviveTarget(ped)
    if not Config.UseOxTarget or not exports.ox_target then
        print('[ambulance-job] Hospital Revive NPC: ox_target not available yet, will retry')
        return false
    end

    local cfg = Config.ReviveNpc or {}
    local ok, err = pcall(function()
        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'ems_hospital_revive',
                icon = 'fa-solid fa-user-doctor',
                label = _U('hospital_revive') .. ' ($' .. (cfg.cost or 400) .. ')',
                distance = cfg.distance or 15.0,
                canInteract = function()
                    return DeathData and DeathData.state == 'DOWNED'
                end,
                onSelect = function()
                    if not DeathData or DeathData.state ~= 'DOWNED' then
                        ESX.ShowNotification(_U('hospital_revive_not_downed'))
                        return
                    end
                    print(('[ambulance-job] Hospital Revive: downed player %s requested revive (fee $%s)')
                        :format(GetPlayerName(PlayerId()), (cfg.cost or 400)))
                    local paid = lib.callback.await('ambulance:server:hospitalReviveFee', false)
                    if paid then
                        TriggerEvent('ambulance:client:startHospitalSleep')
                    end
                end,
            }
        })
    end)

    if not ok then
        print(('[ambulance-job] Hospital Revive NPC: failed to attach target option: %s'):format(tostring(err)))
        return false
    end

    print('[ambulance-job] Hospital Revive NPC: ox_target option attached')
    return true
end

local function SpawnReviveNPC()
    local cfg = Config.ReviveNpc
    if not cfg or not cfg.enabled then return false end
    if revivePed and DoesEntityExist(revivePed) then return true end

    local modelHash = type(cfg.model) == 'number' and cfg.model or joaat(cfg.model)
    local ok = pcall(function()
        lib.requestModel(modelHash, 10000)
    end)
    if not ok or not HasModelLoaded(modelHash) then
        print('[ambulance-job] Hospital Revive NPC: model failed to load, will retry in 5s')
        return false
    end

    local c = cfg.coords
    revivePed = CreatePed(4, modelHash, c.x, c.y, c.z, c.w or 0.0, false, false)
    SetEntityAsMissionEntity(revivePed, true, true)
    SetPedFleeAttributes(revivePed, 0, false)
    SetPedCombatAttributes(revivePed, 17, true)
    SetPedDiesWhenInjured(revivePed, false)
    SetPedCanRagdollFromPlayerImpact(revivePed, false)
    SetPedCanRagdoll(revivePed, false)
    SetEntityInvincible(revivePed, true)
    FreezeEntityPosition(revivePed, true)
    SetBlockingOfNonTemporaryEvents(revivePed, true)

    if cfg.scenario then
        TaskStartScenarioInPlace(revivePed, cfg.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(modelHash)
    print(('[ambulance-job] Hospital Revive NPC: ped created (handle %s) at %.2f / %.2f / %.2f')
        :format(tostring(revivePed), c.x, c.y, c.z))
    return true
end

CreateThread(function()
    if not Config.ReviveNpc or not Config.ReviveNpc.enabled then
        print('[ambulance-job] Hospital Revive NPC disabled in config, skipping')
        return
    end
    while true do
        if not (revivePed and DoesEntityExist(revivePed)) then
            SpawnReviveNPC()
        end
        if revivePed and DoesEntityExist(revivePed) and not reviveTargetReady then
            reviveTargetReady = AttachReviveTarget(revivePed)
        end
        Wait(5000)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if pharmacyPed and DoesEntityExist(pharmacyPed) then
        DeleteEntity(pharmacyPed)
        pharmacyPed = nil
    end
    if revivePed and DoesEntityExist(revivePed) then
        DeleteEntity(revivePed)
        revivePed = nil
    end

    local coords = Config.Locations.bossComputer or vec3(306.32, -571.55, 43.40)
    local oldProp = GetClosestObjectOfType(coords.x, coords.y, coords.z, 2.0, `prop_laptop_01a`, false, false, false)
    if oldProp and DoesEntityExist(oldProp) then
        SetEntityAsMissionEntity(oldProp, true, true)
        DeleteObject(oldProp)
    end
end)

local Points = {
    -- wrapped in a closure so later overrides of ToggleDuty (swipe card) apply
    { id = 'duty',   coords = Config.Locations.duty,         label = 'duty_point',      icon = 'clock',          action = function() ToggleDuty() end },
    { id = 'stash',  coords = Config.Locations.stash,        label = 'stash_point',     icon = 'box-open',       action = OpenStashMenu },
    { id = 'cloth',  coords = Config.Locations.cloakroom,    label = 'cloakroom_point', icon = 'shirt',          action = OpenCloakroom },
}

CreateThread(function()
    if not Config.UseOxTarget then return end

    local waited = 0
    while not exports.ox_target and waited < 60000 do
        Wait(500)
        waited = waited + 500
    end

    if not exports.ox_target then
        print('[ambulance-job] WARNING: ox_target is not running, hospital points are disabled.')
        return
    end

    for _, p in ipairs(Points) do
        exports.ox_target:addBoxZone({
            coords = p.coords,
            size = vec3(2.2, 2.2, 2.2),
            rotation = 0.0,
            debug = false,
            options = {
                {
                    name = 'ems_' .. p.id,
                    icon = 'fa-solid fa-' .. p.icon,
                    label = _U(p.label),
                    groups = { Config.JobName },
                    distance = 3.0,
                    onSelect = function() p.action() end,
                }
            }
        })
    end

    exports.ox_target:addSphereZone({
        coords = Config.Locations.bossComputer or vec3(306.32, -571.55, 43.40),
        radius = 2.0,
        debug = false,
        options = {
            {
                name = 'ems_boss_computer',
                icon = 'fa-solid fa-laptop-medical',
                label = _U('boss_point') or 'Management Computer',
                distance = 3.0,
                onSelect = function()
                    OpenBossMenu()
                end,
            }
        }
    })
end)

if Config.Debug then
    RegisterCommand('emspos', function()
        local c = GetEntityCoords(cache.ped)
        local h = GetEntityHeading(cache.ped)
        local msg = ('vec3(%.2f, %.2f, %.2f) | heading: %.2f'):format(c.x, c.y, c.z, h)
        lib.setClipboard(msg)
        ESX.ShowNotification(msg .. ' (copied)')
        print('[ambulance-job] ' .. msg)
    end, false)
end

local DutyBlipList = {}
local DutyBlipHandles = {}

local function DutyBlipDebug(message)
    if Config.DutyBlip and Config.DutyBlip.debug then
        print(message)
    end
end

local function GetDutyBlipLabel(info)
    local name = tostring((info and info.name) or 'EMS')
    local rank = tostring((info and info.rank) or 'EMS')
    return ('%s | %s'):format(name, rank)
end

local function SetDutyBlipName(blip, info)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(GetDutyBlipLabel(info))
    EndTextCommandSetBlipName(blip)
end

local function CreateDutyBlip(info, coords)
    -- Always use coordinate blips for EMS GPS. Entity/player blips can be hidden
    -- by GTA's own player blip behavior, especially for yourself or far players.
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)

    SetBlipSprite(blip, (Config.DutyBlip and Config.DutyBlip.sprite) or 1) -- pure circle/dot
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, (Config.DutyBlip and Config.DutyBlip.scale) or 0.85)
    SetBlipAsShortRange(blip, false)
    SetBlipCategory(blip, 7)
    SetBlipPriority(blip, 10)
    SetBlipHighDetail(blip, true)
    SetBlipAlpha(blip, 255)
    ShowHeadingIndicatorOnBlip(blip, false) -- keep it fully round, no arrow/heading
    SetBlipColour(blip, (Config.DutyBlip and Config.DutyBlip.colour) or 1) -- set colour after sprite so it stays red
    SetBlipSecondaryColour(blip, 255, 0, 0)
    SetDutyBlipName(blip, info)
    DutyBlipDebug(('[ambulance-job] Duty GPS blip created for %s (%s)'):format(info.name, info.rank))
    return blip
end

function ClearAllDutyBlips()
    for src, blip in pairs(DutyBlipHandles) do
        if blip and DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
        DutyBlipHandles[src] = nil
    end
    for k in pairs(DutyBlipList) do
        DutyBlipList[k] = nil
    end
end

RegisterNetEvent('ambulance:client:dutyBlipsUpdate', function(list)
    if not IsEMS() or not IsOnDuty() then
        if next(DutyBlipHandles) or next(DutyBlipList) then
            ClearAllDutyBlips()
        end
        return
    end

    local fresh = {}
    for _, entry in ipairs(list or {}) do
        local s = tonumber(entry.src)
        if s then
            fresh[s] = {
                name = tostring(entry.name or ('Player #' .. s)),
                rank = tostring(entry.rank or 'EMS'),
                coords = entry.coords and vec3(tonumber(entry.coords.x) or 0.0, tonumber(entry.coords.y) or 0.0, tonumber(entry.coords.z) or 0.0) or nil,
            }
        end
    end
    DutyBlipList = fresh
    DutyBlipDebug(('[ambulance-job] Duty GPS blips update: %s EMS member(s) on duty'):format(#(list or {})))
end)

CreateThread(function()
    TriggerServerEvent('ambulance:server:requestDutyBlips')
    while true do
        Wait(500)
        local cfg = Config.DutyBlip
        if not cfg or not cfg.enabled then
            if next(DutyBlipHandles) then
                ClearAllDutyBlips()
            end
            break
        end

        if not IsEMS() or not IsOnDuty() then
            if next(DutyBlipHandles) or next(DutyBlipList) then
                ClearAllDutyBlips()
            end
        else
            local myPed = (cache and cache.ped) or PlayerPedId()
            local myCoords = GetEntityCoords(myPed)
            local maxDist = tonumber(cfg.maxDistance)
            local showSelf = cfg.showSelf == true
            local myServerId = GetPlayerServerId(PlayerId())
            local seen = {}

            for src, info in pairs(DutyBlipList) do
                if showSelf or src ~= myServerId then
                    seen[src] = true
                    local player = GetPlayerFromServerId(src)
                    local ped = player ~= -1 and GetPlayerPed(player) or 0
                    local c = nil
                    local isVisible = false

                    if ped and ped ~= 0 and DoesEntityExist(ped) then
                        c = GetEntityCoords(ped)
                    elseif info.coords then
                        c = info.coords
                    end

                    if c and (not maxDist or maxDist <= 0 or #(c - myCoords) <= maxDist) then
                        isVisible = true
                        local blip = DutyBlipHandles[src]
                        if blip and DoesBlipExist(blip) then
                            SetBlipCoords(blip, c.x, c.y, c.z)
                            SetBlipSprite(blip, cfg.sprite or 1)
                            SetBlipScale(blip, cfg.scale or 0.85)
                            SetBlipAlpha(blip, 255)
                            ShowHeadingIndicatorOnBlip(blip, false)
                            SetBlipColour(blip, cfg.colour or 1)
                            SetBlipSecondaryColour(blip, 255, 0, 0)
                            SetDutyBlipName(blip, info)
                        else
                            DutyBlipHandles[src] = CreateDutyBlip(info, c)
                        end
                    end

                    if not isVisible and DutyBlipHandles[src] then
                        if DoesBlipExist(DutyBlipHandles[src]) then
                            RemoveBlip(DutyBlipHandles[src])
                            DutyBlipDebug(('[ambulance-job] Duty GPS blip removed for player %s (too far / off duty)'):format(src))
                        end
                        DutyBlipHandles[src] = nil
                    end
                end
            end

            for src, blip in pairs(DutyBlipHandles) do
                if not seen[src] then
                    if blip and DoesBlipExist(blip) then
                        RemoveBlip(blip)
                    end
                    DutyBlipHandles[src] = nil
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, blip in pairs(DutyBlipHandles) do
        if blip and DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
end)
