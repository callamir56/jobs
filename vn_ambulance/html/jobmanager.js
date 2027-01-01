/* =====================================================================
 * ADMIN JOB MANAGER  (/ambulance, /manageambulance, /vn_ambulance)
 * ---------------------------------------------------------------------
 * Same macOS desktop shell as the boss menu (macboss.css is reused), so
 * staff get the familiar look while editing the ESX job tables:
 *   Jobs    → create / rename / delete jobs
 *   Ranks   → labels + salaries per job, add / remove ranks
 *   Players → assign a job + grade to an online player
 * Every action is validated again server-side (server/jobmanager.lua).
 * ===================================================================== */

const JM_RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'vn_ambulance';

const jmState = {
    open: false,
    activeWin: null,
    data: { jobs: [], protected: [], ambulanceOnly: false },
    players: [],
    error: null,
    selectedJob: null,
    search: ''
};

let jmZ = 50;

const jmEsc = (s) => String(s == null ? '' : s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

async function jmPost(name, body = {}) {
    try {
        const res = await fetch(`https://${JM_RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(body)
        });
        return await res.json();
    } catch (e) {
        return { success: false, __error: true, message: 'NUI bridge error: ' + ((e && e.message) || 'unknown') };
    }
}

function jmToast(message, kind = 'info') {
    if (!message) return;
    let host = document.getElementById('jm-toast-host');
    if (!host) {
        host = document.createElement('div');
        host.id = 'jm-toast-host';
        host.className = 'ems-toast-host';
        document.getElementById('job-manager-container').appendChild(host);
    }
    const el = document.createElement('div');
    el.className = `ems-toast ${kind}`;
    el.textContent = message;
    host.appendChild(el);
    setTimeout(() => el.classList.add('out'), 2600);
    setTimeout(() => el.remove(), 3200);
}

function jmScale() {
    const chassis = document.getElementById('jm-mac-chassis');
    if (!chassis) return;
    const scale = Math.min(window.innerWidth / 1728, window.innerHeight / 972) * 0.98;
    chassis.style.setProperty('--ui-scale', scale.toFixed(4));
}

/* ------------------------------------------------------------------ */
/* Dock                                                               */
/* ------------------------------------------------------------------ */
const JM_DOCK = [
    { key: 'jobs',    label: 'Jobs',    icon: 'fa-briefcase', color: 'linear-gradient(135deg,#0a84ff,#5e5ce6)' },
    { key: 'grades',  label: 'Ranks',   icon: 'fa-ranking-star', color: 'linear-gradient(135deg,#ffd60a,#ff9f0a)' },
    { key: 'players', label: 'Players', icon: 'fa-users',      color: 'linear-gradient(135deg,#32d74b,#0f9d3a)' }
];

function jmRenderDock() {
    const dock = document.getElementById('jm-mac-dock');
    if (!dock) return;
    dock.innerHTML = JM_DOCK.map(item => `
        <div class="dock-item" data-dock="${item.key}" onclick="window.jmOpenWin('${item.key}')" title="${item.label}">
            <div class="dock-icon" style="background:${item.color};border-radius:14px;display:flex;align-items:center;justify-content:center;">
                <i class="fas ${item.icon}" style="color:#fff;font-size:30px;"></i>
            </div>
            <div class="dock-label">${item.label}</div>
        </div>`).join('') + `
        <div class="dock-separator"></div>
        <div class="dock-item trash" title="Close" onclick="window.jmCloseAll()">
            <div class="dock-icon" style="background:linear-gradient(135deg,#ff6b6b,#c0392b);border-radius:14px;display:flex;align-items:center;justify-content:center;">
                <i class="fas fa-power-off" style="color:#fff;font-size:28px;"></i>
            </div>
            <div class="dock-label">Close</div>
        </div>`;
}

/* ------------------------------------------------------------------ */
/* Windows                                                            */
/* ------------------------------------------------------------------ */
const JM_TITLES = { jobs: 'Jobs', grades: 'Ranks', players: 'Players' };

function jmOpenWin(key) {
    document.querySelectorAll('#job-manager-container .mac-window').forEach(w => {
        w.classList.add('hidden');
        w.style.display = 'none';
    });
    const win = document.getElementById('jm-window-' + key);
    if (!win) return;
    win.classList.remove('hidden');
    win.style.display = 'flex';
    win.style.zIndex = ++jmZ;
    // Fixed geometry inside the compact panel (inline beats stale
    // stylesheet caches; the index.html inline sizes are only a
    // first-paint fallback).
    win.style.left = '14px';
    win.style.top = '52px';
    win.style.width = 'calc(100% - 28px)';
    win.style.height = 'calc(100% - 116px)';
    jmState.activeWin = key;

    const name = document.getElementById('jm-active-app');
    if (name) name.textContent = JM_TITLES[key] || 'Job Manager';

    document.querySelectorAll('#jm-mac-dock .dock-item').forEach(d => {
        d.classList.toggle('app-open', d.dataset.dock === key);
    });

    if (key === 'jobs') jmRenderJobs();
    if (key === 'grades') jmRenderGrades();
    if (key === 'players') {
        // always pull a fresh player list when the window is opened
        jmRenderPlayers();
        jmLoadPlayers().then(() => jmRenderPlayers());
    }
}

function jmCloseWin(key) {
    const win = document.getElementById('jm-window-' + key);
    if (win) { win.classList.add('hidden'); win.style.display = 'none'; }
    if (jmState.activeWin === key) jmState.activeWin = null;
}

function jmCloseAll() {
    jmPost('jmClose', {});
    jmHide();
}

/* ------------------------------------------------------------------ */
/* Data                                                               */
/* ------------------------------------------------------------------ */
async function jmLoadJobs() {
    // Never let a slow/hung server callback leave the panel stuck: race the
    // NUI request against a timeout and surface an error in the window
    // (with a Refresh button) instead of a black/empty desktop.
    let timedOut = false;
    const res = await Promise.race([
        jmPost('jmJobs', {}),
        new Promise(resolve => setTimeout(() => {
            timedOut = true;
            resolve({ __error: true, message: 'The server did not answer the job list request in time. Check the server console (oxmysql / jobs table) and press Refresh.' });
        }, 8000))
    ]);
    if (timedOut || !res || res.__error || (!res.jobs && !res.protected)) {
        jmState.error = (res && res.message) || 'The server did not answer the job list request.';
        return;
    }
    jmState.error = res.error || null;
    jmState.data = { jobs: res.jobs || [], protected: res.protected || [], ambulanceOnly: res.ambulanceOnly == true };
    if (!jmState.selectedJob && jmState.data.jobs.length) {
        jmState.selectedJob = jmState.data.jobs[0].name;
    }
}

async function jmLoadPlayers() {
    const res = await jmPost('jmPlayers', {});
    jmState.players = (res && res.players) || [];
}

function jmJobByName(name) {
    return (jmState.data.jobs || []).find(j => j.name === name) || null;
}

/* ------------------------------------------------------------------ */
/* Jobs app                                                           */
/* ------------------------------------------------------------------ */
function jmRenderJobs() {
    const host = document.getElementById('jm-app-jobs');
    if (!host) return;

    if (jmState.error && !(jmState.data.jobs || []).length) {
        host.innerHTML = `
            <div class="ems-app-body">
                <div class="ems-job-error">
                    <strong><i class="fas fa-triangle-exclamation"></i> Job list could not load</strong>
                    <span>${jmEsc(jmState.error)}</span>
                    <span>Check that the resource is started, that oxmysql has the <code>jobs</code> table and that your ESX group is allowed in <code>Config.JobManager.esxGroups</code>.</span>
                    <button class="ems-btn ghost" onclick="window.jmRefresh()"><i class="fas fa-rotate"></i> Try again</button>
                </div>
            </div>`;
        return;
    }

    const jobs = jmState.data.jobs || [];
    const q = (jmState.search || '').toLowerCase();
    const totalGrades = jobs.reduce((sum, j) => sum + (j.grades ? j.grades.length : 0), 0);

    const rows = jobs
        .filter(j => !q || j.name.includes(q) || String(j.label || '').toLowerCase().includes(q))
        .map(j => `
            <div class="ems-row">
                <div class="ems-row-main">
                    <div class="ems-rank-badge" style="background:linear-gradient(135deg,#3a3a3c,#1c1c1e)">
                        ${(j.grades ? j.grades.length : 0)}
                    </div>
                    <div class="ems-row-text">
                        <div class="ems-row-name">${jmEsc(j.label)}
                            ${j.protected ? '<span class="status-tag success">PROTECTED</span>' : ''}
                        </div>
                        <div class="ems-row-sub"><code>${jmEsc(j.name)}</code> · ${(j.grades ? j.grades.length : 0)} rank(s)</div>
                    </div>
                </div>
                <div class="ems-row-actions">
                    <input class="ems-input sm" id="jm-job-label-${jmEsc(j.name)}" value="${jmEsc(j.label)}" placeholder="Label">
                    <button class="ems-btn primary sm" title="Save label" onclick="window.jmSaveJob('${jmEsc(j.name)}')"><i class="fas fa-check"></i></button>
                    <button class="ems-btn ghost sm" title="Edit ranks" onclick="window.jmSelectJob('${jmEsc(j.name)}')"><i class="fas fa-ranking-star"></i></button>
                    <button class="ems-btn danger sm" title="Delete job" ${j.protected ? 'disabled' : ''} onclick="window.jmDeleteJob('${jmEsc(j.name)}')"><i class="fas fa-trash"></i></button>
                </div>
            </div>`).join('');

    const errorBanner = jmState.error ? `
            <div class="ems-job-error">
                <strong><i class="fas fa-triangle-exclamation"></i> Showing cached data</strong>
                <span>${jmEsc(jmState.error)}</span>
                <span>Is the resource started? Does oxmysql have the <code>jobs</code> table? Is your ESX group listed in <code>Config.JobManager.esxGroups</code>?</span>
                <button class="ems-btn ghost" onclick="window.jmRefresh()"><i class="fas fa-rotate"></i> Try again</button>
            </div>` : '';

    host.innerHTML = `
        <div class="ems-app-body">
            ${errorBanner}
            <div class="ems-stats">
                <div class="ems-stat"><span>Jobs</span><strong>${jobs.length}</strong></div>
                <div class="ems-stat"><span>Ranks in total</span><strong>${totalGrades}</strong></div>
                <div class="ems-stat"><span>Protected</span><strong>${(jmState.data.protected || []).length}</strong></div>
                <div class="ems-stat"><span>Access</span><strong>Staff</strong></div>
            </div>

            <div class="ems-toolbar">
                <div class="ems-search"><i class="fas fa-search"></i>
                    <input id="jm-search" placeholder="Search jobs..." value="${jmEsc(jmState.search || '')}">
                </div>
                <button class="ems-btn ghost" onclick="window.jmRefresh()"><i class="fas fa-rotate"></i> Refresh</button>
            </div>

            <div class="ems-scroll">${rows || '<div class="ems-empty"><p>No jobs found</p></div>'}</div>

            ${jmState.data.ambulanceOnly ? `<div class="ems-note"><i class="fas fa-circle-info"></i> This panel manages the <b>ambulance</b> job only — ranks, salaries and players. Other jobs from the <code>jobs</code> table are hidden here.</div>` : `<div class="ems-hire">
                <div class="ems-hire-title"><i class="fas fa-plus"></i> Create a new job</div>
                <div class="jm-create-grid">
                    <input class="ems-input" id="jm-new-name" placeholder="name (e.g. taxi)" maxlength="24">
                    <input class="ems-input" id="jm-new-label" placeholder="Label (e.g. Taxi Company)" maxlength="60">
                    <input class="ems-input" id="jm-new-ranks" type="number" min="1" max="12" value="3" placeholder="Ranks">
                    <button class="ems-btn primary" onclick="window.jmCreateJob()"><i class="fas fa-plus"></i> Create</button>
                </div>
                <div class="ems-note"><i class="fas fa-circle-info"></i> Ranks are created automatically (grade 0..n-1, $500 each) — edit them in the Ranks app.</div>
            </div>`}
        </div>`;

    const search = document.getElementById('jm-search');
    if (search) {
        search.addEventListener('input', () => {
            const pos = search.selectionStart;
            jmState.search = search.value;
            jmRenderJobs();
            const again = document.getElementById('jm-search');
            if (again) { again.focus(); again.setSelectionRange(pos, pos); }
        });
    }
}

async function jmCreateJob() {
    const name = (document.getElementById('jm-new-name')?.value || '').trim().toLowerCase();
    const label = (document.getElementById('jm-new-label')?.value || '').trim();
    const ranks = Math.max(1, Math.min(12, Number(document.getElementById('jm-new-ranks')?.value) || 1));

    if (!name || !label) { jmToast('Name and label are required', 'error'); return; }
    if (!/^[a-z0-9_]{2,24}$/.test(name)) { jmToast('Name: lowercase letters, numbers, underscore', 'error'); return; }

    const grades = Array.from({ length: ranks }, (_, i) => ({ label: `Grade ${i}`, salary: 500 }));
    const res = await jmPost('jmCreate', { name, label, grades });
    jmToast(res.message || (res.success ? 'Created' : 'Failed'), res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderJobs(); }
}

async function jmSaveJob(name) {
    const el = document.getElementById(`jm-job-label-${name}`);
    const label = (el?.value || '').trim();
    if (!label) { jmToast('Label cannot be empty', 'error'); return; }
    const res = await jmPost('jmUpdate', { name, label });
    jmToast(res.message || 'Saved', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderJobs(); }
}

async function jmDeleteJob(name) {
    if (!confirm(`Delete job "${name}" and all of its ranks?`)) return;
    const res = await jmPost('jmDelete', { name });
    jmToast(res.message || 'Deleted', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderJobs(); jmRenderGrades(); }
}

function jmSelectJob(name) {
    jmState.selectedJob = name;
    jmOpenWin('grades');
}

/* ------------------------------------------------------------------ */
/* Ranks app                                                          */
/* ------------------------------------------------------------------ */
function jmRenderGrades() {
    const host = document.getElementById('jm-app-grades');
    if (!host) return;

    const jobs = jmState.data.jobs || [];
    if (!jobs.length) {
        host.innerHTML = `<div class="ems-app-body"><div class="ems-empty"><p>No jobs yet</p></div></div>`;
        return;
    }
    if (!jmState.selectedJob) jmState.selectedJob = jobs[0].name;

    const job = jmJobByName(jmState.selectedJob) || jobs[0];
    const grades = job.grades || [];

    const options = jobs.map(j => `
        <option value="${jmEsc(j.name)}" ${j.name === job.name ? 'selected' : ''}>${jmEsc(j.label)}</option>`).join('');

    const rows = grades.map(g => `
        <div class="ems-row">
            <div class="ems-row-main">
                <div class="ems-rank-badge">${g.grade}</div>
                <div class="ems-row-text">
                    <div class="ems-row-name">${jmEsc(g.label)}</div>
                    <div class="ems-row-sub">key: <code>${jmEsc(g.name || '')}</code></div>
                </div>
            </div>
            <div class="ems-row-actions">
                <input class="ems-input sm" id="jm-grade-label-${g.grade}" value="${jmEsc(g.label)}" placeholder="Label">
                <input class="ems-input sm" id="jm-grade-salary-${g.grade}" type="number" min="0" max="100000" value="${Number(g.salary) || 0}" style="width:110px">
                <button class="ems-btn primary sm" onclick="window.jmSaveGrade(${g.grade})"><i class="fas fa-check"></i></button>
                <button class="ems-btn danger sm" onclick="window.jmDeleteGrade(${g.grade})" ${Number(g.grade) === 0 ? 'disabled style="opacity:.35"' : ''}>
                    <i class="fas fa-trash"></i>
                </button>
            </div>
        </div>`).join('');

    const nextGrade = grades.length;

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-toolbar">
                <select class="ems-input" id="jm-job-select" style="flex:1" onchange="window.jmSelectJob(this.value)">${options}</select>
                <span class="ems-row-sub">${grades.length} rank(s)</span>
            </div>

            <div class="ems-scroll">${rows || '<div class="ems-empty"><p>No ranks yet</p></div>'}</div>

            <div class="ems-hire">
                <div class="ems-hire-title"><i class="fas fa-plus"></i> Add rank ${nextGrade}</div>
                <div class="ems-hire-form">
                    <input class="ems-input" id="jm-new-grade-label" placeholder="Rank label">
                    <input class="ems-input" id="jm-new-grade-salary" type="number" min="0" max="100000" value="500" placeholder="Salary">
                    <button class="ems-btn primary" onclick="window.jmAddGrade()">Add</button>
                </div>
            </div>
        </div>`;
}

async function jmSaveGrade(grade) {
    const job = jmJobByName(jmState.selectedJob);
    if (!job) return;
    const label = (document.getElementById(`jm-grade-label-${grade}`)?.value || '').trim();
    const salary = Math.max(0, Math.min(100000, Number(document.getElementById(`jm-grade-salary-${grade}`)?.value) || 0));
    if (!label) { jmToast('Rank label is required', 'error'); return; }

    const res = await jmPost('jmSaveGrade', { name: job.name, grade: Number(grade), label, salary });
    jmToast(res.message || 'Saved', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderGrades(); }
}

async function jmAddGrade() {
    const job = jmJobByName(jmState.selectedJob);
    if (!job) return;
    const label = (document.getElementById('jm-new-grade-label')?.value || '').trim();
    const salary = Math.max(0, Math.min(100000, Number(document.getElementById('jm-new-grade-salary')?.value) || 0));
    if (!label) { jmToast('Rank label is required', 'error'); return; }

    const res = await jmPost('jmSaveGrade', { name: job.name, grade: (job.grades || []).length, label, salary });
    jmToast(res.message || 'Added', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderGrades(); }
}

async function jmDeleteGrade(grade) {
    const job = jmJobByName(jmState.selectedJob);
    if (!job) return;
    if (!confirm(`Delete rank ${grade} of ${job.label}?`)) return;

    const res = await jmPost('jmDeleteGrade', { name: job.name, grade: Number(grade) });
    jmToast(res.message || 'Deleted', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadJobs(); jmRenderGrades(); }
}

/* ------------------------------------------------------------------ */
/* Players app                                                        */
/* ------------------------------------------------------------------ */
function jmRenderPlayers() {
    const host = document.getElementById('jm-app-players');
    if (!host) return;

    const jobs = jmState.data.jobs || [];
    const q = (jmState.playerSearch || '').toLowerCase();

    const jobOptions = jobs.map(j => `<option value="${jmEsc(j.name)}">${jmEsc(j.label)}</option>`).join('');

    const rows = jmState.players
        .filter(p => !q || String(p.name || '').toLowerCase().includes(q) || String(p.id).includes(q))
        .map(p => `
            <div class="ems-row">
                <div class="ems-row-main">
                    <div class="ems-avatar on"><i class="fas fa-user"></i></div>
                    <div class="ems-row-text">
                        <div class="ems-row-name">${jmEsc(p.name)} <span class="status-tag success">ID ${p.id}</span></div>
                        <div class="ems-row-sub">${jmEsc(p.label)} · grade ${p.grade}</div>
                    </div>
                </div>
                <div class="ems-row-actions">
                    <select class="ems-input sm" id="jm-player-job-${p.id}">${jobOptions}</select>
                    <input class="ems-input sm" id="jm-player-grade-${p.id}" type="number" min="0" value="${p.grade}" style="width:80px">
                    <button class="ems-btn primary sm" onclick="window.jmSetJob(${p.id})"><i class="fas fa-check"></i></button>
                </div>
            </div>`).join('');

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-toolbar">
                <div class="ems-search"><i class="fas fa-search"></i>
                    <input id="jm-player-search" placeholder="Search players..." value="${jmEsc(jmState.playerSearch || '')}">
                </div>
                <button class="ems-btn ghost" onclick="window.jmRefreshPlayers()"><i class="fas fa-rotate"></i> Refresh</button>
            </div>
            <div class="ems-scroll">${rows || '<div class="ems-empty"><p>Nobody online</p></div>'}</div>
        </div>`;

    jmState.players.forEach(p => {
        const sel = document.getElementById(`jm-player-job-${p.id}`);
        if (sel) sel.value = p.job;
    });

    const search = document.getElementById('jm-player-search');
    if (search) {
        search.addEventListener('input', () => {
            const pos = search.selectionStart;
            jmState.playerSearch = search.value;
            jmRenderPlayers();
            const again = document.getElementById('jm-player-search');
            if (again) { again.focus(); again.setSelectionRange(pos, pos); }
        });
    }
}

async function jmSetJob(playerId) {
    const job = document.getElementById(`jm-player-job-${playerId}`)?.value;
    const grade = Number(document.getElementById(`jm-player-grade-${playerId}`)?.value) || 0;
    if (!job) { jmToast('Pick a job', 'error'); return; }

    const res = await jmPost('jmSetJob', { playerId: Number(playerId), job, grade });
    jmToast(res.message || 'Done', res.success ? 'info' : 'error');
    if (res.success) { await jmLoadPlayers(); jmRenderPlayers(); }
}

async function jmRefreshPlayers() {
    await jmLoadPlayers();
    jmRenderPlayers();
}

async function jmRefresh() {
    await jmLoadJobs();
    if (jmState.activeWin === 'jobs') jmRenderJobs();
    if (jmState.activeWin === 'grades') jmRenderGrades();
    if (jmState.activeWin === 'players') { await jmLoadPlayers(); jmRenderPlayers(); }
    jmToast('Refreshed', 'info');
}

/* ------------------------------------------------------------------ */
/* Boot / show / hide                                                 */
/* ------------------------------------------------------------------ */
let jmBootTimer = null;

function jmBoot() {
    const boot = document.getElementById('jm-boot');
    if (!boot) return;
    boot.classList.remove('hidden');
    boot.style.display = 'flex';
    const fill = boot.querySelector('.progress-fill');
    if (fill) {
        fill.style.transition = 'none';
        fill.style.width = '0%';
        void fill.offsetWidth; // force reflow so the transition runs
        fill.style.transition = 'width 850ms ease';
        fill.style.width = '100%';
    }
    if (jmBootTimer) clearTimeout(jmBootTimer);
    jmBootTimer = setTimeout(() => {
        boot.classList.add('hidden');
        boot.style.display = 'none';
        jmBootTimer = null;
    }, 900);
}

async function jmShow(payload) {
    const container = document.getElementById('job-manager-container');
    if (!container) return;

    jmState.open = true;
    container.style.display = 'flex';
    container.classList.add('visible');
    // plt parity: macboss.css hides .macos-desktop by default and plt
    // reveals it in JS on open (startMacBoot). Do the same explicitly
    // instead of depending only on the ui.css override — without this
    // the desktop (finder bar, dock, windows) stays hidden and the
    // manager opens as a black screen.
    const desktop = container.querySelector('.macos-desktop');
    if (desktop) {
        desktop.style.display = 'flex';
        desktop.style.setProperty('background', 'linear-gradient(rgba(255,255,255,0.025) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.025) 1px, transparent 1px), linear-gradient(180deg, #080a0b 0%, #050606 100%)', 'important');
        desktop.style.setProperty('background-size', '28px 28px, 28px 28px, 100% 100%', 'important');
    }
    // Compact monitor, applied INLINE so it wins even when the NUI
    // serves a stale cached ui.css: macboss.css otherwise renders the
    // iMac chassis at its big 1728x972 scaled size with a silver chin.
    // The panel is a small centred window (~1040x640) — NOT fullscreen,
    // so it does not take the whole page and the game stays visible
    // around it.
    container.dataset.compact = '1';
    const chassis = container.querySelector('#jm-mac-chassis');
    if (chassis) {
        chassis.style.setProperty('width', 'min(1040px, 92vw)', 'important');
        chassis.style.setProperty('height', 'min(640px, 86vh)', 'important');
        chassis.style.setProperty('border-radius', '16px', 'important');
        chassis.style.setProperty('border', '1px solid rgba(255,255,255,0.14)', 'important');
        chassis.style.setProperty('transform', 'none', 'important');
        chassis.style.setProperty('background', '#050606', 'important');
        chassis.style.setProperty('box-shadow', '0 30px 90px rgba(0,0,0,0.65)', 'important');
    }
    const chin = container.querySelector('.chassis-front');
    if (chin) chin.style.setProperty('display', 'none', 'important');
    jmScale();
    jmRenderDock();
    jmInitDrag();
    jmBoot();

    jmStartClock();

    // Open the first window immediately, BEFORE waiting for the job list.
    // Previously jmOpenWin ran only after `await jmLoadJobs()`, so a slow
    // or failed server callback left the desktop empty/black.
    jmOpenWin('jobs');
    await jmLoadJobs();
    if (jmState.open && jmState.activeWin === 'jobs') jmRenderJobs();
}

let jmClockTimer = null;

function jmStartClock() {
    const tick = () => {
        const clock = document.getElementById('jm-clock');
        if (!clock || !jmState.open) return;
        const now = new Date();
        clock.textContent = String(now.getHours()).padStart(2, '0') + ':' + String(now.getMinutes()).padStart(2, '0');
    };
    tick();
    if (!jmClockTimer) jmClockTimer = setInterval(tick, 15000);
}

function jmHide() {
    const container = document.getElementById('job-manager-container');
    if (container) container.style.display = 'none';
    if (jmClockTimer) { clearInterval(jmClockTimer); jmClockTimer = null; }
    jmState.open = false;
    jmState.activeWin = null;
}

let jmDragBound = false;

function jmInitDrag() {
    if (jmDragBound) return;
    // Compact panel: windows fill the panel, so dragging is disabled.
    if (document.getElementById('job-manager-container')?.dataset.compact === '1') return;
    jmDragBound = true;

    document.querySelectorAll('#job-manager-container .mac-window').forEach(win => {
        const header = win.querySelector('.win-header');
        if (!header) return;
        let dragging = false, sx = 0, sy = 0, ox = 0, oy = 0;

        header.addEventListener('mousedown', (e) => {
            if (e.target.classList.contains('win-close')) return;
            dragging = true;
            sx = e.clientX; sy = e.clientY;
            ox = parseInt(win.style.left, 10) || win.offsetLeft;
            oy = parseInt(win.style.top, 10) || win.offsetTop;
            win.style.zIndex = ++jmZ;
            e.preventDefault();
        });
        window.addEventListener('mousemove', (e) => {
            if (!dragging) return;
            const scale = parseFloat(getComputedStyle(document.getElementById('jm-mac-chassis')).getPropertyValue('--ui-scale')) || 1;
            win.style.left = Math.max(0, ox + (e.clientX - sx) / scale) + 'px';
            win.style.top = Math.max(20, oy + (e.clientY - sy) / scale) + 'px';
        });
        window.addEventListener('mouseup', () => { dragging = false; });
    });
}

window.jmOpenWin = jmOpenWin;
window.jmCloseWin = jmCloseWin;
window.jmCloseAll = jmCloseAll;
window.jmRefresh = jmRefresh;
window.jmRefreshPlayers = jmRefreshPlayers;
window.jmCreateJob = jmCreateJob;
window.jmSaveJob = jmSaveJob;
window.jmDeleteJob = jmDeleteJob;
window.jmSelectJob = jmSelectJob;
window.jmSaveGrade = jmSaveGrade;
window.jmAddGrade = jmAddGrade;
window.jmDeleteGrade = jmDeleteGrade;
window.jmSetJob = jmSetJob;

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'openJobManager') {
        jmShow(data);
    } else if (data.action === 'closeJobManager') {
        jmHide();
    } else if (data.action === 'jmClock') {
        const clock = document.getElementById('jm-clock');
        if (clock && data.time) clock.textContent = data.time;
    }
});

window.addEventListener('resize', () => { if (jmState.open) jmScale(); });
window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && jmState.open) {
        if (jmState.activeWin) jmCloseWin(jmState.activeWin);
        else jmCloseAll();
    }
});
