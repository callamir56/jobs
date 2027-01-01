// ========================================================
//  Ambulance Boss Menu Desktop JS (Red Medical Theme)
// ========================================================

const RES_BOSS = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'ambulance-job';

async function postBoss(name, data = {}) {
    try {
        const res = await fetch(`https://${RES_BOSS}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(data),
        });
        return await res.json();
    } catch (e) {
        return { success: false, message: 'connection error' };
    }
}

let bossData = {
    employees: [],
    grades: [],
    societyMoney: 0,
    rankOutfits: {},
    news: [],
    currentOutfit: null
};

let currentBossTab = 'members';

const fmtMoney = n => Number(n || 0).toLocaleString('en-US');

// ---------- Open & Close ----------
function openBossMenu(initialData) {
    if (initialData) {
        bossData = Object.assign(bossData, initialData);
    }
    const app = document.getElementById('bossApp');
    if (app) {
        app.classList.remove('hidden');
        app.style.removeProperty('display');
        app.style.display = 'flex';
    }
    switchBossTab('members');
}

function closeBossMenu() {
    const app = document.getElementById('bossApp');
    if (app) {
        app.classList.add('hidden');
        app.style.display = 'none';
    }
    postBoss('closeBoss', {});
}

// ---------- Tab Switching ----------
function switchBossTab(tabName) {
    currentBossTab = tabName;

    // Sidebar items active toggle
    const items = document.querySelectorAll('.boss-sidebar .boss-app-item[data-tab]');
    items.forEach(el => {
        if (el.getAttribute('data-tab') === tabName) {
            el.classList.add('active');
        } else {
            el.classList.remove('active');
        }
    });

    // Windows hidden toggle
    const windows = document.querySelectorAll('.boss-window');
    windows.forEach(w => {
        w.classList.add('hidden');
        w.style.display = 'none';
    });

    const activeWin = document.getElementById(`bossWindow-${tabName}`);
    if (activeWin) {
        activeWin.classList.remove('hidden');
        activeWin.style.removeProperty('display');
        activeWin.style.display = 'flex';
    }

    // Render active tab content
    if (tabName === 'members') renderMembersTab();
    else if (tabName === 'ranks') renderRanksTab();
    else if (tabName === 'money') renderMoneyTab();
    else if (tabName === 'clothing') renderClothingTab();
    else if (tabName === 'news') renderNewsTab();
}

// ---------- 1. Members Tab ----------
function renderMembersTab() {
    const container = document.getElementById('bossMembersList');
    if (!container) return;

    const total = bossData.employees ? bossData.employees.length : 0;
    const online = (bossData.employees || []).filter(e => e.online).length;

    let gradeOptions = '';
    (bossData.grades || []).forEach(g => {
        gradeOptions += `<option value="${g.grade}">${g.label || ('Grade ' + g.grade)} (Grade ${g.grade})</option>`;
    });

    container.innerHTML = `
        <div class="boss-stats">
            <div class="boss-stat">
                <div class="label">Total Employees</div>
                <h3>${total}</h3>
            </div>
            <div class="boss-stat">
                <div class="label">Online Staff</div>
                <h3>${online}</h3>
            </div>
            <div class="boss-stat">
                <div class="label">Society Treasury</div>
                <h3>$${fmtMoney(bossData.societyMoney)}</h3>
            </div>
        </div>

        <div class="boss-bar-row">
            <div style="display:flex; gap:8px; flex:1; min-width:280px;">
                <input type="number" id="bossHireIdInput" class="boss-input" placeholder="Player Server ID (e.g. 1)..." min="1" style="flex:1;">
                <select id="bossHireGradeSelect" class="boss-input" style="flex:1.2; background:#1c222d; cursor:pointer;">
                    ${gradeOptions || '<option value="0">Recruit (Grade 0)</option>'}
                </select>
                <button class="boss-btn primary" onclick="onBossHireClick()">
                    <i class="fas fa-user-plus"></i> Hire
                </button>
            </div>
            <div style="flex:1; min-width:200px;">
                <input type="text" id="bossMemberSearchInput" class="boss-input" placeholder="Search members by name..." oninput="filterMembersTable()">
            </div>
        </div>

        <div class="boss-table-container" style="margin-top:10px;">
            <table class="boss-table" id="bossEmployeesTable">
                <thead>
                    <tr>
                        <th>Employee</th>
                        <th>Rank / Grade</th>
                        <th>Status</th>
                        <th style="text-align:right;">Actions</th>
                    </tr>
                </thead>
                <tbody id="bossEmployeesTbody">
                    ${renderEmployeesRows()}
                </tbody>
            </table>
        </div>
    `;
}

function renderEmployeesRows() {
    const list = bossData.employees || [];
    if (list.length === 0) {
        return `<tr><td colspan="4" style="text-align:center; padding:24px; color:#64748b;">No employees registered yet.</td></tr>`;
    }

    return list.map(emp => {
        const gradeObj = (bossData.grades || []).find(g => Number(g.grade) === Number(emp.grade));
        const gradeLabel = gradeObj ? (gradeObj.label || ('Grade ' + emp.grade)) : ('Grade ' + emp.grade);
        const isOnline = emp.online === true;
        const onlineBadge = isOnline
            ? `<span class="boss-status-badge online"><i class="fas fa-circle" style="font-size:8px;"></i> Online</span>`
            : `<span class="boss-status-badge offline"><i class="fas fa-circle" style="font-size:8px;"></i> Offline</span>`;

        return `
            <tr data-name="${(emp.name || '').toLowerCase()}" data-id="${emp.identifier}">
                <td>
                    <div style="font-weight:700; color:#f8fafc;">${emp.name || 'Citizen'}</div>
                    <div style="font-size:11px; color:#64748b;">${emp.identifier ? emp.identifier.substring(0, 24) + '...' : ''}</div>
                </td>
                <td>
                    <span class="grade-badge">${gradeLabel} (${emp.grade})</span>
                </td>
                <td>
                    ${onlineBadge}
                </td>
                <td style="text-align:right;">
                    <div style="display:inline-flex; gap:6px;">
                        <button class="boss-btn secondary sm" onclick="onBossPromote('${emp.identifier}')" title="Promote">
                            <i class="fas fa-arrow-up"></i>
                        </button>
                        <button class="boss-btn secondary sm" onclick="onBossDemote('${emp.identifier}')" title="Demote">
                            <i class="fas fa-arrow-down"></i>
                        </button>
                        <button class="boss-btn danger sm" onclick="onBossFire('${emp.identifier}', '${(emp.name || 'Employee').replace(/'/g, "\\'")}')" title="Fire">
                            <i class="fas fa-user-xmark"></i> Fire
                        </button>
                    </div>
                </td>
            </tr>
        `;
    }).join('');
}

function filterMembersTable() {
    const query = (document.getElementById('bossMemberSearchInput')?.value || '').toLowerCase().trim();
    const rows = document.querySelectorAll('#bossEmployeesTbody tr[data-name]');
    rows.forEach(r => {
        const name = r.getAttribute('data-name') || '';
        r.style.display = (!query || name.includes(query)) ? '' : 'none';
    });
}

function onBossHireClick() {
    const idInp = document.getElementById('bossHireIdInput');
    const gradeInp = document.getElementById('bossHireGradeSelect');
    if (!idInp || !idInp.value) return;

    const targetId = parseInt(idInp.value);
    const grade = gradeInp ? parseInt(gradeInp.value) : 0;

    if (isNaN(targetId) || targetId <= 0) return;

    postBoss('bossHire', { targetId, grade });
    idInp.value = '';
}

function onBossPromote(identifier) {
    postBoss('bossPromote', { identifier });
}

function onBossDemote(identifier) {
    postBoss('bossDemote', { identifier });
}

function onBossFire(identifier, name) {
    if (confirm(`Are you sure you want to fire ${name}?`)) {
        postBoss('bossFire', { identifier });
    }
}

// ---------- 2. Ranks Tab ----------
function renderRanksTab() {
    const container = document.getElementById('bossRanksList');
    if (!container) return;

    const grades = bossData.grades || [];

    const rows = grades.map(g => {
        return `
            <tr>
                <td><span class="grade-badge">Grade ${g.grade}</span></td>
                <td style="color:#94a3b8; font-weight:600;">${g.name || '—'}</td>
                <td>
                    <input type="text" id="rankLabelInput_${g.grade}" class="boss-input" value="${g.label || ''}" style="max-width:240px; padding:6px 10px;">
                </td>
                <td style="text-align:right;">
                    <button class="boss-btn primary sm" onclick="onSaveRankLabel(${g.grade})">
                        <i class="fas fa-check"></i> Save Label
                    </button>
                </td>
            </tr>
        `;
    }).join('');

    container.innerHTML = `
        <p style="font-size:12px; color:#94a3b8; margin:0 0 12px 0;">Configure organizational rank titles and labels for hospital staff.</p>
        <div class="boss-table-container">
            <table class="boss-table">
                <thead>
                    <tr>
                        <th>Grade Level</th>
                        <th>System Key</th>
                        <th>Display Label</th>
                        <th style="text-align:right;">Actions</th>
                    </tr>
                </thead>
                <tbody>
                    ${rows || '<tr><td colspan="4" style="text-align:center; padding:20px; color:#64748b;">No ranks available.</td></tr>'}
                </tbody>
            </table>
        </div>
    `;
}

function onSaveRankLabel(grade) {
    const input = document.getElementById(`rankLabelInput_${grade}`);
    if (!input) return;
    const label = input.value.trim();
    if (!label) return;

    postBoss('bossUpdateRank', { grade: Number(grade), label });
}

// ---------- 3. Society Money Tab ----------
function renderMoneyTab() {
    const container = document.getElementById('bossMoneyInfo');
    if (!container) return;

    container.innerHTML = `
        <div class="boss-money-card">
            <div class="money-label">Hospital Society Account Balance</div>
            <div class="money-value boss-money-value" id="bossSocietyMoneyDigits">$${fmtMoney(bossData.societyMoney)}</div>
            <div style="font-size:11px; color:#64748b;">Permanent database storage • Pocket cash deposit/withdraw</div>
        </div>

        <div style="max-width:540px; margin:0 auto; width:100%; display:flex; flex-direction:column; gap:12px;">
            <div class="boss-money-chips">
                <button class="boss-money-chip" onclick="setMoneyInputVal(5000)">$5,000</button>
                <button class="boss-money-chip" onclick="setMoneyInputVal(10000)">$10,000</button>
                <button class="boss-money-chip" onclick="setMoneyInputVal(50000)">$50,000</button>
                <button class="boss-money-chip" onclick="setMoneyInputVal(100000)">$100,000</button>
            </div>

            <div>
                <input type="number" id="bossMoneyAmountInput" class="boss-input" placeholder="Enter amount ($)..." min="1" style="font-size:16px; text-align:center; font-weight:700;">
            </div>

            <div style="display:flex; gap:10px;">
                <button class="boss-btn primary" onclick="onDepositMoneyClick()" style="flex:1; justify-content:center; padding:12px;">
                    <i class="fas fa-arrow-down"></i> Deposit Pocket Cash
                </button>
                <button class="boss-btn secondary" onclick="onWithdrawMoneyClick()" style="flex:1; justify-content:center; padding:12px;">
                    <i class="fas fa-arrow-up"></i> Withdraw to Pocket
                </button>
            </div>
        </div>
    `;
}

function setMoneyInputVal(amt) {
    const inp = document.getElementById('bossMoneyAmountInput');
    if (inp) inp.value = amt;
}

function onDepositMoneyClick() {
    const inp = document.getElementById('bossMoneyAmountInput');
    if (!inp || !inp.value) return;
    const amount = parseInt(inp.value);
    if (isNaN(amount) || amount <= 0) return;

    postBoss('bossDeposit', { amount });
    inp.value = '';
}

function onWithdrawMoneyClick() {
    const inp = document.getElementById('bossMoneyAmountInput');
    if (!inp || !inp.value) return;
    const amount = parseInt(inp.value);
    if (isNaN(amount) || amount <= 0) return;

    postBoss('bossWithdraw', { amount });
    inp.value = '';
}

// ---------- 4. Rank Clothing Outfits Tab ----------
function renderClothingTab() {
    const container = document.getElementById('bossClothingList');
    if (!container) return;

    const grades = bossData.grades || [];
    const hasSkin = bossData.currentOutfit != null;

    const cards = grades.map(g => {
        return `
            <div class="boss-clothing-card">
                <div>
                    <span class="grade-badge" style="margin-right:8px;">Grade ${g.grade}</span>
                    <strong style="color:#f8fafc;">${g.label || ('Grade ' + g.grade)}</strong>
                </div>
                <div style="display:flex; gap:8px;">
                    <button class="boss-btn secondary sm" onclick="onPreviewOutfit(${g.grade})">
                        <i class="fas fa-eye"></i> Preview
                    </button>
                    <button class="boss-btn primary sm" onclick="onSetRankOutfit(${g.grade})">
                        <i class="fas fa-floppy-disk"></i> Save Current Outfit
                    </button>
                </div>
            </div>
        `;
    }).join('');

    container.innerHTML = `
        <div style="background:rgba(255,255,255,0.03); border:1px solid rgba(255,255,255,0.06); border-radius:10px; padding:16px; display:flex; align-items:center; justify-content:space-between;">
            <div>
                <div style="font-weight:700; color:#f8fafc; font-size:14px;"><i class="fas fa-camera" style="color:#ef4444; margin-right:6px;"></i> Step 1: Capture Current Player Outfit</div>
                <div style="font-size:12px; color:#94a3b8; margin-top:3px;">
                    ${hasSkin ? '<span style="color:#4ade80;">Outfit Captured! You can now assign it to any rank below.</span>' : 'Put on the medical uniform you want, then click Capture.'}
                </div>
            </div>
            <button class="boss-btn primary" onclick="onCaptureCurrentOutfit()">
                <i class="fas fa-camera"></i> Capture Outfit
            </button>
        </div>

        <div style="display:flex; flex-direction:column; gap:10px; margin-top:8px;">
            ${cards || '<p style="color:#64748b;">No ranks available.</p>'}
        </div>
    `;
}

function onCaptureCurrentOutfit() {
    postBoss('bossGetCurrentOutfit', {});
}

function onSetRankOutfit(grade) {
    postBoss('bossSetRankOutfit', { grade: Number(grade) });
}

function onPreviewOutfit(grade) {
    postBoss('bossPreviewOutfit', { grade: Number(grade) });
}

// ---------- 5. News Tab ----------
function renderNewsTab() {
    const container = document.getElementById('bossNewsList');
    if (!container) return;

    const newsList = bossData.news || [];

    const newsHtml = newsList.map(item => {
        return `
            <div class="boss-news-item">
                <div class="boss-news-header">
                    <span class="boss-news-title"><i class="fas fa-bullhorn" style="color:#ef4444; margin-right:6px;"></i> ${item.title || 'Announcement'}</span>
                    <span class="boss-news-date">${item.date || 'Recent'}</span>
                </div>
                <div class="boss-news-body">${item.content || ''}</div>
            </div>
        `;
    }).join('');

    container.innerHTML = `
        <div style="background:rgba(255,255,255,0.03); border:1px solid rgba(255,255,255,0.06); border-radius:10px; padding:16px; display:flex; flex-direction:column; gap:12px;">
            <div style="font-weight:700; color:#f8fafc; font-size:14px;"><i class="fas fa-pen" style="color:#ef4444; margin-right:6px;"></i> Post Hospital News / Announcement</div>
            <div>
                <input type="text" id="bossNewsTitleInput" class="boss-input" placeholder="Announcement Title..." maxlength="80">
            </div>
            <div>
                <textarea id="bossNewsContentInput" class="boss-input" placeholder="Type medical bulletin or department message..." rows="3" style="resize:none; height:80px;"></textarea>
            </div>
            <div style="display:flex; justify-content:flex-end;">
                <button class="boss-btn primary" onclick="onCreateNewsClick()">
                    <i class="fas fa-bullhorn"></i> Broadcast News
                </button>
            </div>
        </div>

        <div style="display:flex; flex-direction:column; gap:10px; margin-top:8px;">
            ${newsHtml || '<div style="text-align:center; padding:24px; color:#64748b;">No department news posted yet.</div>'}
        </div>
    `;
}

function onCreateNewsClick() {
    const titleInp = document.getElementById('bossNewsTitleInput');
    const contentInp = document.getElementById('bossNewsContentInput');

    const title = titleInp ? titleInp.value.trim() : '';
    const content = contentInp ? contentInp.value.trim() : '';

    if (!title || !content) return;

    postBoss('bossCreateNews', { title, content });

    if (titleInp) titleInp.value = '';
    if (contentInp) contentInp.value = '';
}

// ---------- Message Handler ----------
window.addEventListener('message', (e) => {
    const d = e.data || {};

    if (d.action === 'openBoss') {
        openBossMenu(d.bossData);
    }

    if (d.action === 'updateBossData') {
        if (d.data) {
            bossData = Object.assign(bossData, d.data);
            if (d.data.societyMoney !== undefined) {
                // Update money display directly if on money tab or members tab
                const statMoney = document.querySelector('.boss-stat:nth-child(3) h3');
                if (statMoney) statMoney.textContent = `$${fmtMoney(bossData.societyMoney)}`;

                const moneyVal = document.querySelector('.boss-money-value');
                if (moneyVal) moneyVal.textContent = `$${fmtMoney(bossData.societyMoney)}`;
            }
            if (currentBossTab === 'members') renderMembersTab();
            else if (currentBossTab === 'ranks') renderRanksTab();
            else if (currentBossTab === 'money') renderMoneyTab();
            else if (currentBossTab === 'clothing') renderClothingTab();
            else if (currentBossTab === 'news') renderNewsTab();
        }
    }

    if (d.action === 'closeBoss') {
        const app = document.getElementById('bossApp');
        if (app) {
            app.classList.add('hidden');
            app.style.display = 'none';
        }
    }

    if (d.action === 'updateClock') {
        const clockEl = document.getElementById('bossClock');
        if (clockEl && d.time) {
            clockEl.textContent = d.time;
        }
    }
});

// ESC Handler
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        const app = document.getElementById('bossApp');
        if (app && !app.classList.contains('hidden') && app.style.display !== 'none') {
            closeBossMenu();
        }
    }
});
