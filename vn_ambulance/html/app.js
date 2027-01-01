// ============================================
//  Ambulance Job | Core Client UI (HUD, Dispatch, Pharmacy)
// ============================================

const RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'ambulance-job';

async function post(name, data = {}) {
    try {
        const res = await fetch(`https://${RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(data),
        });
        return await res.json();
    } catch (e) {
        return { success: false, message: 'connection error' };
    }
}

// In-UI toasts removed on purpose: feedback uses ESX ShowNotification only.

// ---------- Message from Client ----------
window.addEventListener('message', async (e) => {
    const d = e.data || {};

    // Death & Downed Screen Messages
    if (d.action === 'openDeathScreen')   handleDeathOpen(d);
    if (d.action === 'updateDeathScreen') handleDeathUpdate(d);
    if (d.action === 'tickDeathScreen')   handleDeathTick(d);
    if (d.action === 'closeDeathScreen')  handleDeathClose();
    if (d.action === 'distressSent') {
        const tag = document.getElementById('distressStatusTag');
        if (tag) {
            tag.textContent = 'SENT';
            tag.className = 'prompt-badge sent';
        }
    }
    if (d.action === 'distressCooldown') {
        const tag = document.getElementById('distressStatusTag');
        if (tag) {
            tag.textContent = (d.seconds ? d.seconds + 's' : 'COOLDOWN');
            tag.className = 'prompt-badge cooldown';
        }
    }

    // F6 EMS Dispatch System
    if (d.action === 'openDispatch') handleOpenDispatch(d);
    if (d.action === 'updateDispatchList') handleUpdateDispatchList(d);
    if (d.action === 'closeDispatch') closeDispatchModal();

    // Pharmacy System
    if (d.action === 'openPharmacy') handleOpenPharmacy(d);
    if (d.action === 'closePharmacy') closePharmacyModal();
});

// ESC key handler for modals
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        const dispatchModal = document.getElementById('dispatchModal');
        if (dispatchModal && !dispatchModal.classList.contains('hidden') && dispatchModal.style.display !== 'none') {
            closeDispatchModal();
        }
        const pharmacyModal = document.getElementById('pharmacyModal');
        if (pharmacyModal && !pharmacyModal.classList.contains('hidden') && pharmacyModal.style.display !== 'none') {
            closePharmacyModal();
        }
    }
});

// ============================================
//  Death & Downed HUD Logic
// ============================================
function formatTime(sec) {
    sec = Math.max(0, Math.floor(sec || 0));
    const m = Math.floor(sec / 60).toString().padStart(2, '0');
    const s = (sec % 60).toString().padStart(2, '0');
    return `${m}:${s}`;
}

let deathCurrentState = 'NONE';
let deathMaxTimer = 300;

function handleDeathOpen(d) {
    const screen = document.getElementById('deathScreen');
    const badge = document.getElementById('deathStatusBadge');
    const statusText = document.getElementById('deathStatusText');
    const timerDigits = document.getElementById('deathTimerDigits');
    const distressPrompt = document.getElementById('deathDistressPrompt');
    const finishedPrompt = document.getElementById('deathFinishedPrompt');
    const distressTag = document.getElementById('distressStatusTag');
    const downedOverlay = document.getElementById('downedOverlay');
    const finishedOverlay = document.getElementById('finishedOverlay');

    deathCurrentState = d.state || 'DOWNED';
    deathMaxTimer = d.maxTimer || 300;

    if (finishedOverlay) {
        finishedOverlay.classList.add('hidden');
        finishedOverlay.style.display = 'none';
    }

    if (downedOverlay) {
        downedOverlay.classList.remove('hidden');
        downedOverlay.style.display = 'block';
        // Restart red sweep animation
        const sweep = downedOverlay.querySelector('.red-pulse-sweep');
        if (sweep) {
            sweep.style.animation = 'none';
            sweep.offsetHeight; // trigger reflow
            sweep.style.animation = 'redSweepOnce 1.8s cubic-bezier(0.1, 0.9, 0.2, 1) forwards';
        }
    }

    if (screen) {
        screen.classList.remove('hidden');
        screen.style.display = 'block';
    }
    if (badge) badge.className = 'death-badge downed';
    if (statusText) statusText.textContent = 'INCAPACITATED';
    if (timerDigits) timerDigits.textContent = formatTime(d.timer || deathMaxTimer);

    if (distressPrompt) distressPrompt.classList.remove('hidden');
    if (finishedPrompt) finishedPrompt.classList.add('hidden');
    if (distressTag) {
        distressTag.textContent = 'READY';
        distressTag.className = 'prompt-badge';
    }
}

function handleDeathUpdate(d) {
    const badge = document.getElementById('deathStatusBadge');
    const statusText = document.getElementById('deathStatusText');
    const timerDigits = document.getElementById('deathTimerDigits');
    const distressPrompt = document.getElementById('deathDistressPrompt');
    const finishedPrompt = document.getElementById('deathFinishedPrompt');
    const finishedDesc = document.getElementById('finishedDesc');
    const downedOverlay = document.getElementById('downedOverlay');
    const finishedOverlay = document.getElementById('finishedOverlay');

    deathCurrentState = d.state || 'FINISHED';
    deathMaxTimer = d.maxTimer || 600;

    if (downedOverlay) {
        downedOverlay.classList.add('hidden');
        downedOverlay.style.display = 'none';
    }
    if (finishedOverlay) {
        finishedOverlay.classList.remove('hidden');
        finishedOverlay.style.display = 'block';
    }

    if (badge) badge.className = 'death-badge finished';
    if (statusText) statusText.textContent = 'CRITICAL';
    if (timerDigits) timerDigits.textContent = formatTime(d.timer || deathMaxTimer);

    if (distressPrompt) distressPrompt.classList.add('hidden');
    if (finishedPrompt) finishedPrompt.classList.remove('hidden');
    if (finishedDesc) {
        finishedDesc.textContent = 'All controls locked • 10m New Life';
    }
}

function handleDeathTick(d) {
    const timerDigits = document.getElementById('deathTimerDigits');
    if (timerDigits) {
        timerDigits.textContent = formatTime(d.timer || 0);
    }
}

function handleDeathClose() {
    const screen = document.getElementById('deathScreen');
    const downedOverlay = document.getElementById('downedOverlay');
    const finishedOverlay = document.getElementById('finishedOverlay');

    if (downedOverlay) {
        downedOverlay.classList.add('hidden');
        downedOverlay.style.display = 'none';
    }
    if (finishedOverlay) {
        finishedOverlay.classList.add('hidden');
        finishedOverlay.style.display = 'none';
    }

    if (screen) {
        screen.classList.add('hidden');
        screen.style.display = 'none';
    }
    deathCurrentState = 'NONE';
}

// ============================================
//  F6 EMS Dispatch System (Clean & Sleek NUI)
// ============================================
let currentDispatchCalls = [];
let dispatchUserCoords = { x: 0, y: 0, z: 0 };
let myServerId = null;

function handleOpenDispatch(d) {
    const modal = document.getElementById('dispatchModal');
    if (!modal) return;

    currentDispatchCalls = d.calls || [];
    dispatchUserCoords = d.myCoords || { x: 0, y: 0, z: 0 };
    if (d.myServerId != null) myServerId = Number(d.myServerId);

    renderDispatchUI();

    modal.classList.remove('hidden');
    modal.style.display = 'flex';
}

function handleUpdateDispatchList(d) {
    currentDispatchCalls = d.calls || [];
    if (d.myCoords) dispatchUserCoords = d.myCoords;
    if (d.myServerId != null) myServerId = Number(d.myServerId);

    const modal = document.getElementById('dispatchModal');
    if (modal && !modal.classList.contains('hidden') && modal.style.display !== 'none') {
        renderDispatchUI();
    }
}

function closeDispatchModal() {
    const modal = document.getElementById('dispatchModal');
    if (modal) {
        modal.classList.add('hidden');
        modal.style.display = 'none';
    }
    post('closeDispatch', {});
}

function renderDispatchUI() {
    const countEl = document.getElementById('dispatchCallsCount');
    const listEl = document.getElementById('dispatchCallsList');
    const emptyEl = document.getElementById('dispatchEmptyState');

    if (countEl) {
        countEl.textContent = `${currentDispatchCalls.length} Active Distress Calls`;
    }

    if (!currentDispatchCalls || currentDispatchCalls.length === 0) {
        if (listEl) listEl.innerHTML = '';
        if (emptyEl) {
            emptyEl.classList.remove('hidden');
            emptyEl.style.display = 'block';
        }
        return;
    }

    if (emptyEl) {
        emptyEl.classList.add('hidden');
        emptyEl.style.display = 'none';
    }
    if (!listEl) return;

    const now = Math.floor(Date.now() / 1000);

    listEl.innerHTML = currentDispatchCalls.map(c => {
        let dist = 0;
        if (c.coords && c.coords.x) {
            const dx = (dispatchUserCoords.x || 0) - c.coords.x;
            const dy = (dispatchUserCoords.y || 0) - c.coords.y;
            dist = Math.floor(Math.sqrt(dx * dx + dy * dy));
        }

        const elapsed = Math.max(0, now - (c.time || now));
        const timeStr = elapsed < 60 ? `${elapsed}s` : `${Math.floor(elapsed / 60)}m`;

        const isAccepted = c.acceptedBy != null;
        const isAcceptedByMe = isAccepted && (myServerId != null && Number(c.acceptedBy) === myServerId);
        const isAcceptedByOther = isAccepted && !isAcceptedByMe;

        let statusClass = 'pending';
        let statusLabel = 'PENDING';

        if (isAcceptedByMe) {
            statusClass = 'accepted-me';
            statusLabel = 'ACCEPTED (YOU)';
        } else if (isAcceptedByOther) {
            statusClass = 'accepted-other';
            const docName = c.acceptedByName || ('Medic #' + c.acceptedBy);
            statusLabel = `By ${docName}`;
        }

        let acceptBtnHtml = '';
        if (isAcceptedByOther) {
            const docName = c.acceptedByName || ('Medic #' + c.acceptedBy);
            acceptBtnHtml = `
                <button class="dispatch-act-btn locked" disabled title="This call has already been accepted by another medic">
                    By ${docName}
                </button>
            `;
        } else if (isAcceptedByMe) {
            acceptBtnHtml = `
                <button class="dispatch-act-btn accepted-active" onclick="onAcceptDispatchCall(${c.src})">
                    Re-set GPS
                </button>
            `;
        } else {
            acceptBtnHtml = `
                <button class="dispatch-act-btn accept" onclick="onAcceptDispatchCall(${c.src})">
                    Accept (GPS)
                </button>
            `;
        }

        return `
            <div class="dispatch-card" data-src="${c.src}">
                <div class="dispatch-card-left">
                    <div class="dispatch-card-header">
                        <span class="dispatch-id-tag">ID #${c.src}</span>
                        <span class="dispatch-status-tag ${statusClass}">${statusLabel}</span>
                    </div>
                    <div class="dispatch-caller-name">${c.name || 'Citizen'}</div>
                    <div class="dispatch-meta-row">
                        <span>${dist}m</span>
                        <span>⏱ ${timeStr} ago</span>
                    </div>
                </div>
                <div class="dispatch-card-actions">
                    ${acceptBtnHtml}
                    <button class="dispatch-act-btn cancel" onclick="onCancelDispatchCall(${c.src})">
                        Delete
                    </button>
                </div>
            </div>
        `;
    }).join('');
}

function onAcceptDispatchCall(src) {
    // No client-side toast: if the call was already accepted the server
    // replies with an ESX notification (f6_already_accepted).
    post('acceptDistressCall', { src: Number(src) });
    const modal = document.getElementById('dispatchModal');
    if (modal) {
        modal.classList.add('hidden');
        modal.style.display = 'none';
    }
}

function onCancelDispatchCall(src) {
    post('cancelDistressCall', { src: Number(src) });
    currentDispatchCalls = currentDispatchCalls.filter(c => Number(c.src) !== Number(src));
    renderDispatchUI();
}

// Hook up button events
document.addEventListener('DOMContentLoaded', () => {
    const closeBtn = document.getElementById('dispatchCloseBtn');
    if (closeBtn) closeBtn.onclick = closeDispatchModal;

    const clearGpsBtn = document.getElementById('dispatchClearGpsBtn');
    if (clearGpsBtn) clearGpsBtn.onclick = () => {
        post('clearDispatchGps', {});
        const modal = document.getElementById('dispatchModal');
        if (modal) {
            modal.classList.add('hidden');
            modal.style.display = 'none';
        }
    };

    const refreshBtn = document.getElementById('dispatchRefreshBtn');
    if (refreshBtn) refreshBtn.onclick = () => {
        post('refreshDispatch', {});
    };

    const pharmacyCloseBtn = document.getElementById('pharmacyCloseBtn');
    if (pharmacyCloseBtn) pharmacyCloseBtn.onclick = closePharmacyModal;

    const pharmacyCloseBottomBtn = document.getElementById('pharmacyCloseBottomBtn');
    if (pharmacyCloseBottomBtn) pharmacyCloseBottomBtn.onclick = closePharmacyModal;
});

// ============================================
//  Medical Pharmacy System (NUI with Item Images)
// ============================================
let currentPharmacyItems = [];

// Fallback images (real files, no inline data-URIs) if the ox_inventory
// item image isn't available on the server
const PHARMACY_FALLBACK_ICONS = {
    medikit: 'img/medikit.svg',
    bandage: 'img/bandage.svg',
    pill: 'img/pill.svg'
};

function handleOpenPharmacy(d) {
    const modal = document.getElementById('pharmacyModal');
    if (!modal) return;

    currentPharmacyItems = d.items || [];

    const titleEl = document.getElementById('pharmacyTitle');
    const subEl = document.getElementById('pharmacySubtitle');
    const closeBtnTxt = document.getElementById('pharmacyCloseBtnText');

    if (titleEl) titleEl.textContent = 'Hospital Medical Pharmacy';
    if (subEl) subEl.textContent = 'EMS supplies & pharmaceuticals';
    if (closeBtnTxt) closeBtnTxt.textContent = 'Close';

    renderPharmacyGrid();

    modal.classList.remove('hidden');
    modal.style.display = 'flex';
}

function closePharmacyModal() {
    const modal = document.getElementById('pharmacyModal');
    if (modal) {
        modal.classList.add('hidden');
        modal.style.display = 'none';
    }
    post('closePharmacy', {});
}

function renderPharmacyGrid() {
    const grid = document.getElementById('pharmacyGrid');
    if (!grid) return;

    grid.innerHTML = currentPharmacyItems.map(item => {
        const fallback = PHARMACY_FALLBACK_ICONS[item.name] || PHARMACY_FALLBACK_ICONS.medikit;
        const imgSrc = `nui://ox_inventory/web/images/${item.name}.png`;
        const isLocked = item.locked === true;

        return `
            <div class="pharmacy-card ${isLocked ? 'locked' : ''}" data-name="${item.name}">
                <div class="pharmacy-img-wrapper">
                    <img src="${imgSrc}" class="pharmacy-img" alt="${item.name}" onerror="this.onerror=null; this.src='${fallback}';">
                </div>
                <div class="pharmacy-item-title">${item.label || item.name}</div>
                <div class="pharmacy-item-desc">${item.desc || ''}</div>
                <div class="pharmacy-price-badge">$${Number(item.price).toLocaleString()} each</div>

                ${!isLocked ? `
                    <div class="pharmacy-qty-row">
                        <button class="pharmacy-qty-btn" onclick="changePharmacyQty('${item.name}', -1)">-</button>
                        <input type="number" id="qty_${item.name}" class="pharmacy-qty-input" value="1" min="1" max="20" onchange="updatePharmacySubtotal('${item.name}', ${item.price})">
                        <button class="pharmacy-qty-btn" onclick="changePharmacyQty('${item.name}', 1)">+</button>
                    </div>
                    <div class="pharmacy-total-txt" id="subtotal_${item.name}">
                        Total: $${Number(item.price).toLocaleString()}
                    </div>
                    <button class="pharmacy-buy-btn" onclick="onBuyPharmacyItem('${item.name}')">
                        Purchase
                    </button>
                ` : `
                    <button class="pharmacy-buy-btn locked" disabled>
                        Requires Grade ${item.minGrade}
                    </button>
                `}
            </div>
        `;
    }).join('');
}

function changePharmacyQty(name, delta) {
    const input = document.getElementById(`qty_${name}`);
    if (!input) return;
    let val = parseInt(input.value) || 1;
    val = Math.max(1, Math.min(20, val + delta));
    input.value = val;

    const item = currentPharmacyItems.find(i => i.name === name);
    if (item) updatePharmacySubtotal(name, item.price);
}

function updatePharmacySubtotal(name, price) {
    const input = document.getElementById(`qty_${name}`);
    const subtotalEl = document.getElementById(`subtotal_${name}`);
    if (!input || !subtotalEl) return;
    const qty = Math.max(1, Math.min(20, parseInt(input.value) || 1));
    const total = qty * price;
    subtotalEl.textContent = `Total: $${total.toLocaleString()}`;
}

async function onBuyPharmacyItem(name) {
    const input = document.getElementById(`qty_${name}`);
    const qty = input ? Math.max(1, Math.min(20, parseInt(input.value) || 1)) : 1;

    // Feedback comes from the server as ESX ShowNotification (bought /
    // not enough money / inventory full / grade too low). No NUI toast.
    await post('buyPharmacyItem', { name: name, count: qty });
}
