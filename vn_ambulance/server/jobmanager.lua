--[[
    ADMIN JOB MANAGER  —  /ambulance
    ---------------------------------------------------------------
    Equivalent of plt_departments' /managedepts, but for the ESX job
    tables (jobs / job_grades) so admins can create and edit jobs
    (police, taxi, ambulance, ...) and assign players.

    Access = Config.JobManager.esxGroups (default: gamemaster) or ACE.
    Every callback re-checks the caller — the client check is only UX.
]]

local JM = Config.JobManager or {}

local function GetXPlayer(src)
    return ESX.GetPlayerFromId(src)
end

-- Works on every ESX flavour: newer builds have getGroup(), older ones only
-- expose get('group'). Returns '' when the group cannot be read at all.
local function PlayerGroup(xPlayer)
    if not xPlayer then return '' end

    if type(xPlayer.getGroup) == 'function' then
        local ok, group = pcall(xPlayer.getGroup, xPlayer)
        if ok and type(group) == 'string' then return group end
    end

    if type(xPlayer.get) == 'function' then
        local ok, group = pcall(xPlayer.get, xPlayer, 'group')
        if ok and type(group) == 'string' then return group end
    end

    if type(xPlayer.group) == 'string' then return xPlayer.group end

    return ''
end

local function AceList()
    local list = {}
    if type(JM.acePermissions) == 'table' then
        for _, ace in ipairs(JM.acePermissions) do list[#list + 1] = ace end
    end
    if type(JM.acePermission) == 'string' and JM.acePermission ~= '' then
        list[#list + 1] = JM.acePermission
    end
    return list
end

local function HasAccess(src)
    if not src or src <= 0 then return false end

    local xPlayer = GetXPlayer(src)
    if not xPlayer then return false end

    for _, ace in ipairs(AceList()) do
        if IsPlayerAceAllowed(src, ace) then return true end
    end

    local group = PlayerGroup(xPlayer)
    for _, allowed in ipairs(JM.esxGroups or {}) do
        if group == allowed then return true end
    end

    if JM.debug then
        print(('[vn_ambulance] /%s denied for "%s" — group="%s", allowed groups: %s')
            :format(tostring(JM.command or 'ambulance'), tostring(GetPlayerName(src) or src),
                    group, table.concat(JM.esxGroups or {}, ', ')))
    end

    return false
end

local function IsProtected(jobName)
    for _, name in ipairs(JM.protectedJobs or { 'unemployed' }) do
        if name == jobName then return true end
    end
    return false
end

local function IsAmbulanceJobName(name)
    if type(name) ~= 'string' then return false end
    if IsEMSJobName then return IsEMSJobName(name) == true end
    if name == Config.JobName then return true end
    for _, jobName in ipairs(Config.JobNames or {}) do
        if name == jobName then return true end
    end
    return false
end

-- When ambulanceOnly is on, the panel (and every callback behind it) may
-- only touch the ambulance/EMS jobs. Other jobs stay invisible here.
local function IsJobAllowedInPanel(jobName)
    if not JM.ambulanceOnly then return true end
    return IsAmbulanceJobName(jobName)
end

-- job names must be safe: lowercase letters, digits and underscores
local function SanitizeJobName(name)
    if type(name) ~= 'string' then return nil end
    name = name:lower():gsub('%s+', '_')
    if #name < 2 or #name > (JM.maxNameLength or 24) then return nil end
    if not name:match('^[a-z0-9_]+$') then return nil end
    return name
end

local function Trim(text, maxLen)
    if type(text) ~= 'string' then return nil end
    text = text:gsub('^%s*(.-)%s*$', '%1')
    if text == '' then return nil end
    if maxLen and #text > maxLen then text = text:sub(1, maxLen) end
    return text
end

local function FetchJobGrades(jobName)
    local ok, rows = pcall(function()
        return MySQL.query.await(
            'SELECT grade, name, label, salary FROM job_grades WHERE job_name = ? ORDER BY grade ASC',
            { jobName }
        )
    end)
    return (ok and rows) or {}
end

local function FetchJobs()
    local ok, rows = pcall(function()
        return MySQL.query.await('SELECT name, label FROM jobs ORDER BY name ASC', {})
    end)
    if not ok or not rows then return {} end

    local result = {}
    for _, job in ipairs(rows) do
        if IsJobAllowedInPanel(job.name) then
            job.grades = FetchJobGrades(job.name)
            job.protected = IsProtected(job.name)
            result[#result + 1] = job
        end
    end

    return result
end

---------------------------------------------------------------------------
-- Make sure the configured EMS jobs exist in the ESX `jobs` table
---------------------------------------------------------------------------
-- The manager panel reads everything from `jobs` / `job_grades`. If an
-- admin never ran sql.sql, the ambulance job would not exist yet, so
-- create the configured EMS jobs (Config.JobName + Config.JobNames) with
-- the same default ranks as sql.sql. INSERT IGNORE everywhere: labels,
-- salaries and jobs already edited in the database are never overwritten.
local function EnsureConfiguredJobs()
    local wanted, seen = {}, {}
    local function add(name, label)
        if type(name) ~= 'string' or name == '' then return end
        name = name:lower()
        if seen[name] then return end
        seen[name] = true
        wanted[#wanted + 1] = {
            name  = name,
            label = label or (name:sub(1, 1):upper() .. name:sub(2)),
        }
    end

    add(Config.JobName, 'EMS')
    for _, name in ipairs(Config.JobNames or {}) do
        add(name, name == 'ambulance' and 'EMS' or nil)
    end

    local defaultGrades = {
        { gradeName = 'recruit', label = 'Recruit',          salary = 300 },
        { gradeName = 'ems',     label = 'Paramedic',        salary = 500 },
        { gradeName = 'senior',  label = 'Senior Paramedic', salary = 700 },
        { gradeName = 'chief',   label = 'Chief',            salary = 900 },
        { gradeName = 'boss',    label = 'Boss',             salary = 1200 },
    }

    for _, job in ipairs(wanted) do
        MySQL.insert.await('INSERT IGNORE INTO jobs (name, label) VALUES (?, ?)', { job.name, job.label })
        if #FetchJobGrades(job.name) == 0 then
            for index, grade in ipairs(defaultGrades) do
                MySQL.insert.await(
                    'INSERT IGNORE INTO job_grades (job_name, grade, name, label, salary, skin_male, skin_female) VALUES (?, ?, ?, ?, ?, ?, ?)',
                    { job.name, index - 1, grade.gradeName, grade.label, grade.salary, '{}', '{}' }
                )
            end
            print(('[vn_ambulance] job manager: created missing EMS job "%s" with default ranks'):format(job.name))
        end
    end
end

CreateThread(function()
    for _ = 1, 15 do
        local ok = pcall(EnsureConfiguredJobs)
        if ok then break end
        Wait(2000)
    end
end)

---------------------------------------------------------------------------
-- Read
---------------------------------------------------------------------------
lib.callback.register('vn_ambulance:server:jmAccess', function(src)
    return HasAccess(src)
end)

-- Used by /amdebug so a denied admin sees exactly why nothing opened.
lib.callback.register('vn_ambulance:server:jmWhoAmI', function(src)
    local xPlayer = GetXPlayer(src)
    if not xPlayer then
        return { allowed = false, group = '', job = '', allowedGroups = JM.esxGroups or {}, reason = 'player not loaded' }
    end

    return {
        allowed       = HasAccess(src),
        group         = PlayerGroup(xPlayer),
        job           = (xPlayer.job and xPlayer.job.name) or '',
        grade         = tonumber(xPlayer.job and xPlayer.job.grade) or 0,
        allowedGroups = JM.esxGroups or {},
    }
end)

lib.callback.register('vn_ambulance:server:jmJobs', function(src)
    if not HasAccess(src) then return { jobs = {} } end
    return { jobs = FetchJobs(), protected = JM.protectedJobs or {}, ambulanceOnly = JM.ambulanceOnly == true }
end)

lib.callback.register('vn_ambulance:server:jmPlayers', function(src)
    if not HasAccess(src) then return {} end

    local list = {}
    for _, playerId in ipairs(ESX.GetPlayers() or {}) do
        local xPlayer = GetXPlayer(playerId)
        if xPlayer then
            list[#list + 1] = {
                id    = playerId,
                name  = (xPlayer.getName and xPlayer.getName()) or GetPlayerName(playerId),
                job   = xPlayer.job and xPlayer.job.name or 'unemployed',
                label = xPlayer.job and xPlayer.job.label or 'Unemployed',
                grade = tonumber(xPlayer.job and xPlayer.job.grade) or 0,
            }
        end
    end

    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end)

---------------------------------------------------------------------------
-- Create / edit jobs
---------------------------------------------------------------------------
lib.callback.register('vn_ambulance:server:jmCreateJob', function(src, payload)
    if not HasAccess(src) then return false, 'No permission' end
    if type(payload) ~= 'table' then return false, 'Invalid payload' end

    local name  = SanitizeJobName(payload.name)
    local label = Trim(payload.label, 60)
    if not name then return false, 'Job name must be lowercase letters/numbers/underscore (2-24)' end
    if not label then return false, 'Job label is required' end
    if not IsJobAllowedInPanel(name) then return false, 'This panel only manages the ambulance (EMS) job' end

    local grades = type(payload.grades) == 'table' and payload.grades or {}
    if #grades == 0 then
        grades = { { label = 'Employee', salary = 500 } }
    end
    if #grades > (JM.maxGrades or 12) then return false, 'Too many ranks' end

    local exists = MySQL.scalar.await('SELECT name FROM jobs WHERE name = ?', { name })
    if exists then return false, 'This job already exists' end

    MySQL.insert.await('INSERT INTO jobs (name, label) VALUES (?, ?)', { name, label })

    for index, grade in ipairs(grades) do
        local gLabel = Trim(grade.label, 60) or ('Grade ' .. (index - 1))
        local salary = math.max(0, math.min(100000, math.floor(tonumber(grade.salary) or 0)))
        MySQL.insert.await(
            'INSERT INTO job_grades (job_name, grade, name, label, salary, skin_male, skin_female) VALUES (?, ?, ?, ?, ?, ?, ?)',
            { name, index - 1, gLabel:lower():gsub('%s+', '_'), gLabel, salary, '{}', '{}' }
        )
    end

    print(('[vn_ambulance] job "%s" created by %s'):format(name, GetPlayerName(src) or src))
    return true, ('Job "%s" created with %d rank(s)'):format(label, #grades)
end)

lib.callback.register('vn_ambulance:server:jmUpdateJob', function(src, jobName, label)
    if not HasAccess(src) then return false, 'No permission' end

    jobName = SanitizeJobName(jobName)
    label   = Trim(label, 60)
    if not jobName or not label then return false, 'Invalid job or label' end
    if not IsJobAllowedInPanel(jobName) then return false, 'This panel only manages the ambulance (EMS) job' end

    local exists = MySQL.scalar.await('SELECT name FROM jobs WHERE name = ?', { jobName })
    if not exists then return false, 'Job not found' end

    MySQL.update.await('UPDATE jobs SET label = ? WHERE name = ?', { label, jobName })
    return true, 'Job label saved'
end)

lib.callback.register('vn_ambulance:server:jmDeleteJob', function(src, jobName)
    if not HasAccess(src) then return false, 'No permission' end

    jobName = SanitizeJobName(jobName)
    if not jobName then return false, 'Invalid job' end
    if not IsJobAllowedInPanel(jobName) then return false, 'This panel only manages the ambulance (EMS) job' end
    if IsProtected(jobName) then return false, 'This job is protected and cannot be deleted' end

    local busy = MySQL.scalar.await('SELECT COUNT(1) FROM users WHERE job = ?', { jobName })
    if busy and tonumber(busy) and tonumber(busy) > 0 then
        return false, ('%d player(s) still have this job — move them first'):format(tonumber(busy))
    end

    MySQL.query.await('DELETE FROM job_grades WHERE job_name = ?', { jobName })
    MySQL.query.await('DELETE FROM jobs WHERE name = ?', { jobName })

    print(('[vn_ambulance] job "%s" deleted by %s'):format(jobName, GetPlayerName(src) or src))
    return true, 'Job deleted'
end)

---------------------------------------------------------------------------
-- Grades
---------------------------------------------------------------------------
lib.callback.register('vn_ambulance:server:jmSaveGrade', function(src, jobName, grade, label, salary)
    if not HasAccess(src) then return false, 'No permission' end

    jobName = SanitizeJobName(jobName)
    grade   = tonumber(grade)
    label   = Trim(label, 60)
    salary  = math.max(0, math.min(100000, math.floor(tonumber(salary) or 0)))

    if not jobName or not grade or grade < 0 or not label then return false, 'Invalid rank data' end
    if not IsJobAllowedInPanel(jobName) then return false, 'This panel only manages the ambulance (EMS) job' end

    local rows = FetchJobGrades(jobName)
    local found, maxGrade = false, -1
    for _, row in ipairs(rows) do
        local g = tonumber(row.grade) or 0
        if g == grade then found = true end
        if g > maxGrade then maxGrade = g end
    end

    if found then
        MySQL.update.await(
            'UPDATE job_grades SET label = ?, salary = ? WHERE job_name = ? AND grade = ?',
            { label, salary, jobName, grade }
        )
        return true, 'Rank updated'
    end

    if #rows >= (JM.maxGrades or 12) then return false, 'Maximum number of ranks reached' end
    if grade ~= maxGrade + 1 then
        return false, ('New ranks must be added one after another (next free grade: %d)'):format(maxGrade + 1)
    end

    MySQL.insert.await(
        'INSERT INTO job_grades (job_name, grade, name, label, salary, skin_male, skin_female) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { jobName, grade, label:lower():gsub('%s+', '_'), label, salary, '{}', '{}' }
    )
    return true, 'Rank added'
end)

lib.callback.register('vn_ambulance:server:jmDeleteGrade', function(src, jobName, grade)
    if not HasAccess(src) then return false, 'No permission' end

    jobName = SanitizeJobName(jobName)
    grade   = tonumber(grade)
    if not jobName or not grade then return false, 'Invalid data' end
    if not IsJobAllowedInPanel(jobName) then return false, 'This panel only manages the ambulance (EMS) job' end
    if grade <= 0 then return false, 'Grade 0 cannot be deleted' end

    local inUse = MySQL.scalar.await(
        'SELECT COUNT(1) FROM users WHERE job = ? AND job_grade = ?', { jobName, grade }
    )
    if inUse and tonumber(inUse) and tonumber(inUse) > 0 then
        return false, 'A player still holds this rank'
    end

    MySQL.query.await('DELETE FROM job_grades WHERE job_name = ? AND grade = ?', { jobName, grade })
    return true, 'Rank deleted'
end)

---------------------------------------------------------------------------
-- Assign a job to a player
---------------------------------------------------------------------------
lib.callback.register('vn_ambulance:server:jmSetJob', function(src, targetId, jobName, grade)
    if not HasAccess(src) then return false, 'No permission' end

    targetId = tonumber(targetId)
    jobName  = SanitizeJobName(jobName)
    grade    = tonumber(grade) or 0
    if not targetId or not jobName then return false, 'Invalid data' end
    if not IsJobAllowedInPanel(jobName) then return false, 'This panel only manages the ambulance (EMS) job' end

    local target = GetXPlayer(targetId)
    if not target then return false, 'Player is not online' end

    local jobRow = MySQL.single.await('SELECT name, label FROM jobs WHERE name = ?', { jobName })
    if not jobRow then return false, 'Job not found' end

    local maxGrade = MySQL.scalar.await(
        'SELECT MAX(grade) FROM job_grades WHERE job_name = ?', { jobName }
    )
    if maxGrade and grade > tonumber(maxGrade) then grade = tonumber(maxGrade) end

    target.setJob(jobName, grade)

    if target.showNotification then
        target.showNotification(('Your job was set to %s (grade %s) by staff.'):format(jobRow.label, grade))
    end

    print(('[vn_ambulance] %s set job of %s to %s/%s'):format(
        GetPlayerName(src) or src, target.getName and target.getName() or targetId, jobName, grade))

    return true, ('%s is now %s (grade %s)'):format(target.getName and target.getName() or targetId, jobRow.label, grade)
end)

exports('HasJobManagerAccess', HasAccess)
