/* =====================================================================
 * SWIPE CARD DUTY MINIGAME — ported 1:1 from plt_departments/swipe_card.js
 * ---------------------------------------------------------------------
 * Same interaction as the police pack: drag the ID card across the reader.
 * Triggered by the client when an EMS member clocks in / out.
 * Labels come from Lua so they stay translatable.
 * ===================================================================== */

const SWIPE_RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'vn_ambulance';

const swipeState = {
    dragging: false,
    startX: 0,
    success: false,
    labels: {
        instructions: 'SWIPE CARD TO LOG IN/OUT',
        waiting: 'WAITING...',
        accepted: 'ACCEPTED',
        invalid: 'INVALID SWIPE'
    }
};

function swipeText(key) {
    return (swipeState.labels && swipeState.labels[key]) || swipeState[key] || '';
}

async function swipePost(name) {
    try {
        return await (await fetch(`https://${SWIPE_RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: '{}'
        })).json();
    } catch (e) {
        return { ok: false };
    }
}

window.startSwipeMinigame = function (labels) {
    const container = document.getElementById('swipe-card-container');
    const cardBox = document.getElementById('swipe-card-box');
    const status = document.getElementById('swipe-status');
    const instructions = document.querySelector('.swipe-instructions');

    if (!container || !cardBox || !status) return;

    if (labels) swipeState.labels = Object.assign(swipeState.labels, labels);
    if (instructions) instructions.textContent = swipeText('instructions');

    swipeState.success = false;
    swipeState.dragging = false;

    status.textContent = swipeText('waiting');
    status.className = 'swipe-status';
    cardBox.style.left = '20px';
    cardBox.style.transition = 'none';

    container.classList.remove('hidden');
};

window.closeSwipeMinigame = function () {
    const container = document.getElementById('swipe-card-container');
    if (!container) return;
    container.classList.add('hidden');
    swipePost('closeSwipe');
};

function finishSwipe(success) {
    swipeState.dragging = false;

    const cardBox = document.getElementById('swipe-card-box');
    const status = document.getElementById('swipe-status');
    const container = document.getElementById('swipe-card-container');
    if (!cardBox || !status || !container) return;

    if (success) {
        swipeState.success = true;
        status.textContent = swipeText('accepted');
        status.className = 'swipe-status success';
        cardBox.style.left = '1000px';
        cardBox.style.transition = 'left 0.2s';

        setTimeout(() => {
            container.classList.add('hidden');
            swipePost('swipeSuccess');
        }, 900);
    } else {
        status.textContent = swipeText('invalid');
        status.className = 'swipe-status error';
        cardBox.style.transition = 'left 0.3s';
        cardBox.style.left = '20px';

        setTimeout(() => {
            if (!swipeState.success) {
                status.textContent = swipeText('waiting');
                status.className = 'swipe-status';
            }
        }, 1000);
    }
}

document.addEventListener('mousedown', function (e) {
    const cardBox = document.getElementById('swipe-card-box');
    if (!cardBox || swipeState.success) return;

    if (e.target.closest('#swipe-card-box')) {
        e.preventDefault();
        swipeState.dragging = true;
        swipeState.startX = e.clientX - cardBox.offsetLeft;
        cardBox.style.transition = 'none';
    }
});

document.addEventListener('mousemove', function (e) {
    if (!swipeState.dragging || swipeState.success) return;

    const cardBox = document.getElementById('swipe-card-box');
    if (!cardBox) return;

    let x = e.clientX - swipeState.startX;
    if (x < 20) x = 20;
    if (x > 1000) x = 1000;

    cardBox.style.left = x + 'px';

    if (x > 950) finishSwipe(true);
});

document.addEventListener('mouseup', function () {
    if (!swipeState.dragging || swipeState.success) return;

    const cardBox = document.getElementById('swipe-card-box');
    if (!cardBox) return;

    const x = parseInt(cardBox.style.left, 10) || 20;
    if (x < 950) finishSwipe(false);
});

document.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape') return;
    const container = document.getElementById('swipe-card-container');
    if (container && !container.classList.contains('hidden')) {
        container.classList.add('hidden');
        swipePost('closeSwipe');
    }
});

window.addEventListener('message', function (event) {
    if (event.data && event.data.action === 'startSwipeMinigame') {
        window.startSwipeMinigame(event.data.labels);
    }
});
