/* =====================================================================
 * EMS F6 JOB MENU — PLT-Departments "officer menu" design
 * ---------------------------------------------------------------------
 * Rules baked in (per design brief):
 *   • only ambulance members ever see this panel (Lua never sends the
 *     "open" message otherwise — nothing opens, no notification)
 *   • no duty toggle and no vehicle spawning from the menu — duty only
 *     happens at the hospital Shift Clock (swipe card)
 *   • the dispatch tab is a real medical-request queue:
 *     pending → accepted → on scene → completed / cancelled
 * ===================================================================== */

const JOB_RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'vn_ambulance';

const jobState = {
    open: false,
    tab: null,
    tabs: {
        interaction: true,
        dispatch: true,
        objects: true,
        poses: true,
        radio: false
    },
    playerName: '',
    rankLabel: '',
    poses: [],
    objects: [],
    dispatch: [],
    busy: false
};

const esc = (s) => String(s == null ? '' : s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

async function jobPost(name, body = {}) {
    try {
        const res = await fetch(`https://${JOB_RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(body)
        });
        return await res.json();
    } catch (e) {
        return { ok: false, __error: true, reason: (e && e.message) || 'nui request failed' };
    }
}

const JOB_TAB_DEFS = [
    { key: 'interaction', icon: 'fa-hand-pointer',    title: 'INTERACTION', sub: 'Patient care and field actions.' },
    { key: 'dispatch',    icon: 'fa-tower-broadcast', title: 'DISPATCH',    sub: 'Live medical requests from citizens.' },
    { key: 'objects',     icon: 'fa-cube',            title: 'OBJECTS',     sub: 'Deploy scene equipment.' },
    { key: 'poses',       icon: 'fa-person-running',  title: 'POSES',       sub: 'Medical roleplay animations.' },
    { key: 'radio',       icon: 'fa-walkie-talkie',   title: 'RADIO',       sub: 'Department radio channels.' }
];

/* ------------------------------------------------------------------ */
/* Tabs                                                               */
/* ------------------------------------------------------------------ */
function jobRenderTabs() {
    const host = document.getElementById('job-officer-tabs');
    if (!host) return;

    const enabled = JOB_TAB_DEFS.filter(t => jobState.tabs[t.key] !== false);
    host.innerHTML = enabled.map(t => `
        <div class="tab" data-cat="${t.key}" title="${t.title}" onclick="window.jobSwitchTab('${t.key}')">
            <i class="fas ${t.icon}"></i>
        </div>`).join('');
}

function jobSwitchTab(key) {
    const def = JOB_TAB_DEFS.find(t => t.key === key);
    if (!def || jobState.tabs[key] === false) return;

    jobState.tab = key;

    document.querySelectorAll('#job-officer-tabs .tab').forEach(el => {
        el.classList.toggle('active', el.dataset.cat === key);
    });

    ['interaction', 'dispatch', 'objects', 'poses', 'radio'].forEach(k => {
        const view = document.getElementById('job-view-' + k);
        if (!view) return;
        const on = (k === key);
        view.classList.toggle('hidden', !on);
        view.style.display = on ? (k === 'interaction' ? 'flex' : 'block') : 'none';
    });

    const title = document.getElementById('officer-menu-title');
    const sub = document.getElementById('officer-menu-subtitle');
    if (title) title.textContent = def.title;
    if (sub) {
        const who = [jobState.playerName, jobState.rankLabel].filter(Boolean).join(' · ');
        sub.textContent = (who ? who + ' — ' : '') + def.sub;
    }

    if (key === 'dispatch') jobLoadDispatch();
    if (key === 'objects')  jobRenderObjects();
    if (key === 'poses')    jobRenderPoses();
    if (key === 'radio')    jobRenderRadio();
}

/* ------------------------------------------------------------------ */
/* Interaction (hexagon grid) — no duty, no vehicles                  */
/* ------------------------------------------------------------------ */
function jobRenderHex() {
    const host = document.getElementById('job-hex-grid');
    if (!host) return;

    const hexes = [
        { pos: 1, icon: 'fa-heart-pulse',     label: 'Revive',   action: 'revive' },
        { pos: 2, icon: 'fa-kit-medical',     label: 'Heal',     action: 'heal' },
        { pos: 3, icon: 'fa-stethoscope',     label: 'Vitals',   action: 'vitals' },
        { pos: 4, icon: 'fa-tower-broadcast', label: 'Requests', action: 'dispatch' },
        { pos: 5, icon: 'fa-briefcase-medical', label: 'Medbag', action: 'medbag' },
        { pos: 6, icon: 'fa-cube',            label: 'Objects',  action: 'objects' },
        { pos: 7, icon: 'fa-xmark',           label: 'Close',    action: 'close' }
    ];

    host.innerHTML = hexes.map(h => `
        <div class="hex-item pos-${h.pos}" onclick="window.jobAction('${h.action}')">
            <div class="hex-shape">
                <div class="hex-inner"><i class="fas ${h.icon}"></i><span>${h.label}</span></div>
            </div>
        </div>`).join('');
}

function jobAction(action) {
    if (action === 'close')   return jobClose();
    if (action === 'dispatch') return jobSwitchTab('dispatch');
    if (action === 'objects')  return jobSwitchTab('objects');

    // one-shot field actions: run, then hand the screen back
    jobPost('jobAction', { type: action });
    jobClose();
}

/* ------------------------------------------------------------------ */
/* Dispatch — medical request queue                                   */
/* ------------------------------------------------------------------ */
const DISPATCH_STATUS = {
    pending:  { label: 'PENDING',   cls: 'pending' },
    accepted: { label: 'ACCEPTED',  cls: 'accepted' },
    onscene:  { label: 'ON SCENE',  cls: 'onscene' }
};

async function jobLoadDispatch() {
    const host = document.getElementById('job-dispatch-list');
    if (!host) return;
    if (!jobState.dispatch.length) {
        host.innerHTML = '<div class="ems-job-empty"><i class="fas fa-satellite-dish"></i><p>Loading requests...</p></div>';
    }

    const res = await jobPost('jobDispatch', {});
    if (!res || res.__error) {
        jobState.dispatchError = (res && res.reason) || 'could not reach the server';
    } else {
        jobState.dispatchError = null;
        jobState.dispatch = res.calls || [];
    }
    jobRenderDispatch();
}

function jobDispatchCard(call, myId) {
    const status = DISPATCH_STATUS[call.status] || DISPATCH_STATUS.pending;
    const mine = Number(call.acceptedBy) === Number(myId) && myId > 0;
    const takenByOther = call.acceptedBy && !mine;

    const meta = [];
    if (call.distance != null) meta.push(`${Math.round(call.distance)}m`);
    const waited = call.waitSeconds != null
        ? Number(call.waitSeconds)
        : (call.time ? Math.max(0, Math.floor(Date.now() / 1000) - Number(call.time)) : null);
    if (waited != null && !Number.isNaN(waited)) {
        meta.push(`waiting ${Math.floor(waited / 60)}m ${String(Math.floor(waited % 60)).padStart(2, '0')}s`);
    }
    if (call.acceptedByName) meta.push(`by ${call.acceptedByName}`);

    const buttons = [];

    if (!call.acceptedBy) {
        buttons.push(`<button class="ems-job-btn primary" onclick="window.jobAcceptCall(${Number(call.src)})"><i class="fas fa-check"></i> Accept</button>`);
    } else if (mine && call.status === 'accepted') {
        buttons.push(`<button class="ems-job-btn primary" onclick="window.jobMarkCall(${Number(call.src)}, 'onscene')"><i class="fas fa-location-dot"></i> On scene</button>`);
    } else if (mine && call.status === 'onscene') {
        buttons.push(`<button class="ems-job-btn primary" onclick="window.jobCompleteCall(${Number(call.src)})"><i class="fas fa-flag-checkered"></i> Complete</button>`);
    }

    if (mine) {
        buttons.push(`<button class="ems-job-btn danger" onclick="window.jobCancelCall(${Number(call.src)})"><i class="fas fa-xmark"></i> Cancel</button>`);
    }

    return `
        <div class="ems-job-card">
            <div class="ems-job-card-head">
                <span class="ems-job-dot ${status.cls}"></span>
                <strong>${esc(call.name)}</strong>
                <span class="ems-job-pill">#${Number(call.src)}</span>
                <span class="ems-job-status ${status.cls}">${status.label}</span>
            </div>
            <div class="ems-job-card-meta">${esc(meta.join('  ·  '))}${takenByOther ? '  ·  taken' : ''}</div>
            <div class="ems-job-card-actions">${buttons.join('') || '<span class="ems-job-card-meta">Waiting for the assigned medic…</span>'}</div>
        </div>`;
}

function jobRenderDispatch() {
    const host = document.getElementById('job-dispatch-list');
    if (!host) return;

    if (jobState.dispatchError) {
        host.innerHTML = `
            <div class="ems-job-error">
                <strong><i class="fas fa-triangle-exclamation"></i> Requests could not be loaded</strong>
                <span>${esc(jobState.dispatchError)}</span>
                <button class="ems-job-btn ghost" onclick="window.jobLoadDispatch()"><i class="fas fa-rotate"></i> Try again</button>
            </div>`;
        return;
    }

    if (!jobState.dispatch.length) {
        host.innerHTML = `<div class="ems-job-empty"><i class="fas fa-satellite-dish"></i><p>STATION CLEAR</p><span>No active medical requests right now</span></div>`;
        return;
    }

    host.innerHTML = `
        <div class="ems-job-list">
            ${jobState.dispatch.map(c => jobDispatchCard(c, jobState.myId)).join('')}
        </div>
        <button class="ems-job-btn ghost wide" onclick="window.jobLoadDispatch()"><i class="fas fa-rotate"></i> Refresh</button>`;
}

function jobAcceptCall(src) {
    if (jobState.busy) return;
    jobState.busy = true;
    jobPost('jobAccept', { src: Number(src) }).then(() => {
        jobState.busy = false;
        // stay in the queue: the card should flip to ACCEPTED straight away
        setTimeout(() => jobLoadDispatch(), 250);
    });
}

function jobMarkCall(src, state) {
    jobPost('jobMark', { src: Number(src), state: state || 'onscene' });
    jobLoadDispatch();
}

function jobCompleteCall(src) {
    jobPost('jobComplete', { src: Number(src) });
    jobLoadDispatch();
}

function jobCancelCall(src) {
    jobPost('jobCancel', { src: Number(src) });
    jobLoadDispatch();
}

/* ------------------------------------------------------------------ */
/* Objects                                                            */
/* ------------------------------------------------------------------ */
function jobRenderObjects() {
    const host = document.getElementById('job-objects-list');
    if (!host) return;

    if (!jobState.objects.length) {
        host.innerHTML = `<div class="ems-job-empty"><i class="fas fa-cube"></i><p>No objects configured</p></div>`;
        return;
    }

    host.innerHTML = `
        <div class="ems-job-list">
            ${jobState.objects.map((o, i) => `
                <div class="ems-job-card clickable" onclick="window.jobSpawnObject(${i})">
                    <div class="ems-job-card-head">
                        <i class="fas ${o.icon || 'fa-cube'}"></i>
                        <strong>${esc(o.label)}</strong>
                    </div>
                </div>`).join('')}
        </div>
        <button class="ems-job-btn danger wide" onclick="window.jobAction('clear_objects')"><i class="fas fa-trash"></i> Remove my objects</button>`;
}

function jobSpawnObject(index) {
    if (!jobState.objects[index]) return;
    jobPost('jobAction', { type: 'spawn_object', index });
    jobClose();
}

/* ------------------------------------------------------------------ */
/* Poses                                                              */
/* ------------------------------------------------------------------ */
function jobRenderPoses() {
    const host = document.getElementById('job-poses-grid');
    if (!host) return;

    if (!jobState.poses.length) {
        host.innerHTML = `<div class="ems-job-empty"><i class="fas fa-person-running"></i><p>No poses configured</p></div>`;
        return;
    }

    host.innerHTML = jobState.poses.map((p, i) => `
        <div class="pose-grid-item" onclick="window.jobPlayPose(${i})">
            <i class="fas ${p.icon || 'fa-person'}"></i>
            <span>${esc(p.label)}</span>
        </div>`).join('');
}

function jobPlayPose(index) {
    if (!jobState.poses[index]) return;
    jobPost('jobAction', { type: 'play_pose', index });
    jobClose();
}

/* ------------------------------------------------------------------ */
/* Radio (placeholder, off by default)                                */
/* ------------------------------------------------------------------ */
function jobRenderRadio() {
    const host = document.getElementById('job-radio-panel');
    if (!host) return;
    host.innerHTML = `
        <div class="ems-job-empty">
            <i class="fas fa-walkie-talkie"></i>
            <p>Radio channels</p>
            <span>Enable a frequency system and turn this tab on in Config.JobMenu.tabs.</span>
        </div>`;
}

/* ------------------------------------------------------------------ */
/* Open / close                                                       */
/* ------------------------------------------------------------------ */
function jobOpen(payload) {
    const container = document.getElementById('officer-menu-container');
    if (!container || !payload) return;

    jobState.open = true;
    jobState.playerName = payload.playerName || '';
    jobState.rankLabel = payload.rankLabel || '';
    jobState.myId = Number(payload.myId) || 0;

    if (payload.tabs) {
        Object.keys(payload.tabs).forEach(k => { jobState.tabs[k] = payload.tabs[k] !== false; });
    }
    jobState.poses = payload.poses || [];
    jobState.objects = payload.objects || [];
    jobState.dispatch = payload.calls || [];

    container.classList.add('visible');
    container.style.display = 'flex';

    jobRenderTabs();
    jobRenderHex();
    jobRenderPoses();
    jobRenderObjects();

    const firstEnabled = JOB_TAB_DEFS.find(t => jobState.tabs[t.key] !== false);
    jobSwitchTab(firstEnabled ? firstEnabled.key : 'interaction');
}

/* Hide only — Lua asked us to close, do not post back (loop guard) */
function jobHide() {
    const container = document.getElementById('officer-menu-container');
    if (container) {
        container.classList.remove('visible');
        container.style.display = 'none';
    }
    jobState.open = false;
}

function jobClose() {
    if (!jobState.open) { jobHide(); return; }
    jobHide();
    jobPost('jobClose', {});
}

window.jobAction = jobAction;
window.jobSwitchTab = jobSwitchTab;
window.jobLoadDispatch = jobLoadDispatch;
window.jobAcceptCall = jobAcceptCall;
window.jobMarkCall = jobMarkCall;
window.jobCompleteCall = jobCompleteCall;
window.jobCancelCall = jobCancelCall;
window.jobSpawnObject = jobSpawnObject;
window.jobPlayPose = jobPlayPose;
window.jobClose = jobClose;
window.jobHide = jobHide;
window.closeJobMenu = jobClose;

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'openJobMenu') {
        jobOpen(data);
    } else if (data.action === 'closeJobMenu') {
        jobHide();
    } else if (data.action === 'jobDispatchCalls') {
        jobState.dispatch = data.calls || [];
        if (jobState.tab === 'dispatch' && jobState.open) jobRenderDispatch();
    }
});

window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && jobState.open) jobClose();
});
