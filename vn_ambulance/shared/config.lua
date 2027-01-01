
Config = {}

Config.Locale = 'en'

Config.Debug = true

Config.JobName = 'ambulance'

-- Every job name that counts as "EMS" on this server. If your server uses
-- 'ems' / 'ambulancejob' / 'saems', just add it here — nothing else to edit.
Config.JobNames = { 'ambulance' }

-- NOTE: plt_departments excludes this job name in its
-- Config.ExcludedFrameworkJobs, so EMS players never become plt
-- department members and never get the police F6 menu. The two
-- resources share the macOS UI look but their systems stay separate:
-- plt = departments/members/duty, vn_ambulance = ESX jobs + society.

-- Single source of truth used by client + server job checks.
function IsEMSJobName(name)
    if type(name) ~= 'string' then return false end
    if name == Config.JobName then return true end
    for _, jobName in ipairs(Config.JobNames or {}) do
        if name == jobName then return true end
    end
    return false
end

Config.UseOxTarget = true

Config.SocietyName = 'society_ambulance'

Config.RequireJob = true

Config.BossGrade = 4
Config.BossGrades = { 4, 'boss' }

Config.AdminRanks = {
    'helper',
    'seniorhelper',
    'headhelper',
    'admin',
    'senioradmin',
    'headadmin',
    'developer',
    'management',
    'gamemaster',
}

Config.ReviveCommand = 'revive'
Config.ReviveAce = 'ambulance.revive'

Config.Locations = {

    duty = vec3(310.15, -563.18, 43.40),

    stash = vec3(306.5, -601.5, 43.28),

    cloakroom = vec3(321.37, -598.14, 43.40),

    pharmacy = vec3(349.83, -578.44, 28.80),

    bossComputer = vec3(299.32, -598.11, 57.90),
}

Config.PharmacyPed = {
    enabled = true,
    model = 's_m_m_doctor_01',
    coords = vec4(349.83, -578.44, 27.80, 157.74),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
}

Config.RequireDutyForPharmacy = true

Config.ReviveNpc = {
    enabled = true,
    model = 's_m_m_doctor_01',
    coords = vec4(311.54, -563.59, 42.40, 160.28),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    cost = 400,
    distance = 15.0,
    sleepTime = 15,
    sleepPoints = {
        vec4(361.48, -595.28, 44.31, 199.06),
        vec4(366.15, -593.11, 44.30, 205.86),
        vec4(356.45, -597.50, 44.31, 202.87),
        vec4(352.00, -599.67, 44.31, 201.03),
    },
}

Config.PharmacyPayment = 'cash'

Config.DutyBlip = {
    enabled = true,
    -- Live red round GPS blips for every on-duty ambulance member.
    sprite = 1, -- round/circle blip
    colour = 1, -- red
    scale = 0.85,
    maxDistance = false, -- false = show all on-duty EMS everywhere on the map
    showSelf = true, -- true lets you test it alone and also shows your own red duty blip
    updateInterval = 2000, -- server GPS refresh in milliseconds for far/unstreamed players
    debug = false, -- keep console clean; set true only for troubleshooting duty blips
}

Config.Stash = {
    personalSlots = 30,
    personalWeight = 50000,
    sharedSlots = 50,
    sharedWeight = 200000,
}

Config.PharmacyItems = {
    {
        name = 'medikit',
        label = 'Trauma Medikit',
        labelEn = 'Trauma Medikit',
        desc = 'Complete emergency resuscitation kit with defibrillator and adrenaline used to revive patients.',
        descEn = 'Complete emergency resuscitation kit with defibrillator and adrenaline used to revive patients.',
        price = 500,
        minGrade = 0
    },
    {
        name = 'bandage',
        label = 'Sterile Bandage',
        labelEn = 'Sterile Bandage',
        desc = 'Medical sterile dressing designed to immediately stop external bleeding and treat open wounds.',
        descEn = 'Medical sterile dressing designed to immediately stop external bleeding and treat open wounds.',
        price = 200,
        minGrade = 0
    },
    {
        name = 'pill',
        label = 'Painkiller Pills',
        labelEn = 'Painkiller Pills',
        desc = 'Hospital-grade analgesic tablets to relieve severe pain and stabilize patient vitals.',
        descEn = 'Hospital-grade analgesic tablets to relieve severe pain and stabilize patient vitals.',
        price = 100,
        minGrade = 0
    },
}

Config.Uniforms = {
    recruit = {
        male   = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 5,  torso_2 = 2, arms = 5,  pants_1 = 6,  pants_2 = 1, shoes_1 = 6,  shoes_2 = 0 },
        female = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 5,  torso_2 = 2, arms = 5,  pants_1 = 6,  pants_2 = 1, shoes_1 = 6,  shoes_2 = 0 },
    },
    ems = {
        male   = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 55, torso_2 = 0, arms = 55, pants_1 = 46, pants_2 = 0, shoes_1 = 25, shoes_2 = 0 },
        female = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 48, torso_2 = 0, arms = 48, pants_1 = 45, pants_2 = 0, shoes_1 = 25, shoes_2 = 0 },
    },
    boss = {
        male   = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 55, torso_2 = 3, arms = 55, pants_1 = 46, pants_2 = 3, shoes_1 = 25, shoes_2 = 0 },
        female = { tshirt_1 = 15, tshirt_2 = 0, torso_1 = 48, torso_2 = 3, arms = 48, pants_1 = 45, pants_2 = 3, shoes_1 = 25, shoes_2 = 0 },
    },
}

Config.BossComputer = {
    maxTransaction = 1000000,
}

Config.Death = {

    downedTimer = 300,

    respawnTimer = 600,

    respawnFee = 0,

    respawnPoints = {
        vec4(356.05, -581.38, 43.40, 295.59),
        vec4(352.83, -574.66, 43.40, 297.17),
        vec4(356.62, -573.00, 43.40, 297.96),
        vec4(359.78, -579.75, 43.40, 294.54),
    },

    respawnPoint = vec4(298.63, -584.53, 43.26, 73.0),

    clearInventoryOnRespawn = true,

    distressKey = 47,
    distressCooldown = 300,

    allowFinisher = true,
    finisherTime = 3000,
    finisherWeaponsOnly = false,
    finisherCommand = 'finish',
    finisherDistance = 2.5,

    screenEffect = true,

    downedSlowMove = true,
    downedMoveRate = 0.35,

    npcDoctorPrice = 10000,

    items = {
        revive = 'medikit',
        heal   = 'bandage',
    },

    anims = {
        cpr_doctor  = { dict = 'mini@cpr@char_a@cpr_str', anim = 'cpr_pumpchest' },
        cpr_patient = { dict = 'mini@cpr@char_b@cpr_str', anim = 'cpr_success' },
        getup       = { dict = 'get_up@directional@movement@unarmed@standard', anim = 'getup_l' },
        stomp       = { dict = 'melee@unarmed@streamed_variations_p', anim = 'ground_attack_0_b' },
        knife       = { dict = 'melee@knife@streamed_core', anim = 'ground_attack_0' },
    },
}

Config.JobMenuKey = 'F6'

Config.ReviveFee = 500
Config.HealFee = 100
Config.ReviveReward = 500

-- =====================================================================
--  PLT-STYLE UI  (F6 job menu + boss desktop)
--  Added by vn_ambulance UI port — safe to edit
-- =====================================================================

Config.JobMenu = {
    -- Key that opens the field menu (also /ems, /emsjobmenu, /f6)
    key = 'F6',

    -- Chat commands that open the job menu (members only, silent otherwise).
    -- NOTE: /ambulance is the admin job manager below, not this menu.
    commands = { 'ems', 'emsjobmenu' },

    -- Clock in / out with the swipe-card minigame (same as plt_departments)
    swipeCard = true,
    swipeLabels = {
        instructions = 'SWIPE CARD TO LOG IN/OUT',
        waiting      = 'WAITING...',
        accepted     = 'ACCEPTED',
        invalid      = 'INVALID SWIPE',
    },

    -- Which tabs are shown. Set to false to hide a tab completely.
    -- Note: 'radio' is off by default because a frequency system is not
    -- part of this resource yet.
    tabs = {
        interaction = true,
        dispatch    = true,   -- live medical requests (pending → accepted → on scene)
        objects     = true,   -- scene equipment
        poses       = true,   -- roleplay animations
        radio       = false,  -- enable only if you run a radio/frequency system
    },

    -- Max distance to treat/heal a patient from the job menu
    reviveDistance = 3.0,

    -- Scene objects (spawned in front of you, press "remove" to clean up)
    objects = {
        { label = 'Traffic Cone',  icon = 'fa-traffic-cone', model = 'prop_roadcone02a' },
        { label = 'Barrier',       icon = 'fa-border-all',   model = 'prop_barrier_work05' },
        { label = 'Medical Bag',   icon = 'fa-briefcase-medical', model = 'prop_med_bag_01', action = 'medbag' },
        { label = 'Health Pack',   icon = 'fa-kit-medical',  model = 'prop_ld_health_pack' },
    },

    -- NOTE: no vehicles and no duty toggle from the job menu.
    -- Duty is done at Config.Locations.duty (swipe card); vehicles come from
    -- your garage / spawn system.

    -- Poses (vanilla animation dictionaries — replace with your own if you
    -- stream EMS animations)
    poses = {
        { label = 'Clipboard',  icon = 'fa-clipboard',   dict = 'amb@world_human_clipboard@male@idle_a', anim = 'idle_c' },
        { label = 'Kneel',      icon = 'fa-person-praying', dict = 'amb@medic@standing@kneel@base',       anim = 'base' },
        { label = 'Tend Dead',  icon = 'fa-heart-crack', dict = 'amb@medic@standing@tendtodead@base',    anim = 'base' },
        { label = 'Notepad',    icon = 'fa-pen',         dict = 'amb@world_human_clipboard@male@var_b',  anim = 'idle_c' },
        { label = 'Sit',        icon = 'fa-chair',       dict = 'amb@world_human_picnic@male@idle_a',    anim = 'idle_a' },
    },
}

Config.BossDesktop = {
    -- Title shown in the macOS finder bar
    title = 'Pillbox Hill Medical',
    -- Show the boot animation (iMac startup) when the desktop opens
    boot = true,
}

-- =====================================================================
--  ADMIN JOB MANAGER  (/ambulance)
--  Same access rule as plt_departments' /managedepts command.
-- =====================================================================
Config.JobManager = {
    command = 'ambulance',

    -- /managedepts-style aliases (plt_departments uses /managedepts).
    -- All of these open this same job-manager panel.
    commands = { 'manageambulance', 'vn_ambulance', 'ambulancejobs' },

    -- /manageambulance is an EMS-only panel: only the ambulance job
    -- (Config.JobName + Config.JobNames) is shown and manageable; every
    -- other job in the ESX `jobs` table is hidden and rejected server-side.
    -- Set to false to manage ALL jobs from this panel again.
    ambulanceOnly = true,

    -- ESX groups allowed to open the manager. Put YOUR admin group name here.
    -- (These are the groups ESX creates with the default SQL: owner/superadmin/admin.)
    esxGroups = { 'owner', 'superadmin', 'admin', 'gamemaster' },

    -- Optional ACE permissions — first one that matches gives access.
    -- Example server.cfg: add_ace group.admin command.ambulance allow
    acePermissions = { 'command.ambulance', 'command.manageambulance', 'command.vn_ambulance', 'vn_ambulance.jobmanager' },

    -- Tell the player why nothing happened (set false for a fully silent deny)
    showDeniedMessage = true,
    denyMessage = 'You are not allowed to open the job manager.',

    -- Console diagnostics for /amdebug and denied access
    debug = true,

    -- Legacy single-ACE field (still honoured if you set it)
    acePermission = '',

    -- Jobs that may be edited but never deleted / renamed
    protectedJobs = { 'unemployed', 'ambulance' },

    maxGrades = 12,
    maxNameLength = 24,
}
