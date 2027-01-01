
DeathData = {
    state = 'NONE',
    timer = 0,
    maxTimer = 0,
    distressCooldown = 0,
    killer = nil,
}

IsDead = false
local ActiveBlips = {}

local function LoadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 4000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(50)
    end
    return HasAnimDictLoaded(dict)
end

local function ClearDeathScreenShaders()
    ClearTimecycleModifier()
    pcall(function() ClearExtraTimecycleModifier() end)
    AnimpostfxStopAll()
    StopScreenEffect('DeathFailOut')
    StopScreenEffect('DeathFailNeutralIn')
    SetTimecycleModifier('default')
    if IsScreenFadedOut() or IsScreenFadingOut() then
        DoScreenFadeIn(0)
    end
end

local function RespawnAtHospital()
    DoScreenFadeOut(800)
    Wait(900)

    local pts = Config.Death.respawnPoints
    local pt = (pts and #pts > 0) and pts[math.random(#pts)]
        or Config.Death.respawnPoint or vec4(298.63, -584.53, 43.26, 73.0)
    print(('[ambulance-job] New Life: spawning player at random point %.2f / %.2f / %.2f'):format(pt.x, pt.y, pt.z))
    NetworkResurrectLocalPlayer(pt.x, pt.y, pt.z, pt.w, true, false)

    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, pt.x, pt.y, pt.z, false, false, false)
    SetEntityHeading(ped, pt.w)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 0)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedLastWeaponDamage(ped)

    ClearDeathScreenShaders()
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true)
    SetEntityInvincible(ped, false)
    SetEntityCanBeDamaged(ped, true)
    SetEntityProofs(ped, false, false, false, false, false, false, false, false)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanPlayAmbientBaseAnims(ped, true)
    ClearPedTasksImmediately(ped)

    DeathData.state = 'NONE'
    DeathData.timer = 0
    DeathData.maxTimer = 0
    DeathData.killer = nil
    IsDead = false

    SendNUIMessage({ action = 'closeDeathScreen' })

    TriggerServerEvent('ambulance:server:onHospitalRespawn')

    Wait(500)
    DoScreenFadeIn(1000)

    ESX.ShowNotification(_U('respawned_msg'))

    if Config.Death.clearInventoryOnRespawn then
        Wait(1000)
        ESX.ShowNotification(_U('inventory_cleared'))
    end

    Wait(500)
    for _, key in ipairs({ 'hunger', 'thirst', 'water', 'food', 'hydration' }) do
        pcall(function()
            Player(cache.playerId).state:set(key, 100, true)
        end)
    end
    print('[ambulance-job] New Life: hunger & hydration refilled to full')
end

local function RevivePlayerCore()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)

    ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)
    SetEntityHeading(ped, heading)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 0)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedLastWeaponDamage(ped)
    ResetPedMovementClipset(ped, 0.0)

    ClearPedTasksImmediately(ped)
    SetPedToRagdoll(ped, 0, 0, 0, false, false, false)
    SetPedCanRagdoll(ped, true)

    ClearDeathScreenShaders()
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true)
    SetEntityInvincible(ped, false)
    SetEntityCanBeDamaged(ped, true)
    SetEntityProofs(ped, false, false, false, false, false, false, false, false)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanPlayAmbientBaseAnims(ped, true)

    DeathData.state = 'NONE'
    DeathData.timer = 0
    DeathData.maxTimer = 0
    DeathData.killer = nil
    DeathData.settled = false
    DeathData.downedMoving = false
    DeathData.downedMoveStop = nil
    IsDead = false

    SetPedMoveRateOverride(ped, 0.0)

    SendNUIMessage({ action = 'closeDeathScreen' })

    TriggerServerEvent('ambulance:server:setDeathState', 'NONE')

    local getupDict = 'get_up@directional@movement@unarmed@standard'
    local getupAnim = 'getup_l'
    if LoadAnimDict(getupDict) then
        TaskPlayAnim(ped, getupDict, getupAnim, 8.0, -8.0, 2200, 0, 0, false, false, false)
        Wait(2200)
    end

    ped = PlayerPedId()
    ClearPedTasks(ped)
    ResetPedMovementClipset(ped, 0.0)
end

function DoRevive()
    RevivePlayerCore()
end

RegisterNetEvent('ambulance:client:reviveNatural', function(doctorName)
    RevivePlayerCore()
    ESX.ShowNotification(string.format(_U('target_revived_p'), doctorName or 'Paramedic'))
end)

RegisterNetEvent('ambulance:client:healedByDoctor', function(doctorName)
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ESX.ShowNotification(string.format(_U('target_healed_p'), doctorName or 'Paramedic'))
end)

local function EnterFinishedState(reason, killerName)
    if DeathData.state == 'FINISHED' then return end

    DeathData.state = 'FINISHED'
    DeathData.timer = Config.Death.respawnTimer or 600
    DeathData.maxTimer = DeathData.timer
    DeathData.killer = killerName
    DeathData.settled = false
    IsDead = true

    TriggerServerEvent('ambulance:server:setDeathState', 'FINISHED')

    local ped = PlayerPedId()

    if IsEntityDead(ped) then
        local coords = GetEntityCoords(ped)
        local heading = GetEntityHeading(ped)
        NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)
        ped = PlayerPedId()
    end

    SetEntityHealth(ped, 150)
    SetEntityInvincible(ped, true)
    SetEntityProofs(ped, true, true, true, true, true, true, true, true)
    SetPedCanRagdoll(ped, true)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedMoveRateOverride(ped, 0.0)

    ClearDeathScreenShaders()

    SetTimecycleModifier('hud_def_blur')
    SetTimecycleModifierStrength(0.65)

    PlaySoundFrontend(-1, 'Bed', 'WastedSounds', true)

    SendNUIMessage({
        action = 'updateDeathScreen',
        state = 'FINISHED',
        timer = DeathData.timer,
        maxTimer = DeathData.maxTimer,
        killer = killerName,
        reason = reason or 'bleedout',
        locale = Config.Locale or 'en'
    })

    SetPedToRagdoll(ped, 2500, 2500, 0, false, false, false)
    ResetPedRagdollTimer(ped)

    CreateThread(function()
        while DeathData.state == 'FINISHED' do
            Wait(1000)
            if DeathData.state ~= 'FINISHED' then break end

            if DeathData.timer > 0 then
                DeathData.timer = DeathData.timer - 1
                SendNUIMessage({
                    action = 'tickDeathScreen',
                    timer = DeathData.timer,
                    maxTimer = DeathData.maxTimer
                })
            else

                RespawnAtHospital()
                break
            end
        end
    end)
end

CreateThread(function()
    while true do
        if DeathData.state == 'FINISHED' then
            Wait(0)
            local currentPed = PlayerPedId()

            SetPedToRagdoll(currentPed, 1000, 1000, 0, false, false, false)
            ResetPedRagdollTimer(currentPed)

            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)

            if IsScreenFadedOut() or IsScreenFadingOut() then
                DoScreenFadeIn(0)
            end
        else
            Wait(250)
        end
    end
end)

local function EnterDownedState()
    if DeathData.state ~= 'NONE' then return end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)

    ped = PlayerPedId()
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 0)
    SetEntityInvincible(ped, false)
    SetEntityCanBeDamaged(ped, true)

    SetEntityProofs(ped, false, false, false, true, false, false, false, false)
    ClearPedBloodDamage(ped)
    ClearPedTasksImmediately(ped)
    ClearEntityLastDamageEntity(ped)

    SetPedToRagdoll(ped, 2000, 2000, 0, false, false, false)

    ClearDeathScreenShaders()

    CreateThread(function()
        local endT = GetGameTimer() + 3000
        while GetGameTimer() < endT do
            if IsScreenFadedOut() or IsScreenFadingOut() then
                DoScreenFadeIn(0)
            end
            Wait(50)
        end
    end)

    DeathData.state = 'DOWNED'
    DeathData.downedTime = GetGameTimer()
    DeathData.timer = Config.Death.downedTimer or 300
    DeathData.maxTimer = DeathData.timer
    DeathData.killer = nil
    DeathData.settled = false
    DeathData.downedHealth = 200
    DeathData.downedMoving = false
    DeathData.downedMoveStop = nil
    IsDead = true

    -- Do not allow movement while downed. If GTA receives forward/sprint input here,
    -- it briefly blends into a standing/get-up step before the script forces the ped down again.
    SetPedMoveRateOverride(ped, 0.0)

    TriggerServerEvent('ambulance:server:setDeathState', 'DOWNED')

    SendNUIMessage({
        action = 'openDeathScreen',
        state = 'DOWNED',
        timer = DeathData.timer,
        maxTimer = DeathData.maxTimer,
        locale = Config.Locale or 'en'
    })

    CreateThread(function()
        local timeout = GetGameTimer() + 6000
        local animDict = 'combat@damage@writhe'
        local animClip = 'writhe_loop'
        LoadAnimDict(animDict)

        Wait(500)
        while DeathData.state == 'DOWNED' and GetGameTimer() < timeout do
            local currentPed = PlayerPedId()
            local speed = GetEntitySpeed(currentPed)

            if speed < 0.15 and not IsPedInAnyVehicle(currentPed, false) then
                break
            end
            SetPedToRagdoll(currentPed, 1000, 1000, 0, false, false, false)
            ResetPedRagdollTimer(currentPed)
            Wait(120)
        end

        Wait(350)

        if DeathData.state == 'DOWNED' then
            local currentPed = PlayerPedId()

            TaskPlayAnim(currentPed, animDict, animClip, 8.0, -8.0, -1, 1, 0, false, false, false)
            DeathData.settled = true
            DeathData.downedHealth = GetEntityHealth(currentPed)
            ClearEntityLastDamageEntity(currentPed)
        end
    end)

    CreateThread(function()
        while DeathData.state == 'DOWNED' do
            Wait(1000)
            if DeathData.state ~= 'DOWNED' then break end

            if DeathData.timer > 0 then
                DeathData.timer = DeathData.timer - 1
                SendNUIMessage({
                    action = 'tickDeathScreen',
                    timer = DeathData.timer,
                    maxTimer = DeathData.maxTimer
                })
            else

                EnterFinishedState('bleedout', nil)
                break
            end
        end
    end)

    CreateThread(function()
        local animDict = 'combat@damage@writhe'
        local animClip = 'writhe_loop'
        LoadAnimDict(animDict)

        while DeathData.state == 'DOWNED' do
            Wait(0)
            local currentPed = PlayerPedId()
            local now = GetGameTimer()

            if DeathData.settled and DeathData.downedTime and (now - DeathData.downedTime) >= 1500 then
                local pCoords = GetEntityCoords(currentPed)
                local nearVeh = GetClosestVehicle(pCoords.x, pCoords.y, pCoords.z, 2.5, 0, 70)
                if nearVeh ~= 0 and DoesEntityExist(nearVeh) then
                    if IsEntityTouchingEntity(currentPed, nearVeh) then
                        local vehSpeed = GetEntitySpeed(nearVeh)

                        if vehSpeed > 2.0 then
                            local driver = GetPedInVehicleSeat(nearVeh, -1)
                            local killerName = nil
                            if driver ~= 0 and DoesEntityExist(driver) and IsPedAPlayer(driver) then
                                local plyIdx = NetworkGetPlayerIndexFromPed(driver)
                                if plyIdx and plyIdx ~= -1 then
                                    killerName = GetPlayerName(plyIdx)
                                end
                            end
                            ESX.ShowNotification(_U('finisher_veh_crush'))
                            EnterFinishedState('vehicle', killerName)
                            break
                        end
                    end
                end
            end

            if DeathData.settled and not DeathData.downedMoving then
                if not IsEntityPlayingAnim(currentPed, animDict, animClip, 3) then
                    TaskPlayAnim(currentPed, animDict, animClip, 8.0, -8.0, -1, 1, 0, false, false, false)
                end
            elseif not DeathData.settled and not DeathData.downedMoving then
                SetPedToRagdoll(currentPed, 1000, 1000, 0, false, false, false)
                ResetPedRagdollTimer(currentPed)
            end

            DisableAllControlActions(0)

            EnableControlAction(0, 1, true)
            EnableControlAction(0, 2, true)

            EnableControlAction(0, 249, true)

            EnableControlAction(0, 245, true)

            EnableControlAction(0, 200, true)

            -- Keep all movement/sprint/jump inputs disabled while downed.
            -- This prevents the one-frame stand-up/get-up animation when pressing W.
            DisableControlAction(0, 21, true) -- sprint
            DisableControlAction(0, 22, true) -- jump
            DisableControlAction(0, 30, true) -- move left/right
            DisableControlAction(0, 31, true) -- move forward/back
            DisableControlAction(0, 32, true) -- W / move up only
            DisableControlAction(0, 33, true) -- S / move down only
            DisableControlAction(0, 34, true) -- A
            DisableControlAction(0, 35, true) -- D
            DisableControlAction(0, 36, true) -- crouch/duck
            SetPedMoveRateOverride(currentPed, 0.0)
            DeathData.downedMoving = false
            DeathData.downedMoveStop = nil

            if IsScreenFadedOut() or IsScreenFadingOut() then
                DoScreenFadeIn(0)
            end

            if IsControlJustPressed(0, Config.Death.distressKey or 47) or IsDisabledControlJustPressed(0, Config.Death.distressKey or 47) then
                if DeathData.state == 'FINISHED' then
                    ESX.ShowNotification(_U('distress_cannot'))
                else
                    local now = GetGameTimer()
                    if now > DeathData.distressCooldown then
                        DeathData.distressCooldown = now + ((Config.Death.distressCooldown or 300) * 1000)
                        local myCoords = GetEntityCoords(PlayerPedId())
                        TriggerServerEvent('ambulance:server:sendDistress', {
                            x = myCoords.x,
                            y = myCoords.y,
                            z = myCoords.z
                        })
                        SendNUIMessage({ action = 'distressSent' })
                    else
                        local remain = math.ceil((DeathData.distressCooldown - now) / 1000)
                        ESX.ShowNotification(string.format(_U('distress_cooldown_m'), remain))
                        SendNUIMessage({ action = 'distressCooldown', seconds = remain })
                    end
                end
            end
        end
    end)
end

RegisterCommand('distress', function()
    if DeathData.state == 'FINISHED' then
        ESX.ShowNotification(_U('distress_cannot'))
    elseif DeathData.state == 'DOWNED' then
        local now = GetGameTimer()
        if now > DeathData.distressCooldown then
            DeathData.distressCooldown = now + ((Config.Death.distressCooldown or 300) * 1000)
            local myCoords = GetEntityCoords(PlayerPedId())
            TriggerServerEvent('ambulance:server:sendDistress', {
                x = myCoords.x,
                y = myCoords.y,
                z = myCoords.z
            })
            SendNUIMessage({ action = 'distressSent' })
        else
            local remain = math.ceil((DeathData.distressCooldown - now) / 1000)
            ESX.ShowNotification(string.format(_U('distress_cooldown_m'), remain))
        end
    end
end, false)

local function IsGunWeapon(hash)
    if not hash or hash == 0 then return false end
    local grp = GetWeapontypeGroup(hash)

    if grp == 416676503 or grp == -957766203 or grp == 860032945 or grp == 970310034 or grp == 1159398588 or grp == -1212426201 or grp == -1569042529 then
        return true
    end
    return false
end

local function IsVehicleAttack(attacker, weaponHash)
    if attacker and DoesEntityExist(attacker) and IsEntityAVehicle(attacker) then
        return true
    end
    if weaponHash == 133987706 or weaponHash == -1553120962 then
        return true
    end
    return false
end

local function IsOtherEntityAttacker(attacker, myPed)
    if attacker and attacker ~= 0 and attacker ~= myPed and DoesEntityExist(attacker) then
        if IsPedAPlayer(attacker) or IsEntityAPed(attacker) then
            return true
        end
        if IsEntityAVehicle(attacker) then
            return true
        end
    end
    return false
end

AddEventHandler('gameEventTriggered', function(event, data)
    if event == 'CEventNetworkEntityDamage' then
        local victim = data[1]
        local attacker = data[2]
        local isFatal = data[4] == 1
        local weaponHash = data[5] or data[7] or 0
        local isHeadShot = data[9] == 1
        local myPed = cache.ped or PlayerPedId()

        if victim == myPed then

            if DeathData.state == 'NONE' then
                if isFatal or IsEntityDead(myPed) or GetEntityHealth(myPed) <= 100 then
                    EnterDownedState()
                end

            elseif DeathData.state == 'DOWNED' then
                local now = GetGameTimer()

                if DeathData.downedTime and (now - DeathData.downedTime) >= 1500 and DeathData.settled then
                    local isGun = IsGunWeapon(weaponHash)
                    local isVeh = IsVehicleAttack(attacker, weaponHash)
                    local isOtherAttacker = IsOtherEntityAttacker(attacker, myPed)

                    if isGun or isVeh or isOtherAttacker then
                        local killerName = nil
                        if isOtherAttacker then
                            local plyPed = (attacker and IsEntityAVehicle(attacker)) and GetPedInVehicleSeat(attacker, -1) or attacker
                            if plyPed and DoesEntityExist(plyPed) and IsPedAPlayer(plyPed) then
                                local plyIdx = NetworkGetPlayerIndexFromPed(plyPed)
                                if plyIdx and plyIdx ~= -1 then
                                    killerName = GetPlayerName(plyIdx)
                                end
                            end
                        end

                        local retVal, lastDamagedBone = GetPedLastDamageBone(myPed)
                        local isHead = isHeadShot or (retVal and (lastDamagedBone == 31086 or lastDamagedBone == 12844 or lastDamagedBone == 39317 or lastDamagedBone == 35731))

                        if isHead then
                            ESX.ShowNotification(_U('finisher_shot_head'))
                            EnterFinishedState('headshot', killerName)
                        elseif isVeh then
                            ESX.ShowNotification(_U('finisher_veh_crush'))
                            EnterFinishedState('vehicle', killerName)
                        else
                            ESX.ShowNotification(_U('finisher_shot_body'))
                            EnterFinishedState('gunshot', killerName)
                        end
                    end
                end
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(150)
        if DeathData.state == 'NONE' then
            local ped = PlayerPedId()
            if IsEntityDead(ped) or GetEntityHealth(ped) <= 100 then
                EnterDownedState()
            end
        else
            Wait(500)
        end
    end
end)

local function PerformFinisher(targetPed)
    if not Config.Death.allowFinisher then return end

    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(targetPed))
    if not targetSrc or targetSrc <= 0 then
        ESX.ShowNotification(_U('finisher_no_ped'))
        return
    end

    if not Player(targetSrc).state.isDowned then
        ESX.ShowNotification(_U('finisher_no_ped'))
        return
    end

    local ped = cache.ped or PlayerPedId()
    local weapon = GetSelectedPedWeapon(ped)

    if Config.Death.finisherWeaponsOnly and weapon == `WEAPON_UNARMED` then
        ESX.ShowNotification(_U('finisher_weapon'))
        return
    end

    TaskTurnPedToFaceEntity(ped, targetPed, 800)
    Wait(500)

    local isGun = (weapon ~= `WEAPON_UNARMED` and (GetWeapontypeGroup(weapon) ~= -728555052 and weapon ~= `WEAPON_UNARMED`))
    local success = false

    if isGun then
        TaskAimGunAtEntity(ped, targetPed, Config.Death.finisherTime or 3000, false)
        success = lib.progressBar({
            duration = Config.Death.finisherTime or 3000,
            label = _U('finisher_prog'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, move = true, combat = true }
        })
        ClearPedTasks(ped)
        if success then
            PlaySoundFromEntity(-1, 'Pistol_Fire', ped, 'DLC_HEISTS_GENERAL_FRONTEND_SOUNDS', false, 0)
        end
    else
        local animCfg = (weapon == `WEAPON_UNARMED`) and Config.Death.anims.stomp or Config.Death.anims.knife
        LoadAnimDict(animCfg.dict)
        success = lib.progressBar({
            duration = Config.Death.finisherTime or 3000,
            label = _U('finisher_prog'),
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, move = true, combat = true },
            anim = {
                dict = animCfg.dict,
                clip = animCfg.anim,
                flag = 1
            }
        })
        ClearPedTasks(ped)
    end

    if success then
        TriggerServerEvent('ambulance:server:finishPlayer', targetSrc)
        ESX.ShowNotification(string.format(_U('finisher_success'), targetSrc))
    else
        ESX.ShowNotification(_U('finisher_cancel'))
    end
end

RegisterCommand(Config.Death.finisherCommand or 'finish', function()
    local ped = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(ped)
    local maxDist = Config.Death.finisherDistance or 2.5
    local closestPed, closestDist = 0, maxDist + 1

    local players = GetActivePlayers()
    for _, ply in ipairs(players) do
        local targetPed = GetPlayerPed(ply)
        if targetPed ~= ped then
            local dist = #(coords - GetEntityCoords(targetPed))
            if dist < closestDist then
                closestDist = dist
                closestPed = targetPed
            end
        end
    end

    if closestPed ~= 0 and closestDist <= maxDist then
        PerformFinisher(closestPed)
    else
        ESX.ShowNotification(_U('finisher_no_ped'))
    end
end, false)

RegisterNetEvent('ambulance:client:onFinished', function(attackerName)
    ESX.ShowNotification(_U('finisher_target'))
    EnterFinishedState('executed', attackerName)
end)

RegisterNetEvent('ambulance:client:distressAlert', function(data)
    local isEms = (type(IsEMS) == 'function' and IsEMS())
    if not isEms then
        local job = (PlayerData and PlayerData.job) or (ESX and ESX.PlayerData and ESX.PlayerData.job)
        isEms = (job ~= nil and job.name == (Config.JobName or 'ambulance'))
    end
    if not isEms then return end

    PlaySoundFrontend(-1, 'Event_Message_Purple', 'GTAO_FM_Events_Soundset', true)
    ESX.ShowNotification(string.format(_U('ems_distress_call'), data.targetName or 'Citizen', data.targetSrc or 0))
end)

RegisterNetEvent('ambulance:client:createDistressBlip', function(targetSrc, coords, targetName)
    if ActiveBlips[targetSrc] then
        RemoveBlip(ActiveBlips[targetSrc])
    end

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 153)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 1.1)
    SetBlipFlashes(blip, true)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('EMS: ' .. (targetName or 'Distress Call'))
    EndTextCommandSetBlipName(blip)

    ActiveBlips[targetSrc] = blip
    SetNewWaypoint(coords.x, coords.y)
end)

RegisterNetEvent('ambulance:client:removeDistressBlip', function(targetSrc)
    if ActiveBlips[targetSrc] then
        RemoveBlip(ActiveBlips[targetSrc])
        ActiveBlips[targetSrc] = nil
    end
end)

function OpenEMSJobMenu()
    local isEms = false
    if type(IsEMS) == 'function' then
        isEms = IsEMS()
    end
    if not isEms then
        local job = (PlayerData and PlayerData.job) or (ESX and ESX.PlayerData and ESX.PlayerData.job)
        isEms = (job ~= nil and job.name == (Config.JobName or 'ambulance'))
    end

    if not isEms then
        return
    end

    TriggerServerEvent('ambulance:server:getDispatchCalls')
end

RegisterNetEvent('ambulance:client:openDispatchUI', function(calls, myServerId)
    local myPed = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(myPed)
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openDispatch',
        calls = calls or {},
        myCoords = { x = coords.x, y = coords.y, z = coords.z },
        myServerId = myServerId or GetPlayerServerId(PlayerId()),
        locale = Config.Locale or 'en'
    })
end)

RegisterNetEvent('ambulance:client:updateDispatchCalls', function(calls)
    local myPed = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(myPed)
    SendNUIMessage({
        action = 'updateDispatchList',
        calls = calls or {},
        myCoords = { x = coords.x, y = coords.y, z = coords.z },
        myServerId = GetPlayerServerId(PlayerId()),
        locale = Config.Locale or 'en'
    })
end)

RegisterNUICallback('closeDispatch', function(_, cb)
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

RegisterNUICallback('acceptDistressCall', function(data, cb)
    local targetSrc = tonumber(data and data.src)
    if targetSrc then
        TriggerServerEvent('ambulance:server:acceptDistressCall', targetSrc)
    end
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

RegisterNUICallback('cancelDistressCall', function(data, cb)
    local targetSrc = tonumber(data and data.src)
    if targetSrc then
        TriggerServerEvent('ambulance:server:cancelDistressCall', targetSrc)
    end
    cb({ ok = true })
end)

RegisterNUICallback('clearDispatchGps', function(_, cb)
    ClearGpsPlayerWaypoint()
    for src, blip in pairs(ActiveBlips) do
        RemoveBlip(blip)
        ActiveBlips[src] = nil
    end
    ESX.ShowNotification(_U('f6_cleared_route'))
    SetNuiFocus(false, false)
    cb({ ok = true })
end)

RegisterNUICallback('refreshDispatch', function(_, cb)
    TriggerServerEvent('ambulance:server:getDispatchCalls')
    cb({ ok = true })
end)

-- NOTE: the F6 key mapping + /emsmenu + /f6 commands are registered once in
-- client/jobmenu.lua (the PLT-style menu). Registering them here as well made a
-- single F6 press open and instantly close the panel, so they were removed.

CreateThread(function()
    if Config.UseOxTarget and exports.ox_target then
        exports.ox_target:addGlobalPlayer({

            {
                name = 'ems_target_revive',
                icon = 'fas fa-heart-pulse',
                label = _U('target_revive'),
                distance = 2.5,
                canInteract = function(entity)
                    if not IsEMS() then return false end
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(entity))
                    if targetSrc and targetSrc > 0 then
                        local st = Player(targetSrc).state
                        return st.isDowned == true or st.isFinished == true or st.isDead == true
                    end
                    return false
                end,
                onSelect = function(data)
                    local targetPed = data.entity
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(targetPed))
                    if not targetSrc or targetSrc <= 0 then return end

                    local requiredItem = (Config.Death.items and Config.Death.items.revive) or 'medikit'
                    local count = exports.ox_inventory:GetItemCount(requiredItem)
                    if count < 1 then
                        ESX.ShowNotification(string.format(_U('target_need_item'), requiredItem))
                        return
                    end

                    TaskTurnPedToFaceEntity(cache.ped, targetPed, 800)
                    Wait(400)

                    local animCfg = Config.Death.anims.cpr_doctor
                    LoadAnimDict(animCfg.dict)
                    TaskPlayAnim(cache.ped, animCfg.dict, animCfg.anim, 8.0, -8.0, -1, 1, 0, false, false, false)

                    local success = lib.progressBar({
                        duration = 6000,
                        label = _U('target_reviving'),
                        useWhileDead = false,
                        canCancel = true,
                        disable = { car = true, move = true, combat = true }
                    })

                    ClearPedTasks(cache.ped)

                    if success then
                        TriggerServerEvent('ambulance:server:revivePatient', targetSrc)
                    end
                end,
            },

            {
                name = 'ems_target_heal',
                icon = 'fas fa-bandage',
                label = _U('target_heal'),
                distance = 2.0,
                canInteract = function(entity)
                    if not IsEMS() then return false end
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(entity))
                    if targetSrc and targetSrc > 0 then
                        local st = Player(targetSrc).state
                        if st.isDowned or st.isFinished or st.isDead then return false end
                        return GetEntityHealth(entity) < GetEntityMaxHealth(entity)
                    end
                    return false
                end,
                onSelect = function(data)
                    local targetPed = data.entity
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(targetPed))
                    if not targetSrc or targetSrc <= 0 then return end

                    local requiredItem = (Config.Death.items and Config.Death.items.heal) or 'bandage'
                    local count = exports.ox_inventory:GetItemCount(requiredItem)
                    if count < 1 then
                        ESX.ShowNotification(string.format(_U('target_need_item'), requiredItem))
                        return
                    end

                    TaskTurnPedToFaceEntity(cache.ped, targetPed, 800)
                    Wait(400)

                    local success = lib.progressBar({
                        duration = 3500,
                        label = _U('target_healing'),
                        useWhileDead = false,
                        canCancel = true,
                        disable = { car = true, move = true, combat = true },
                        anim = {
                            dict = 'amb@medic@standing@tendtodead@idle_a',
                            clip = 'idle_a',
                            flag = 1
                        }
                    })

                    ClearPedTasks(cache.ped)

                    if success then
                        TriggerServerEvent('ambulance:server:healPatient', targetSrc)
                    end
                end,
            },

            {
                name = 'ems_target_check',
                icon = 'fas fa-stethoscope',
                label = _U('target_check'),
                distance = 2.0,
                canInteract = function()
                    return IsEMS()
                end,
                onSelect = function(data)
                    local targetPed = data.entity
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(targetPed))
                    if not targetSrc or targetSrc <= 0 then return end

                    local st = Player(targetSrc).state
                    local health = GetEntityHealth(targetPed)
                    local maxHealth = GetEntityMaxHealth(targetPed)
                    local pct = math.floor((health / maxHealth) * 100)
                    local pulse = (st.isFinished or health <= 0) and 0 or (st.isDowned and 42 or 76)
                    local status = st.isFinished and 'CRITICAL / DEAD' or (st.isDowned and 'INCAPACITATED' or 'STABLE')

                    ESX.ShowNotification(string.format(_U('pulse_info'), pulse, pct, status))
                end,
            },

            {
                name = 'ambulance_finish',
                icon = 'fas fa-skull',
                label = _U('finisher_label'),
                distance = Config.Death.finisherDistance or 2.5,
                canInteract = function(entity)
                    if not Config.Death.allowFinisher then return false end
                    local targetSrc = GetPlayerServerId(NetworkGetEntityOwner(entity))
                    if targetSrc and targetSrc > 0 then
                        return Player(targetSrc).state.isDowned == true
                    end
                    return false
                end,
                onSelect = function(data)
                    PerformFinisher(data.entity)
                end,
            }
        })
    end
end)

local sleepAnims = {
    { idle = 'amb@world_human_bum_slumped@male@laying_on_back@idle_a',      base = 'amb@world_human_bum_slumped@male@laying_on_back@base' },
    { idle = 'amb@world_human_bum_slumped@male@laying_on_left_side@idle_a',  base = 'amb@world_human_bum_slumped@male@laying_on_left_side@base' },
    { idle = 'amb@world_human_bum_slumped@male@laying_on_right_side@idle_a', base = 'amb@world_human_bum_slumped@male@laying_on_right_side@base' },
}

local function StartHospitalSleep()
    if DeathData.state ~= 'DOWNED' then return end
    local cfg = Config.ReviveNpc or {}
    local pts = cfg.sleepPoints
    local pt = (pts and #pts > 0) and pts[math.random(#pts)] or nil

    DeathData.state = 'SLEEPING'
    DeathData.timer = 0
    DeathData.maxTimer = 0
    DeathData.killer = nil
    DeathData.settled = false
    DeathData.downedMoving = false
    DeathData.downedMoveStop = nil
    IsDead = true

    local ped = PlayerPedId()
    SetPedMoveRateOverride(ped, 0.0)

    DoScreenFadeOut(500)
    Wait(600)

    if pt then
        SetEntityCoordsNoOffset(ped, pt.x, pt.y, pt.z, false, false, false)
        SetEntityHeading(ped, pt.w)
    end

    ClearPedTasksImmediately(ped)
    SetPedArmour(ped, 0)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedLastWeaponDamage(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetEntityInvincible(ped, true)
    SetEntityProofs(ped, true, true, true, true, true, true, true, true)
    SetPedCanRagdoll(ped, false)
    ClearDeathScreenShaders()
    SetTimecycleModifier('default')
    SetTimecycleModifierStrength(0.0)
    FreezeEntityPosition(ped, false)

    TriggerServerEvent('ambulance:server:setDeathState', 'NONE')
    SendNUIMessage({ action = 'closeDeathScreen' })

    DoScreenFadeIn(1000)

    print(('[ambulance-job] Hospital Revive: player sleeping at %.2f / %.2f / %.2f for %ss'):format(
        (pt and pt.x or 0), (pt and pt.y or 0), (pt and pt.z or 0), (cfg.sleepTime or 15)))
    if pt then
        print(('[ambulance-job] Hospital Revive: sleep point selected x=%.2f y=%.2f z=%.2f heading=%.2f')
            :format(pt.x, pt.y, pt.z, pt.w or 0))
    end

    local anim = sleepAnims[math.random(#sleepAnims)]
    local hasSleep = LoadAnimDict(anim.idle)
    local baseLoaded = hasSleep and LoadAnimDict(anim.base) or false
    if not hasSleep then
        print('[ambulance-job] Hospital Revive: sleep animation dict failed to load, using ragdoll fallback')
    end

    local sleepMs = (cfg.sleepTime or 15) * 1000
    local endT = GetGameTimer() + sleepMs
    local lyingDown = false

    while DeathData.state == 'SLEEPING' do
        Wait(100)
        if GetGameTimer() >= endT then break end
        local p = PlayerPedId()
        if not DoesEntityExist(p) then break end

        if baseLoaded and not lyingDown then
            TaskPlayAnim(p, anim.base, 'base', 8.0, -8.0, 2400, 0, 0, false, false, false)
            Wait(2400)
            lyingDown = true
        elseif hasSleep and lyingDown then
            if not IsEntityPlayingAnim(p, anim.idle, 'idle_a', 3) then
                TaskPlayAnim(p, anim.idle, 'idle_a', 8.0, -8.0, -1, 1, 0, false, false, false)
            end
        elseif not hasSleep then

            SetPedToRagdoll(p, 1000, 1000, 0, false, false, false)
        end

        DisableAllControlActions(0)
        EnableControlAction(0, 1, true)
        EnableControlAction(0, 2, true)
        EnableControlAction(0, 200, true)
    end

    if HasAnimDictLoaded(anim.idle) then RemoveAnimDict(anim.idle) end
    if baseLoaded and HasAnimDictLoaded(anim.base) then RemoveAnimDict(anim.base) end

    if DeathData.state ~= 'SLEEPING' then return end

    local p2 = PlayerPedId()
    SetEntityInvincible(p2, false)
    SetEntityProofs(p2, false, false, false, false, false, false, false, false)
    SetPedCanRagdoll(p2, true)
    SetPedMoveRateOverride(p2, 0.0)

    print('[ambulance-job] Hospital Revive: player woke up and is fully revived')
    RevivePlayerCore()
    ESX.ShowNotification(string.format(_U('hospital_revive_wake'), (cfg.cost or 400)))
end

RegisterNetEvent('ambulance:client:startHospitalSleep', function()
    StartHospitalSleep()
end)

exports('DoRevive', DoRevive)
exports('ReviveSelf', DoRevive)
exports('IsPlayerDead', function() return DeathData.state ~= 'NONE' end)
exports('IsDowned', function() return DeathData.state == 'DOWNED' end)
exports('IsFinished', function() return DeathData.state == 'FINISHED' end)
exports('GetDeathState', function() return DeathData.state end)
exports('IsSleeping', function() return DeathData.state == 'SLEEPING' end)
