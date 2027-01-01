/* =====================================================================
 * EMS BOSS DESKTOP  —  PLT-Departments style (iMac chassis + macOS dock)
 * ---------------------------------------------------------------------
 * Reuses the NUI callbacks already implemented in client/boss.lua:
 *   closeBoss, bossHire, bossPromote, bossDemote, bossFire,
 *   bossWithdraw, bossDeposit, bossUpdateRank, bossCreateNews,
 *   bossGetCurrentOutfit, bossSetRankOutfit, bossPreviewOutfit, bossRefresh
 * Server side is untouched (ESX callbacks in server/main.lua).
 * ===================================================================== */

const EMS_RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'vn_ambulance';

const emsState = {
    open: false,
    data: { employees: [], grades: [], societyMoney: 0, rankOutfits: {}, news: [] },
    playerName: 'Doctor',
    rankLabel: 'EMS',
    jobLabel: 'EMS',
    activeWin: null,
    capturedSkin: null,
    booted: false
};

/* ------------------------------------------------------------------ */
/* Helpers                                                            */
/* ------------------------------------------------------------------ */
async function emsPost(name, body = {}) {
    try {
        const res = await fetch(`https://${EMS_RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(body)
        });
        return await res.json();
    } catch (e) {
        return { ok: false };
    }
}

const emsMoney = (n) => Number(n || 0).toLocaleString('en-US');
const emsEsc = (s) => String(s == null ? '' : s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

function emsToast(message, kind = 'info') {
    if (!message) return;
    let host = document.getElementById('ems-toast-host');
    if (!host) {
        host = document.createElement('div');
        host.id = 'ems-toast-host';
        document.getElementById('boss-menu-container')?.appendChild(host);
    }
    const el = document.createElement('div');
    el.className = `ems-toast ${kind}`;
    el.textContent = message;
    host.appendChild(el);
    setTimeout(() => el.classList.add('out'), 2600);
    setTimeout(() => el.remove(), 3200);
}

function emsGradeLabel(grade) {
    const g = (emsState.data.grades || []).find(x => Number(x.grade) === Number(grade));
    return (g && (g.label || g.name)) || `Grade ${grade}`;
}

function emsGradeSalary(grade) {
    const g = (emsState.data.grades || []).find(x => Number(x.grade) === Number(grade));
    return Number(g && g.salary) || 0;
}

/* ------------------------------------------------------------------ */
/* Boot / scale / clock                                               */
/* ------------------------------------------------------------------ */
function emsScaleChassis() {
    const chassis = document.getElementById('ems-mac-chassis');
    if (!chassis) return;
    const scale = Math.min(window.innerWidth / 1728, window.innerHeight / 972) * 0.98;
    chassis.style.setProperty('--ui-scale', scale.toFixed(4));
}

function emsBoot() {
    const boot = document.getElementById('ems-boot');
    if (!boot) return;
    boot.classList.remove('hidden');
    boot.style.display = 'flex';
    setTimeout(() => {
        boot.classList.add('hidden');
        boot.style.display = 'none';
        emsState.booted = true;
    }, 1150);
}

/* ------------------------------------------------------------------ */
/* Dock                                                               */
/* ------------------------------------------------------------------ */
const EMS_DOCK = [
    { key: 'personnel', label: 'Personnel', icon: 'fa-users',           color: 'linear-gradient(135deg,#64d2ff,#0a84ff)' },
    { key: 'ranks',     label: 'Ranks',     icon: 'fa-ranking-star',    color: 'linear-gradient(135deg,#ffd60a,#ff9f0a)' },
    { key: 'treasury',  label: 'Treasury',  icon: 'fa-vault',           color: 'linear-gradient(135deg,#32d74b,#0f9d3a)' },
    { key: 'outfits',   label: 'Outfits',   icon: 'fa-shirt',           color: 'linear-gradient(135deg,#bf5af2,#7d3cf5)' },
    { key: 'news',      label: 'Bulletin',  icon: 'fa-bullhorn',        color: 'linear-gradient(135deg,#ff9f0a,#ff453a)' }
];

function emsRenderDock() {
    const dock = document.getElementById('ems-mac-dock');
    if (!dock) return;
    dock.innerHTML = EMS_DOCK.map(item => `
        <div class="dock-item" data-dock="${item.key}" onclick="window.emsOpenWin('${item.key}')" title="${item.label}">
            <div class="dock-icon" style="background:${item.color};border-radius:14px;display:flex;align-items:center;justify-content:center;">
                <i class="fas ${item.icon}" style="color:#fff;font-size:30px;"></i>
            </div>
            <div class="dock-label">${item.label}</div>
        </div>
    `).join('') + `
        <div class="dock-separator"></div>
        <div class="dock-item trash" title="Close Desktop" onclick="window.emsCloseDesktop()">
            <div class="dock-icon" style="background:linear-gradient(135deg,#ff6b6b,#c0392b);border-radius:14px;display:flex;align-items:center;justify-content:center;">
                <i class="fas fa-power-off" style="color:#fff;font-size:28px;"></i>
            </div>
            <div class="dock-label">Close</div>
        </div>`;
}

/* ------------------------------------------------------------------ */
/* Windows                                                            */
/* ------------------------------------------------------------------ */
const EMS_WIN_TITLES = {
    personnel: 'Personnel',
    ranks: 'Ranks',
    treasury: 'Treasury',
    outfits: 'Outfits',
    news: 'Bulletin'
};

function emsOpenWin(key) {
    document.querySelectorAll('#boss-menu-container .mac-window').forEach(w => {
        w.classList.add('hidden');
        w.style.display = 'none';
    });
    const win = document.getElementById('mac-window-' + key);
    if (!win) return;
    win.classList.remove('hidden');
    win.style.display = 'flex';
    win.style.zIndex = ++emsZ;
    emsState.activeWin = key;

    const appName = document.getElementById('ems-active-app');
    if (appName) appName.textContent = EMS_WIN_TITLES[key] || 'Desktop';

    document.querySelectorAll('#ems-mac-dock .dock-item').forEach(d => {
        d.classList.toggle('app-open', d.dataset.dock === key);
    });

    emsRender(key);
}

function emsCloseWin(key) {
    const win = document.getElementById('mac-window-' + key);
    if (win) { win.classList.add('hidden'); win.style.display = 'none'; }
    if (emsState.activeWin === key) {
        emsState.activeWin = null;
        const appName = document.getElementById('ems-active-app');
        if (appName) appName.textContent = 'Desktop';
        document.querySelectorAll('#ems-mac-dock .dock-item').forEach(d => d.classList.remove('app-open'));
    }
}

function emsCloseDesktop() {
    emsPost('closeBoss', {});
    emsHide();
}

let emsZ = 50;

/* Draggable windows (same feel as plt) */
function emsInitDrag() {
    document.querySelectorAll('#boss-menu-container .mac-window').forEach(win => {
        const header = win.querySelector('.win-header');
        if (!header || header.dataset.dragBound) return;
        header.dataset.dragBound = '1';
        let dragging = false, sx = 0, sy = 0, ox = 0, oy = 0;

        header.addEventListener('mousedown', (e) => {
            if (e.target.classList.contains('win-close')) return;
            dragging = true;
            sx = e.clientX; sy = e.clientY;
            ox = parseInt(win.style.left, 10) || win.offsetLeft;
            oy = parseInt(win.style.top, 10) || win.offsetTop;
            win.style.zIndex = ++emsZ;
            e.preventDefault();
        });
        window.addEventListener('mousemove', (e) => {
            if (!dragging) return;
            const scale = parseFloat(getComputedStyle(document.getElementById('ems-mac-chassis')).getPropertyValue('--ui-scale')) || 1;
            win.style.left = Math.max(0, ox + (e.clientX - sx) / scale) + 'px';
            win.style.top = Math.max(20, oy + (e.clientY - sy) / scale) + 'px';
        });
        window.addEventListener('mouseup', () => { dragging = false; });
    });
}

/* ------------------------------------------------------------------ */
/* Renderers                                                          */
/* ------------------------------------------------------------------ */
function emsRender(key) {
    if (key === 'personnel') return emsRenderPersonnel();
    if (key === 'ranks')     return emsRenderRanks();
    if (key === 'treasury')  return emsRenderTreasury();
    if (key === 'outfits')   return emsRenderOutfits();
    if (key === 'news')      return emsRenderNews();
}

/* ---------------- Personnel ---------------- */
function emsRenderPersonnel() {
    const host = document.getElementById('ems-app-personnel');
    if (!host) return;

    const employees = emsState.data.employees || [];
    const online = employees.filter(e => e.online).length;
    const onDuty = employees.filter(e => e.duty).length;
    const query = (emsState.search || '').toLowerCase();

    const rows = employees
        .filter(e => !query || String(e.name || '').toLowerCase().includes(query) || String(e.identifier || '').toLowerCase().includes(query))
        .sort((a, b) => Number(b.grade) - Number(a.grade))
        .map(e => `
            <div class="ems-row">
                <div class="ems-row-main">
                    <div class="ems-avatar ${e.online ? 'on' : 'off'}"><i class="fas fa-user-md"></i></div>
                    <div class="ems-row-text">
                        <div class="ems-row-name">${emsEsc(e.name)}
                            <span class="status-tag ${e.online ? 'success' : 'error'}">${e.online ? 'ONLINE' : 'OFFLINE'}</span>
                            ${e.duty ? '<span class="status-tag success">ON DUTY</span>' : ''}
                        </div>
                        <div class="ems-row-sub">${emsEsc(emsGradeLabel(e.grade))} &middot; ${emsEsc(String(e.identifier || '').slice(-6))}</div>
                    </div>
                </div>
                <div class="ems-row-actions">
                    <button class="ems-btn ghost" onclick="window.emsPromote('${emsEsc(e.identifier)}')" title="Promote"><i class="fas fa-arrow-up"></i></button>
                    <button class="ems-btn ghost" onclick="window.emsDemote('${emsEsc(e.identifier)}')" title="Demote"><i class="fas fa-arrow-down"></i></button>
                    <button class="ems-btn danger" onclick="window.emsFire('${emsEsc(e.identifier)}')" title="Fire"><i class="fas fa-user-slash"></i></button>
                </div>
            </div>`).join('');

    const gradeOptions = (emsState.data.grades || [])
        .map(g => `<option value="${g.grade}">${emsEsc(g.label || g.name || ('Grade ' + g.grade))}</option>`).join('');

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-stats">
                <div class="ems-stat"><span>Employees</span><strong>${employees.length}</strong></div>
                <div class="ems-stat"><span>Online</span><strong>${online}</strong></div>
                <div class="ems-stat"><span>On Duty</span><strong>${onDuty}</strong></div>
                <div class="ems-stat"><span>Treasury</span><strong>$${emsMoney(emsState.data.societyMoney)}</strong></div>
            </div>

            <div class="ems-toolbar">
                <div class="ems-search"><i class="fas fa-search"></i>
                    <input type="text" id="ems-search-input" placeholder="Search employees..." value="${emsEsc(emsState.search || '')}">
                </div>
                <button class="ems-btn ghost" onclick="window.emsRefresh()"><i class="fas fa-rotate"></i> Refresh</button>
            </div>

            <div class="ems-scroll">${rows || '<div class="ems-empty"><i class="fas fa-user-slash"></i><p>No employees found</p></div>'}</div>

            <div class="ems-hire">
                <div class="ems-hire-title"><i class="fas fa-user-plus"></i> Hire player</div>
                <div class="ems-hire-form">
                    <input type="number" id="ems-hire-id" class="ems-input" placeholder="Player ID" min="1">
                    <select id="ems-hire-grade" class="ems-input">${gradeOptions}</select>
                    <button class="ems-btn primary" onclick="window.emsHire()">Hire</button>
                </div>
            </div>
        </div>`;

    const search = document.getElementById('ems-search-input');
    if (search) {
        search.addEventListener('input', () => {
            const pos = search.selectionStart;
            emsState.search = search.value;
            emsRenderPersonnel();
            const again = document.getElementById('ems-search-input');
            if (again) { again.focus(); again.setSelectionRange(pos, pos); }
        });
    }
}

/* ---------------- Ranks ---------------- */
function emsRenderRanks() {
    const host = document.getElementById('ems-app-ranks');
    if (!host) return;

    const employees = emsState.data.employees || [];
    const rows = (emsState.data.grades || []).map(g => {
        const count = employees.filter(e => Number(e.grade) === Number(g.grade)).length;
        return `
            <div class="ems-row">
                <div class="ems-row-main">
                    <div class="ems-rank-badge">${g.grade}</div>
                    <div class="ems-row-text">
                        <div class="ems-row-name">${emsEsc(g.label || g.name || ('Grade ' + g.grade))}</div>
                        <div class="ems-row-sub">${count} member(s) &middot; salary $${emsMoney(g.salary)}</div>
                    </div>
                </div>
                <div class="ems-row-actions">
                    <input type="text" class="ems-input sm" id="ems-rank-label-${g.grade}" value="${emsEsc(g.label || '')}" placeholder="Rank label">
                    <button class="ems-btn primary sm" onclick="window.emsSaveRank(${g.grade})"><i class="fas fa-check"></i></button>
                </div>
            </div>`;
    }).join('');

    const payroll = employees.reduce((sum, e) => sum + emsGradeSalary(e.grade), 0);

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-stats">
                <div class="ems-stat"><span>Ranks</span><strong>${(emsState.data.grades || []).length}</strong></div>
                <div class="ems-stat"><span>Monthly payroll</span><strong>$${emsMoney(payroll)}</strong></div>
            </div>
            <div class="ems-scroll">${rows || '<div class="ems-empty"><p>No ranks configured</p></div>'}</div>
            <div class="ems-note"><i class="fas fa-circle-info"></i> Salary values come from the <b>job_grades</b> table. Labels are editable here.</div>
        </div>`;
}

/* ---------------- Treasury ---------------- */
function emsRenderTreasury() {
    const host = document.getElementById('ems-app-treasury');
    if (!host) return;

    const balance = Number(emsState.data.societyMoney) || 0;
    const employees = emsState.data.employees || [];
    const payroll = employees.reduce((sum, e) => sum + emsGradeSalary(e.grade), 0);

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-balance">
                <span>SOCIETY TREASURY</span>
                <strong>$${emsMoney(balance)}</strong>
                <small>${payroll > 0 ? `Monthly payroll: $${emsMoney(payroll)}` : 'No payroll configured'}</small>
            </div>

            <div class="ems-finance-grid">
                <div class="ems-finance-card">
                    <div class="ems-finance-title"><i class="fas fa-arrow-down"></i> Deposit</div>
                    <input type="number" id="ems-deposit-amount" class="ems-input" placeholder="Amount" min="1">
                    <div class="ems-quick">
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('deposit',1000)">$1k</button>
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('deposit',5000)">$5k</button>
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('deposit',25000)">$25k</button>
                    </div>
                    <button class="ems-btn primary" onclick="window.emsTreasury('deposit')">Deposit cash</button>
                </div>

                <div class="ems-finance-card">
                    <div class="ems-finance-title"><i class="fas fa-arrow-up"></i> Withdraw</div>
                    <input type="number" id="ems-withdraw-amount" class="ems-input" placeholder="Amount" min="1">
                    <div class="ems-quick">
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('withdraw',1000)">$1k</button>
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('withdraw',5000)">$5k</button>
                        <button class="ems-btn ghost sm" onclick="window.emsQuick('withdraw',25000)">$25k</button>
                    </div>
                    <button class="ems-btn danger" onclick="window.emsTreasury('withdraw')">Withdraw cash</button>
                </div>
            </div>

            <div class="ems-note"><i class="fas fa-shield-halved"></i> Every movement is validated server-side and requires boss grade.</div>
        </div>`;
}

/* ---------------- Outfits ---------------- */
function emsRenderOutfits() {
    const host = document.getElementById('ems-app-outfits');
    if (!host) return;

    const outfits = emsState.data.rankOutfits || {};
    const rows = (emsState.data.grades || []).map(g => {
        const saved = outfits[g.grade] || outfits[String(g.grade)];
        return `
            <div class="ems-row">
                <div class="ems-row-main">
                    <div class="ems-rank-badge">${g.grade}</div>
                    <div class="ems-row-text">
                        <div class="ems-row-name">${emsEsc(g.label || g.name || ('Grade ' + g.grade))}</div>
                        <div class="ems-row-sub">
                            <span class="status-tag ${saved ? 'success' : 'error'}">${saved ? 'OUTFIT SAVED' : 'NO OUTFIT'}</span>
                        </div>
                    </div>
                </div>
                <div class="ems-row-actions">
                    <button class="ems-btn ghost sm" onclick="window.emsPreviewOutfit(${g.grade})"><i class="fas fa-eye"></i></button>
                    <button class="ems-btn primary sm" onclick="window.emsSaveOutfit(${g.grade})"><i class="fas fa-floppy-disk"></i> Save my outfit</button>
                </div>
            </div>`;
    }).join('');

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-note"><i class="fas fa-shirt"></i> Wear the outfit you want, then press <b>Save my outfit</b> on the rank row.</div>
            <div class="ems-scroll">${rows || '<div class="ems-empty"><p>No ranks configured</p></div>'}</div>
        </div>`;
}

/* ---------------- News ---------------- */
function emsRenderNews() {
    const host = document.getElementById('ems-app-news');
    if (!host) return;

    const news = emsState.data.news || [];
    const items = news.map(n => `
        <div class="ems-news-item">
            <div class="ems-news-title">${emsEsc(n.title || 'Untitled')}</div>
            <div class="ems-news-meta">${emsEsc(n.author || 'Management')} &middot; ${emsEsc(n.date || '')}</div>
            <div class="ems-news-body">${emsEsc(n.content || '')}</div>
        </div>`).join('');

    host.innerHTML = `
        <div class="ems-app-body">
            <div class="ems-compose">
                <input type="text" id="ems-news-title" class="ems-input" placeholder="Announcement title" maxlength="80">
                <textarea id="ems-news-body" class="ems-input" rows="3" placeholder="Message to the whole department..." maxlength="800"></textarea>
                <button class="ems-btn primary" onclick="window.emsCreateNews()"><i class="fas fa-bullhorn"></i> Publish</button>
            </div>
            <div class="ems-scroll">${items || '<div class="ems-empty"><i class="fas fa-envelope-open"></i><p>No announcements yet</p></div>'}</div>
        </div>`;
}

/* ------------------------------------------------------------------ */
/* Actions (all validated again on the client + server)               */
/* ------------------------------------------------------------------ */
const emsIdentifierSafe = (id) => String(id || '').replace(/[^A-Za-z0-9:_\-]/g, '');

function emsPromote(id) { emsPost('bossPromote', { identifier: emsIdentifierSafe(id) }); }
function emsDemote(id)  { emsPost('bossDemote',  { identifier: emsIdentifierSafe(id) }); }

function emsFire(id) {
    if (!confirm('Fire this employee from EMS?')) return;
    emsPost('bossFire', { identifier: emsIdentifierSafe(id) });
}

function emsHire() {
    const idEl = document.getElementById('ems-hire-id');
    const gradeEl = document.getElementById('ems-hire-grade');
    const targetId = Number(idEl && idEl.value);
    if (!targetId || targetId <= 0) { emsToast('Enter a valid player ID', 'error'); return; }
    emsPost('bossHire', { targetId, grade: Number(gradeEl && gradeEl.value) || 0 });
}

function emsSaveRank(grade) {
    const el = document.getElementById(`ems-rank-label-${grade}`);
    const label = (el && el.value || '').trim();
    if (!label) { emsToast('Rank label cannot be empty', 'error'); return; }
    emsPost('bossUpdateRank', { grade: Number(grade), label });
}

function emsQuick(kind, amount) {
    const el = document.getElementById(kind === 'deposit' ? 'ems-deposit-amount' : 'ems-withdraw-amount');
    if (el) el.value = amount;
}

function emsTreasury(kind) {
    const el = document.getElementById(kind === 'deposit' ? 'ems-deposit-amount' : 'ems-withdraw-amount');
    const amount = Math.floor(Number(el && el.value));
    if (!amount || amount <= 0) { emsToast('Enter a valid amount', 'error'); return; }
    emsPost(kind === 'deposit' ? 'bossDeposit' : 'bossWithdraw', { amount });
}

function emsSaveOutfit(grade) {
    emsPost('bossSetRankOutfit', { grade: Number(grade) });
    emsToast('Capturing your current outfit...', 'info');
}

function emsPreviewOutfit(grade) {
    emsPost('bossPreviewOutfit', { grade: Number(grade) });
}

function emsCreateNews() {
    const title = (document.getElementById('ems-news-title')?.value || '').trim();
    const content = (document.getElementById('ems-news-body')?.value || '').trim();
    if (!title || !content) { emsToast('Title and message are required', 'error'); return; }
    emsPost('bossCreateNews', { title, content });
}

function emsRefresh() { emsPost('bossRefresh', {}); }

/* ------------------------------------------------------------------ */
/* Show / hide                                                        */
/* ------------------------------------------------------------------ */
function emsShow(payload) {
    const container = document.getElementById('boss-menu-container');
    if (!container) return;

    emsState.open = true;
    emsState.playerName = payload.playerName || 'Doctor';
    emsState.rankLabel = payload.rankLabel || 'EMS';
    emsState.jobLabel = payload.jobLabel || 'EMS';
    if (payload.data) emsState.data = Object.assign(emsState.data, payload.data);

    container.style.display = 'flex';
    container.classList.add('visible');
    // plt parity (boss_menu.js startMacBoot): the copied macboss.css sets
    // .macos-desktop { display: none } and plt reveals it by setting
    // display:flex on open. emsShow never did that, so the finder bar,
    // dock and every window stayed hidden and the boss menu opened as a
    // blank (black) screen. Reveal the desktop explicitly here.
    const desktop = container.querySelector('.macos-desktop');
    if (desktop) desktop.style.display = 'flex';
    emsScaleChassis();
    emsRenderDock();
    emsInitDrag();
    emsBoot();
    // render the first app immediately (it sits behind the boot animation)
    emsOpenWin(emsState.activeWin || 'personnel');
}

function emsHide() {
    const container = document.getElementById('boss-menu-container');
    if (container) container.style.display = 'none';
    emsState.open = false;
    emsState.activeWin = null;
}

function emsUpdateData(data) {
    if (data) emsState.data = Object.assign(emsState.data, data);
    if (emsState.activeWin) emsRender(emsState.activeWin);
}

/* ------------------------------------------------------------------ */
/* NUI bridge                                                         */
/* ------------------------------------------------------------------ */
window.emsOpenWin = emsOpenWin;
window.emsCloseWin = emsCloseWin;
window.emsCloseDesktop = emsCloseDesktop;
window.emsPromote = emsPromote;
window.emsDemote = emsDemote;
window.emsFire = emsFire;
window.emsHire = emsHire;
window.emsSaveRank = emsSaveRank;
window.emsQuick = emsQuick;
window.emsTreasury = emsTreasury;
window.emsSaveOutfit = emsSaveOutfit;
window.emsPreviewOutfit = emsPreviewOutfit;
window.emsCreateNews = emsCreateNews;
window.emsRefresh = emsRefresh;

window.addEventListener('message', (event) => {
    const data = event.data || {};

    if (data.action === 'openMacBoss') {
        emsShow(data);
    } else if (data.action === 'updateBossData') {
        emsUpdateData(data.data);
        if (data.data && data.data.hireResult) emsToast(data.data.hireResult, 'info');
    } else if (data.action === 'closeBoss') {
        emsHide();
    } else if (data.action === 'updateClock') {
        const clock = document.getElementById('ems-mac-clock');
        if (clock && data.time) clock.textContent = data.time;
    }
});

window.addEventListener('resize', () => { if (emsState.open) emsScaleChassis(); });
window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && emsState.open) {
        const anyOpen = document.querySelector('#boss-menu-container .mac-window:not(.hidden)');
        if (anyOpen && emsState.activeWin) emsCloseWin(emsState.activeWin);
        else emsCloseDesktop();
    }
});
