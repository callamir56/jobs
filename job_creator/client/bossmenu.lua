--Fixed By DevKarimi Team

RegisterCommand(Config.Commands.bossMenu, function()
    local pd = GetCurrentPlayerData()
    if pd and pd.job and IsClientBoss(pd.job.name) then
        OpenBossMenu(pd.job.name)
    else
        NotifyClient('You are not a boss!', 'error')
    end
end, false)
