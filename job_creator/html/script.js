class JobCreatorUI {
    constructor() {
        this.currentSection = 'jobsManagement';
        this.currentData = {};
        this.isLoading = false;
        this.jobs = [];
        this.locations = [];
        this.publicLocations = [];
        this.init();
    }

    init() {
        this.bindEvents();
        this.setupNUICallbacks();
    }

    bindEvents() {
        // Close panel
        document.getElementById('closePanel')?.addEventListener('click', () => {
            this.closePanel();
        });

        // Close modal
        document.getElementById('closeModal')?.addEventListener('click', () => {
            this.closeModal();
        });

        // Modal cancel
        document.getElementById('modalCancel')?.addEventListener('click', () => {
            this.closeModal();
        });

        // Modal submit
        document.getElementById('modalSubmit')?.addEventListener('click', () => {
            this.submitForm();
        });

        // Navigation items
        document.querySelectorAll('.nav-item').forEach(item => {
            item.addEventListener('click', (e) => {
                e.preventDefault();
                const section = item.dataset.section;
                if (section) {
                    this.showSection(section);
                }
            });
        });

        // Quick actions
        document.getElementById('quickCreateJob')?.addEventListener('click', (e) => {
            e.preventDefault();
            this.showCreateJobForm();
        });

        document.getElementById('quickCreateLocation')?.addEventListener('click', (e) => {
            e.preventDefault();
            this.toggleLocationDropdown();
        });

        // Action buttons
        document.getElementById('createJob')?.addEventListener('click', () => {
            this.showCreateJobForm();
        });

        document.getElementById('refreshJobs')?.addEventListener('click', () => {
            this.requestJobsList();
        });

        document.getElementById('createLocationBtn')?.addEventListener('click', () => {
            this.toggleLocationDropdown();
        });

        document.getElementById('refreshLocations')?.addEventListener('click', () => {
            this.requestLocationsList();
        });

document.getElementById('createPublicLocationBtn')?.addEventListener('click', () => {
    document.getElementById('publicLocationTypeMenu')?.classList.toggle('active');
});

document.getElementById('refreshPublicMarkers')?.addEventListener('click', () => {
    this.requestPublicLocationsList();
});

document.querySelectorAll('#publicLocationTypeMenu a').forEach(link => {
    link.addEventListener('click', (e) => {
        e.preventDefault();
        const type = e.currentTarget.dataset.type;
        this.showCreatePublicLocationForm(type);
        document.getElementById('publicLocationTypeMenu')?.classList.remove('active');
    });
});

        // Location type menu
        document.querySelectorAll('#locationTypeMenu a').forEach(link => {
            link.addEventListener('click', (e) => {
                e.preventDefault();
                const type = e.currentTarget.dataset.type;
                this.showCreateLocationForm(type);
                this.toggleLocationDropdown();
            });
        });

        // ESC key to close
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
        const confirmOverlay = document.getElementById('confirmOverlay');
        const modalOverlay = document.getElementById('modalOverlay');
        
        if (confirmOverlay?.classList.contains('active')) {
            this.closeConfirmModal();
        } else if (modalOverlay?.classList.contains('active')) {
            this.closeModal();
        } else {
            this.closePanel();
        }
    }
});

        // Search functionality
        document.getElementById('searchInput')?.addEventListener('input', (e) => {
            this.handleSearch(e.target.value);
        });

        // Close dropdown when clicking outside
        document.addEventListener('click', (e) => {
            const dropdown = document.querySelector('.dropdown');
            if (dropdown && !dropdown.contains(e.target)) {
                document.getElementById('locationTypeMenu')?.classList.remove('active');
            }
        });

            document.getElementById('closeConfirm')?.addEventListener('click', () => {
        this.closeConfirmModal();
    });

    document.getElementById('confirmCancel')?.addEventListener('click', () => {
        this.closeConfirmModal();
    });

    document.getElementById('confirmAccept')?.addEventListener('click', () => {
        if (this.confirmCallback) {
            this.confirmCallback();
        }
        this.closeConfirmModal();
    });

    }


    showConfirmModal(title, message, onConfirm, confirmBtnText = 'Delete', confirmBtnIcon = 'fa-trash') {
    const confirmOverlay = document.getElementById('confirmOverlay');
    const confirmTitle = document.getElementById('confirmTitle');
    const confirmMessage = document.getElementById('confirmMessage');
    const confirmBtn = document.getElementById('confirmAccept');
    
    if (confirmTitle) confirmTitle.textContent = title;
    if (confirmMessage) confirmMessage.textContent = message;
    
    // Update button text and icon
    if (confirmBtn) {
        confirmBtn.innerHTML = `
            <i class="fas ${confirmBtnIcon}"></i>
            <span>${confirmBtnText}</span>
        `;
    }
    
    this.confirmCallback = onConfirm;
    
    if (confirmOverlay) {
        confirmOverlay.classList.add('active');
    }
}

closeConfirmModal() {
    const confirmOverlay = document.getElementById('confirmOverlay');
    if (confirmOverlay) {
        confirmOverlay.classList.remove('active');
    }
    this.confirmCallback = null;
}


setupNUICallbacks() {
    window.addEventListener('message', (event) => {
        const data = event.data;
        
        switch(data.action) {
            case 'openPanel':
                this.openPanel();
                break;
            case 'closePanel':
                this.closePanel();
                break;
            case 'updateJobsList':
                this.updateJobsList(data.jobs);
                break;
            case 'updateLocationsList':
                this.updateLocationsList(data.locations);
                break;
            case 'showNotification':
                this.showNotification(data.message, data.type);
                break;
            case 'updateStats':
                this.updateStats(data.stats);
                break;
            case 'updatePublicLocationsList':
                this.updatePublicLocationsList(data.locations);
                break;
            case 'showItemsForm':
                if (data.locationType.startsWith('public_')) {
                    const type = data.locationType.replace('public_', '');
                    this.showAddItemsDialog(type, data.locationId, data.locationLabel, true);
                } else {
                    this.showAddItemsDialog(data.locationType, data.locationId, data.locationLabel);
                }
                break;
        }
    });
}

showCreatePublicMarkerForm() {
    const formHTML = `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., ATM, Information Point" required>
        </div>
        <div class="form-group">
            <label class="form-label">Interaction Type</label>
            <select class="form-select" name="interactionType" required>
                <option value="">Select Type</option>
                <option value="info">Information</option>
                <option value="message">Message</option>
                <option value="teleport">Teleport</option>
            </select>
        </div>
        ${this.getMarkerFields()}
        <div id="interactionFields"></div>
    `;
    
    this.currentData.formType = 'createPublicMarker';
    this.showModal('Create Public Marker', formHTML);
    
    setTimeout(() => {
        document.querySelector('[name="interactionType"]')?.addEventListener('change', (e) => {
            this.updateInteractionFields(e.target.value);
        });
    }, 100);
}

updateInteractionFields(type) {
    const container = document.getElementById('interactionFields');
    if (!container) return;
    
    if (type === 'message') {
        container.innerHTML = `
            <div class="form-group">
                <label class="form-label">Message</label>
                <textarea class="form-input" name="message" rows="3" placeholder="Enter message to display"></textarea>
            </div>
        `;
    } else {
        container.innerHTML = '';
    }
}

requestPublicMarkersList() {
    this.postNUI('requestPublicMarkersList');
}

updatePublicMarkersList(markers) {
    this.publicMarkers = markers || [];
    const container = document.getElementById('publicMarkersList');
    if (!container) return;
    
    container.innerHTML = '';
    
    if (!markers || markers.length === 0) {
        container.innerHTML = '<div class="message info">No public markers created yet.</div>';
        return;
    }
    
    markers.forEach(marker => {
        const card = this.createPublicMarkerCard(marker);
        container.appendChild(card);
    });
    
    document.getElementById('publicMarkersCount').textContent = markers.length;
}

createPublicMarkerCard(marker) {
    const card = document.createElement('div');
    card.className = 'item-card';
    
    card.innerHTML = `
        <div class="item-header">
            <div class="item-title">
                <i class="fas fa-map-pin"></i>
                ${marker.label}
            </div>
            <div class="item-actions">
                <button class="item-btn delete" onclick="jobUI.deletePublicMarker(${marker.id})">
                    <i class="fas fa-trash"></i> Delete
                </button>
            </div>
        </div>
        <div class="item-description">
            Type: ${marker.type} | Interaction: ${marker.interactionType}
        </div>
    `;
    
    return card;
}

deletePublicMarker(id) {
    this.showConfirmModal(
        'Delete Public Marker',
        'Are you sure you want to delete this public marker?',
        () => {
            this.postNUI('deletePublicMarker', { id });
            this.showNotification('Deleting public marker...', 'info');
            setTimeout(() => this.requestPublicMarkersList(), 500);
        }
    );
}


    showSection(sectionId) {
        // Update navigation
        document.querySelectorAll('.nav-item').forEach(item => {
            item.classList.remove('active');
        });
        
        document.querySelector(`[data-section="${sectionId}"]`)?.classList.add('active');

        // Update content sections
        document.querySelectorAll('.content-section').forEach(section => {
            section.classList.remove('active');
        });

        document.getElementById(sectionId)?.classList.add('active');

        // Update content header
        this.updateContentHeader(sectionId);
        this.currentSection = sectionId;
    }

    updateContentHeader(sectionId) {
        const headers = {
            'jobsManagement': {
                title: 'Jobs Management',
                description: 'Create and manage custom jobs'
            },
            'locationsManagement': {
                title: 'Locations Management',
                description: 'Manage job locations and interactions'
            },
'publicMarkersManagement': {
    title: 'Public Markers Management',
    description: 'Manage public access locations - no job required'
}
        };

        if (headers[sectionId]) {
            document.getElementById('contentTitle').textContent = headers[sectionId].title;
            document.getElementById('contentDescription').textContent = headers[sectionId].description;
        }
    }

    handleSearch(query) {
        const currentSection = document.querySelector('.content-section.active');
        if (!currentSection) return;

        const items = currentSection.querySelectorAll('.item-card');
        items.forEach(item => {
            const title = item.querySelector('.item-title');
            const description = item.querySelector('.item-description');
            
            if (title && description) {
                const titleText = title.textContent.toLowerCase();
                const descText = description.textContent.toLowerCase();
                const searchQuery = query.toLowerCase();
                
                if (titleText.includes(searchQuery) || descText.includes(searchQuery)) {
                    item.style.display = 'block';
                } else {
                    item.style.display = 'none';
                }
            }
        });
    }


    showCreatePublicLocationForm(type) {
    let formHTML = '';
    
    switch(type) {
        case 'wardrobe':
            formHTML = this.getPublicWardrobeForm();
            break;
        case 'register':
            formHTML = this.getPublicRegisterForm();
            break;
        case 'crafting':
            formHTML = this.getPublicCraftingForm();
            break;
        case 'shop':
            formHTML = this.getPublicShopForm();
            break;
        case 'seller':
            formHTML = this.getPublicSellerForm();
            break;
        case 'stash':
            formHTML = this.getPublicStashForm();
            break;
    }
    
    this.currentData.formType = `createPublicLocation_${type}`;
    const titles = {
        'wardrobe': 'Create Public Wardrobe',
        'register': 'Create Public Register',
        'crafting': 'Create Public Crafting',
        'shop': 'Create Public Shop',
        'seller': 'Create Public Seller',
        'stash': 'Create Public Stash'
    };
    this.showModal(titles[type], formHTML);
}

getPublicWardrobeForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Wardrobe" required>
        </div>
        ${this.getMarkerFields()}
    `;
}

getPublicRegisterForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Register" required>
        </div>
        ${this.getMarkerFields()}
    `;
}

getPublicCraftingForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Crafting Station" required>
        </div>
        ${this.getMarkerFields()}
    `;
}

getPublicShopForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Shop" required>
        </div>
        <div class="form-group">
            <label class="form-label">Ped Model</label>
            <select class="form-select" name="pedModel" required>
                <option value="a_m_y_business_01">Business Man</option>
                <option value="a_f_y_business_01">Business Woman</option>
                <option value="mp_m_shopkeep_01">Shop Staff Male</option>
                <option value="a_m_y_hipster_01">Hipster</option>
                <option value="a_f_y_femaleagent">Young Female</option>
            </select>
        </div>
    `;
}

getPublicSellerForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Seller" required>
        </div>
        <div class="form-group">
            <label class="form-label">Ped Model</label>
            <select class="form-select" name="pedModel" required>
                <option value="a_m_y_business_01">Business Man</option>
                <option value="a_f_y_business_01">Business Woman</option>
                <option value="mp_m_shopkeep_01">Shop Staff Male</option>
                <option value="a_m_y_hipster_01">Hipster</option>
                <option value="a_f_y_femaleagent">Young Female</option>
            </select>
        </div>
    `;
}

getPublicStashForm() {
    return `
        <div class="form-group">
            <label class="form-label">Label</label>
            <input type="text" class="form-input" name="label" placeholder="e.g., Public Storage" required>
        </div>
        ${this.getMarkerFields()}
    `;
}

showAddItemsDialog(locationType, locationId, locationLabel, isPublic = false) {
    let content = '';
    
    if (locationType === 'shop') {
        content = this.getShopItemForm(locationId);
    } else if (locationType === 'seller') {
        content = this.getSellerItemForm(locationId);
    } else if (locationType === 'crafting') {
        content = this.getCraftingRecipeForm(locationId);
    }
    
    this.currentData.formType = isPublic ? `addItems_public_${locationType}` : `addItems_${locationType}`;
    this.currentData.locationId = locationId;
    this.currentData.itemsList = [];
    
    this.showModal(`Add Items - ${locationLabel}`, content);
}

requestPublicLocationsList() {
    this.postNUI('requestPublicLocationsList');
}

updatePublicLocationsList(locations) {
    this.publicLocations = locations || [];
    const container = document.getElementById('publicMarkersList');
    if (!container) return;
    
    container.innerHTML = '';
    
    if (!locations || locations.length === 0) {
        container.innerHTML = '<div class="message info">No public locations created yet.</div>';
        return;
    }
    
    locations.forEach(location => {
        const card = this.createPublicLocationCard(location);
        container.appendChild(card);
    });
    
    document.getElementById('publicMarkersCount').textContent = locations.length;
}

createPublicLocationCard(location) {
    const card = document.createElement('div');
    card.className = 'item-card';
    
    const icons = {
        'wardrobe': 'fa-shirt',
        'register': 'fa-cash-register',
        'crafting': 'fa-hammer',
        'shop': 'fa-shop',
        'seller': 'fa-user-tie',
        'stash': 'fa-box'
    };
    
    card.innerHTML = `
        <div class="item-header">
            <div class="item-title">
                <i class="fas ${icons[location.type] || 'fa-map-pin'}"></i>
                ${location.label}
            </div>
            <div class="item-actions">
                <button class="item-btn delete" onclick="jobUI.deletePublicLocation(${location.id}, '${location.type}')">
                    <i class="fas fa-trash"></i> Delete
                </button>
            </div>
        </div>
        <div class="item-description">
            Type: ${location.type} | Access: Public (No Job Required)
        </div>
    `;
    
    return card;
}

deletePublicLocation(id, type) {
    this.showConfirmModal(
        'Delete Public Location',
        'Are you sure you want to delete this public location?',
        () => {
            this.postNUI('deletePublicLocation', { id, type });
            this.showNotification('Deleting public location...', 'info');
            setTimeout(() => this.requestPublicLocationsList(), 500);
        }
    );
}

    openPanel() {
        if (this.isLoading) return;
        
        this.isLoading = true;
        this.showLoadingPanel();
        document.body.style.overflow = 'hidden';
        this.initializePanel();
    }

    showLoadingPanel() {
        const loadingPanel = document.getElementById('loadingScreen');
        if (!loadingPanel) return;
        
        loadingPanel.style.display = 'flex';
        
        const loadingSteps = [
            { text: 'Connecting to server', subtext: 'Establishing connection...' },
            { text: 'Loading configurations', subtext: 'Fetching settings...' },
            { text: 'Initializing components', subtext: 'Setting up interface...' },
            { text: 'Ready!', subtext: 'Opening panel...' }
        ];
        
        let currentStep = 0;
        const loadingText = document.querySelector('.loading-text');
        const loadingSubtext = document.querySelector('.loading-subtext');
        
        const updateLoadingText = () => {
            if (currentStep < loadingSteps.length && loadingText && loadingSubtext) {
                loadingText.textContent = loadingSteps[currentStep].text;
                loadingSubtext.innerHTML = loadingSteps[currentStep].subtext + '<span class="loading-dots"></span>';
                currentStep++;
                
                if (currentStep < loadingSteps.length) {
                    setTimeout(updateLoadingText, 800);
                } else {
                    setTimeout(() => {
                        this.hideLoadingPanel();
                    }, 500);
                }
            }
        };
        
        setTimeout(updateLoadingText, 500);
    }

    hideLoadingPanel() {
        const loadingPanel = document.getElementById('loadingScreen');
        const panel = document.getElementById('jobCreatorPanel');
        
        if (!loadingPanel || !panel) return;
        
        loadingPanel.classList.add('fade-out');
        panel.style.display = 'flex';
        
        setTimeout(() => {
            panel.classList.remove('loading');
            panel.classList.add('loaded');
            loadingPanel.style.display = 'none';
            loadingPanel.classList.remove('fade-out');
            this.isLoading = false;
        }, 500);
    }

    initializePanel() {
        this.showSection('jobsManagement');
        this.requestJobsList();
        
        setTimeout(() => {
            const loadingText = document.querySelector('.loading-text');
            const loadingSubtext = document.querySelector('.loading-subtext');
            if (loadingText && loadingSubtext) {
                loadingText.textContent = 'Initializing System';
                loadingSubtext.innerHTML = 'Setting up interface<span class="loading-dots"></span>';
            }
        }, 1000);
    }

    closePanel() {
        const panel = document.getElementById('jobCreatorPanel');
        const loadingPanel = document.getElementById('loadingScreen');
        
        if (panel) {
            panel.classList.remove('loaded');
            panel.classList.add('loading');
            panel.style.display = 'none';
        }
        
        if (loadingPanel) {
            loadingPanel.style.display = 'none';
        }
        
        document.body.style.overflow = 'auto';
        this.isLoading = false;
        this.postNUI('closePanel');
    }

showModal(title, content) {
    const modalTitle = document.getElementById('modalTitle');
    const modalBody = document.getElementById('modalBody');
    const modalOverlay = document.getElementById('modalOverlay');
    
    if (modalTitle) modalTitle.textContent = title;
    if (modalBody) modalBody.innerHTML = content;
    if (modalOverlay) modalOverlay.classList.add('active');
    
    // Setup listeners after modal content is loaded
    setTimeout(() => {
        this.setupItemsFormListeners();
    }, 100);
}

    closeModal() {
        const modalOverlay = document.getElementById('modalOverlay');
        if (modalOverlay) {
            modalOverlay.classList.remove('active');
        }
        this.currentData = {};
    }

    toggleLocationDropdown() {
        const menu = document.getElementById('locationTypeMenu');
        menu?.classList.toggle('active');
    }

    // CREATE JOB FORM
    showCreateJobForm() {
        const formHTML = `
            <div class="form-group">
                <label class="form-label">Job Name</label>
                <input type="text" class="form-input" name="jobName" placeholder="e.g., police" required>
                <small style="color: var(--text-muted); font-size: 0.85rem;">Internal job name (no spaces)</small>
            </div>
            <div class="form-group">
                <label class="form-label">Job Label</label>
                <input type="text" class="form-input" name="jobLabel" placeholder="e.g., Police Department" required>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <div class="form-checkbox">
                        <input type="checkbox" name="defaultDuty" id="defaultDuty">
                        <label for="defaultDuty">Default Duty</label>
                    </div>
                    <small style="color: var(--text-muted); font-size: 0.85rem;">Players start on duty</small>
                </div>
                <div class="form-group">
                    <div class="form-checkbox">
                        <input type="checkbox" name="offDutyPay" id="offDutyPay">
                        <label for="offDutyPay">Off Duty Pay</label>
                    </div>
                    <small style="color: var(--text-muted); font-size: 0.85rem;">Players get paid when off duty</small>
                </div>
            </div>
            <div class="form-group">
                <label class="form-label">Number of Ranks</label>
                <input type="number" class="form-input" name="numRanks" min="1" max="20" value="3" required>
            </div>
            <div id="ranksContainer"></div>
        `;
        
        this.currentData.formType = 'createJob';
        this.showModal('Create New Job', formHTML);
        
        // Setup rank generation
        setTimeout(() => {
            const numRanksInput = document.querySelector('[name="numRanks"]');
            numRanksInput?.addEventListener('change', (e) => {
                this.generateRankInputs(parseInt(e.target.value));
            });
            this.generateRankInputs(3);
        }, 100);
    }

    generateRankInputs(numRanks) {
        const container = document.getElementById('ranksContainer');
        if (!container) return;
        
        container.innerHTML = '';
        
        for (let i = 0; i < numRanks; i++) {
            const rankHTML = `
                <div class="rank-item">
                    <div class="rank-header">
                        <span class="rank-title">Rank ${i}</span>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label class="form-label">Rank Name</label>
                            <input type="text" class="form-input" name="rankName_${i}" placeholder="e.g., Officer" required>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Payment</label>
                            <input type="number" class="form-input" name="rankPay_${i}" min="0" value="50" required>
                        </div>
                    </div>
                    <div class="form-checkbox">
                        <input type="checkbox" name="isBoss_${i}" id="isBoss_${i}">
                        <label for="isBoss_${i}">Boss Rank (Can manage job)</label>
                    </div>
                </div>
            `;
            container.insertAdjacentHTML('beforeend', rankHTML);
        }
    }

    // CREATE LOCATION FORMS
    showCreateLocationForm(type) {
        let formHTML = '';
        
        switch(type) {
            case 'wardrobe':
                formHTML = this.getWardrobeForm();
                break;
            case 'register':
                formHTML = this.getRegisterForm();
                break;
            case 'crafting':
                formHTML = this.getCraftingForm();
                break;
            case 'bossmenu':
                formHTML = this.getBossMenuForm();
                break;
            case 'shop':
                formHTML = this.getShopForm();
                break;
            case 'seller':
                formHTML = this.getSellerForm();
                break;
            case 'duty':
                formHTML = this.getDutyForm();
                break;
            case 'stash':
                formHTML = this.getStashForm();
                break;
        }
        
        this.currentData.formType = `createLocation_${type}`;
        const titles = {
            'wardrobe': 'Create Wardrobe',
            'register': 'Create Register',
            'crafting': 'Create Crafting Station',
            'bossmenu': 'Create Boss Menu',
            'shop': 'Create Shop',
            'seller': 'Create Seller',
            'duty': 'Create Duty Toggle',
            'stash': 'Create Stash'
        };
        this.showModal(titles[type], formHTML);
    }

    getWardrobeForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Main Wardrobe" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    getRegisterForm() {
        return `
        <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Main Register" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    getCraftingForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Crafting Bench" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    // Add to your JobCreatorUI class


getShopItemForm(shopId) {
    return `
        <div class="items-manager">
            <div class="form-group">
                <label class="form-label">Item Spawn Name</label>
                <input type="text" class="form-input" id="itemSpawnName" placeholder="e.g., water">
            </div>
            <div class="form-group">
                <label class="form-label">Item Label</label>
                <input type="text" class="form-input" id="itemLabel" placeholder="e.g., Bottle of Water">
            </div>
            <div class="form-group">
                <label class="form-label">Price ($)</label>
                <input type="number" class="form-input" id="itemPrice" min="1" value="10">
            </div>
            <button type="button" class="action-btn primary" id="addItemBtn" style="width: 100%; margin-top: 16px;">
                <i class="fas fa-plus"></i>
                <span>Add Item to Shop</span>
            </button>
            <div id="itemsList" style="margin-top: 24px;">
                <h4 style="color: var(--primary-blue); margin-bottom: 12px;">Added Items:</h4>
                <div id="addedItemsContainer" class="added-items-list"></div>
            </div>
        </div>
    `;
}

getSellerItemForm(sellerId) {
    return `
        <div class="items-manager">
            <div class="form-group">
                <label class="form-label">Item Spawn Name</label>
                <input type="text" class="form-input" id="itemSpawnName" placeholder="e.g., water">
            </div>
            <div class="form-group">
                <label class="form-label">Item Label</label>
                <input type="text" class="form-input" id="itemLabel" placeholder="e.g., Bottle of Water">
            </div>
            <div class="form-group">
                <label class="form-label">Sell Price ($)</label>
                <input type="number" class="form-input" id="itemPrice" min="1" value="10">
            </div>
            <button type="button" class="action-btn primary" id="addItemBtn" style="width: 100%; margin-top: 16px;">
                <i class="fas fa-plus"></i>
                <span>Add Item to Seller</span>
            </button>
            <div id="itemsList" style="margin-top: 24px;">
                <h4 style="color: var(--primary-blue); margin-bottom: 12px;">Added Items:</h4>
                <div id="addedItemsContainer" class="added-items-list"></div>
            </div>
        </div>
    `;
}

getCraftingRecipeForm(craftingId) {
    return `
        <div class="items-manager">
            <div class="form-group">
                <label class="form-label">Item to Craft (Spawn Name)</label>
                <input type="text" class="form-input" id="recipeItem" placeholder="e.g., sandwich">
            </div>
            <div class="form-group">
                <label class="form-label">Item Label</label>
                <input type="text" class="form-input" id="recipeLabel" placeholder="e.g., Delicious Sandwich">
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label class="form-label">Amount Crafted</label>
                    <input type="number" class="form-input" id="recipeAmount" min="1" value="1">
                </div>
                <div class="form-group">
                    <label class="form-label">Craft Time (seconds)</label>
                    <input type="number" class="form-input" id="recipeTime" min="1" max="60" value="5">
                </div>
            </div>
            
            <div class="form-group" style="margin-top: 24px;">
                <label class="form-label">Ingredients Required</label>
                <div id="ingredientsContainer">
                    <div class="ingredient-item" style="display: flex; gap: 12px; margin-bottom: 12px;">
                        <input type="text" class="form-input" placeholder="Item name (e.g., bread)" style="flex: 2;">
                        <input type="number" class="form-input" placeholder="Amount" min="1" value="1" style="flex: 1;">
                        <button type="button" class="action-btn secondary" onclick="this.parentElement.remove()">
                            <i class="fas fa-trash"></i>
                        </button>
                    </div>
                </div>
                <button type="button" class="action-btn secondary" id="addIngredientBtn" style="width: 100%; margin-top: 8px;">
                    <i class="fas fa-plus"></i>
                    <span>Add Ingredient</span>
                </button>
            </div>
            
            <button type="button" class="action-btn primary" id="addRecipeBtn" style="width: 100%; margin-top: 24px;">
                <i class="fas fa-plus"></i>
                <span>Add Recipe</span>
            </button>
            
            <div id="itemsList" style="margin-top: 24px;">
                <h4 style="color: var(--primary-blue); margin-bottom: 12px;">Added Recipes:</h4>
                <div id="addedItemsContainer" class="added-items-list"></div>
            </div>
        </div>
    `;
}

// Handle the button clicks after modal is shown
setupItemsFormListeners() {
    const addItemBtn = document.getElementById('addItemBtn');
    const addRecipeBtn = document.getElementById('addRecipeBtn');
    const addIngredientBtn = document.getElementById('addIngredientBtn');
    
    if (addItemBtn) {
        addItemBtn.addEventListener('click', () => {
            this.addItemToList();
        });
    }
    
    if (addRecipeBtn) {
        addRecipeBtn.addEventListener('click', () => {
            this.addRecipeToList();
        });
    }
    
    if (addIngredientBtn) {
        addIngredientBtn.addEventListener('click', () => {
            this.addIngredientField();
        });
    }
}

addIngredientField() {
    const container = document.getElementById('ingredientsContainer');
    const ingredientHTML = `
        <div class="ingredient-item" style="display: flex; gap: 12px; margin-bottom: 12px;">
            <input type="text" class="form-input" placeholder="Item name (e.g., bread)" style="flex: 2;">
            <input type="number" class="form-input" placeholder="Amount" min="1" value="1" style="flex: 1;">
            <button type="button" class="action-btn secondary" onclick="this.parentElement.remove()">
                <i class="fas fa-trash"></i>
            </button>
        </div>
    `;
    container.insertAdjacentHTML('beforeend', ingredientHTML);
}

addItemToList() {
    const itemName = document.getElementById('itemSpawnName').value;
    const itemLabel = document.getElementById('itemLabel').value;
    const itemPrice = document.getElementById('itemPrice').value;
    
    if (!itemName || !itemLabel || !itemPrice) {
        this.showNotification('Please fill in all fields', 'error');
        return;
    }
    
    const itemData = {
        item: itemName,
        label: itemLabel,
        price: parseInt(itemPrice)
    };
    
    this.currentData.itemsList.push(itemData);
    
    // Add to visual list
    const container = document.getElementById('addedItemsContainer');
    const itemHTML = `
        <div class="added-item" style="background: var(--bg-tertiary); padding: 12px; border-radius: 8px; margin-bottom: 8px; display: flex; justify-content: space-between; align-items: center;">
            <div>
                <strong style="color: var(--text-primary);">${itemLabel}</strong>
                <span style="color: var(--text-muted); margin-left: 12px;">$${itemPrice}</span>
            </div>
            <button type="button" class="item-btn delete" onclick="jobUI.removeItemFromList(${this.currentData.itemsList.length - 1})">
                <i class="fas fa-trash"></i>
            </button>
        </div>
    `;
    container.insertAdjacentHTML('beforeend', itemHTML);
    
    // Clear inputs
    document.getElementById('itemSpawnName').value = '';
    document.getElementById('itemLabel').value = '';
    document.getElementById('itemPrice').value = '10';
    
    this.showNotification('Item added! Add more or click Submit.', 'success');
}

addRecipeToList() {
    const recipeItem = document.getElementById('recipeItem').value;
    const recipeLabel = document.getElementById('recipeLabel').value;
    const recipeAmount = document.getElementById('recipeAmount').value;
    const recipeTime = document.getElementById('recipeTime').value;
    
    if (!recipeItem || !recipeLabel) {
        this.showNotification('Please fill in recipe details', 'error');
        return;
    }
    
    // Get ingredients
    const ingredientItems = document.querySelectorAll('#ingredientsContainer .ingredient-item');
    const ingredients = {};
    
    ingredientItems.forEach(item => {
        const inputs = item.querySelectorAll('input');
        const ingName = inputs[0].value;
        const ingAmount = inputs[1].value;
        
        if (ingName && ingAmount) {
            ingredients[ingName] = parseInt(ingAmount);
        }
    });
    
    if (Object.keys(ingredients).length === 0) {
        this.showNotification('Add at least one ingredient', 'error');
        return;
    }
    
    const recipeData = {
        item: recipeItem,
        label: recipeLabel,
        amount: parseInt(recipeAmount),
        time: parseInt(recipeTime),
        ingredients: ingredients
    };
    
    this.currentData.itemsList.push(recipeData);
    
    // Add to visual list
    const container = document.getElementById('addedItemsContainer');
    const ingredientsText = Object.entries(ingredients).map(([item, amt]) => `${item} x${amt}`).join(', ');
    const recipeHTML = `
        <div class="added-item" style="background: var(--bg-tertiary); padding: 12px; border-radius: 8px; margin-bottom: 8px;">
            <div style="display: flex; justify-content: space-between; align-items: start;">
                <div style="flex: 1;">
                    <strong style="color: var(--text-primary);">${recipeLabel}</strong>
                    <div style="color: var(--text-muted); font-size: 0.9rem; margin-top: 4px;">
                        Requires: ${ingredientsText}
                    </div>
                </div>
                <button type="button" class="item-btn delete" onclick="jobUI.removeItemFromList(${this.currentData.itemsList.length - 1})">
                    <i class="fas fa-trash"></i>
                </button>
            </div>
        </div>
    `;
    container.insertAdjacentHTML('beforeend', recipeHTML);
    
    // Clear the form inputs for next recipe
    document.getElementById('recipeItem').value = '';
    document.getElementById('recipeLabel').value = '';
    document.getElementById('recipeAmount').value = '1';
    document.getElementById('recipeTime').value = '5';
    
    // Reset ingredients to just one empty field
    const ingredientsContainer = document.getElementById('ingredientsContainer');
    ingredientsContainer.innerHTML = `
        <div class="ingredient-item" style="display: flex; gap: 12px; margin-bottom: 12px;">
            <input type="text" class="form-input" placeholder="Item name (e.g., bread)" style="flex: 2;">
            <input type="number" class="form-input" placeholder="Amount" min="1" value="1" style="flex: 1;">
            <button type="button" class="action-btn secondary" onclick="this.parentElement.remove()">
                <i class="fas fa-trash"></i>
            </button>
        </div>
    `;
    
    this.showNotification('Recipe added! Add more or click Submit.', 'success');
}

removeItemFromList(index) {
    this.currentData.itemsList.splice(index, 1);
    // Rebuild the list display
    const container = document.getElementById('addedItemsContainer');
    container.innerHTML = '';
    
    this.currentData.itemsList.forEach((item, idx) => {
        // Rebuild each item
        if (item.ingredients) {
            // Recipe
            const ingredientsText = Object.entries(item.ingredients).map(([i, a]) => `${i} x${a}`).join(', ');
            container.insertAdjacentHTML('beforeend', `
                <div class="added-item" style="background: var(--bg-tertiary); padding: 12px; border-radius: 8px; margin-bottom: 8px;">
                    <strong>${item.label}</strong> - ${ingredientsText}
                </div>
            `);
        } else {
            // Shop/Seller item
            container.insertAdjacentHTML('beforeend', `
                <div class="added-item" style="background: var(--bg-tertiary); padding: 12px; border-radius: 8px; margin-bottom: 8px;">
                    <strong>${item.label}</strong> - $${item.price}
                </div>
            `);
        }
    });
}

    getBossMenuForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Boss Office" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    getShopForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Job Shop" required>
            </div>
            <div class="form-group">
                <label class="form-label">Ped Model</label>
                <select class="form-select" name="pedModel" required>
                    <option value="a_m_y_business_01">Business Man</option>
                    <option value="a_f_y_business_01">Business Woman</option>
                    <option value="mp_m_shopkeep_01">Shop Staff Male</option>
                    <option value="a_m_y_hipster_01">Hipster</option>
                    <option value="a_f_y_femaleagent">Young Female</option>
                </select>
            </div>
        `;
    }

    getSellerForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Item Seller" required>
            </div>
            <div class="form-group">
                <label class="form-label">Ped Model</label>
                <select class="form-select" name="pedModel" required>
                    <option value="a_m_y_business_01">Business Man</option>
                    <option value="a_f_y_business_01">Business Woman</option>
                    <option value="mp_m_shopkeep_01">Shop Staff Male</option>
                    <option value="a_m_y_hipster_01">Hipster</option>
                    <option value="a_f_y_femaleagent">Young Female</option>
                </select>
            </div>
        `;
    }

    getDutyForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Duty Clock" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    getStashForm() {
        return `
            <div class="form-group">
                <label class="form-label">Job</label>
                <select class="form-select" name="job" required>
                    <option value="">Select Job</option>
                    ${this.getJobOptions()}
                </select>
            </div>
            <div class="form-group">
                <label class="form-label">Label</label>
                <input type="text" class="form-input" name="label" placeholder="e.g., Storage Room" required>
            </div>
            ${this.getMarkerFields()}
        `;
    }

    getMarkerFields() {
        return `
            <div class="form-row">
                <div class="form-group">
                    <label class="form-label">Marker Type</label>
                    <select class="form-select" name="markerType" required>
                        <option value="1">Cylinder (Recommended)</option>
                        <option value="2">Arrow Down</option>
                        <option value="28">Sphere</option>
                        <option value="0">Checkered Flag</option>
                        <option value="25">Ring</option>
                        <option value="20">Marker</option>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label">Marker Size</label>
                    <input type="number" class="form-input" name="markerSize" min="0.1" max="2.0" step="0.1" value="0.3" required>
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label class="form-label">Red (0-255)</label>
                    <input type="number" class="form-input" name="colorR" min="0" max="255" value="255" required>
                </div>
                <div class="form-group">
                    <label class="form-label">Green (0-255)</label>
                    <input type="number" class="form-input" name="colorG" min="0" max="255" value="200" required>
                </div>
            </div>
            <div class="form-row">
                <div class="form-group">
                    <label class="form-label">Blue (0-255)</label>
                    <input type="number" class="form-input" name="colorB" min="0" max="255" value="0" required>
                </div>
                <div class="form-group">
                    <label class="form-label">Alpha (0-255)</label>
                    <input type="number" class="form-input" name="colorA" min="0" max="255" value="255" required>
                </div>
            </div>
        `;
    }

    getJobOptions() {
        return this.jobs.map(job => 
            `<option value="${job.name}">${job.label}</option>`
        ).join('');
    }

submitForm() {
    const formData = this.getFormData();
    
    if (!this.validateForm(formData)) {
        return;
    }

    switch(this.currentData.formType) {
        case 'createJob':
            this.postNUI('createJob', formData);
            break;
        case 'editJob':
            // Format data for update
            const jobData = {
                name: this.currentData.jobName,
                label: formData.jobLabel,
                defaultduty: formData.defaultDuty || false,
                offdutyPay: formData.offDutyPay || false,
                grades: {}
            };
            
            // Process ranks for edit
            if (formData.ranks) {
                formData.ranks.forEach((rank, i) => {
                    jobData.grades[i.toString()] = {
                        name: rank.name,
                        payment: rank.payment,
                        isboss: rank.isboss || false
                    };
                });
            }
            
            this.postNUI('editJob', { id: this.currentData.jobName, ...jobData });
            break;
        case 'addItems_shop':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one item!', 'error');
                return;
            }
            this.postNUI('submitShopItems', { 
                shopId: this.currentData.locationId, 
                items: this.currentData.itemsList 
            });
            break;
        case 'addItems_seller':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one item!', 'error');
                return;
            }
            this.postNUI('submitSellerItems', { 
                sellerId: this.currentData.locationId, 
                items: this.currentData.itemsList 
            });
            break;
        case 'addItems_crafting':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one recipe!', 'error');
                return;
            }
            this.postNUI('submitCraftingRecipes', { 
                craftingId: this.currentData.locationId, 
                recipes: this.currentData.itemsList 
            });
            break;
        case 'addItems_public_shop':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one item!', 'error');
                return;
            }
            this.postNUI('submitPublicShopItems', { 
                shopId: this.currentData.locationId, 
                items: this.currentData.itemsList 
            });
            break;
        case 'addItems_public_seller':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one item!', 'error');
                return;
            }
            this.postNUI('submitPublicSellerItems', { 
                sellerId: this.currentData.locationId, 
                items: this.currentData.itemsList 
            });
            break;
        case 'addItems_public_crafting':
            if (this.currentData.itemsList.length === 0) {
                this.showNotification('Add at least one recipe!', 'error');
                return;
            }
            this.postNUI('submitPublicCraftingRecipes', { 
                craftingId: this.currentData.locationId, 
                recipes: this.currentData.itemsList 
            });
            break;
        default:
            if (this.currentData.formType?.startsWith('createPublicLocation_')) {
                const locationType = this.currentData.formType.replace('createPublicLocation_', '');
                this.postNUI('createPublicLocation', { ...formData, type: locationType });
            } else if (this.currentData.formType?.startsWith('createLocation_')) {
                const locationType = this.currentData.formType.replace('createLocation_', '');
                this.postNUI('createLocation', { ...formData, type: locationType });
            }
            break;
    }

    this.closeModal();
}

    getFormData() {
        const formData = {};
        const inputs = document.querySelectorAll('#modalBody input, #modalBody select');
        
        inputs.forEach(input => {
            if (input.type === 'checkbox') {
                formData[input.name] = input.checked;
            } else if (input.type === 'number') {
                formData[input.name] = parseFloat(input.value) || 0;
            } else {
                formData[input.name] = input.value;
            }
        });
        
        // Handle ranks for job creation and editing
        if (this.currentData.formType === 'createJob' || this.currentData.formType === 'editJob') {
            const rankItems = document.querySelectorAll('#ranksContainer .rank-item');
            formData.ranks = [];
            rankItems.forEach((item) => {
                const nameInput = item.querySelector('input[name^="rankName_"]');
                const payInput = item.querySelector('input[name^="rankPay_"]');
                const bossInput = item.querySelector('input[name^="isBoss_"]');
                if (nameInput) {
                    formData.ranks.push({
                        name: nameInput.value,
                        payment: payInput ? (parseFloat(payInput.value) || 0) : 0,
                        isboss: bossInput ? bossInput.checked : false
                    });
                    delete formData[nameInput.name];
                }
                if (payInput) delete formData[payInput.name];
                if (bossInput) delete formData[bossInput.name];
            });
        }
        
        return formData;
    }

validateForm(formData) {
    // Skip validation for items forms since they use a different pattern
    if (this.currentData.formType?.startsWith('addItems_')) {
        return true;
    }
    
    const requiredFields = document.querySelectorAll('#modalBody [required]');
    let isValid = true;
    
    requiredFields.forEach(field => {
        if (!field.value || field.value.trim() === '') {
            field.style.borderColor = '#f44336';
            isValid = false;
        } else {
            field.style.borderColor = 'rgba(255, 255, 255, 0.2)';
        }
    });
    
    if (!isValid) {
        this.showNotification('Please fill in all required fields', 'error');
    }
    
    return isValid;
}

    requestJobsList() {
        this.postNUI('requestJobsList');
    }

    requestLocationsList() {
        this.postNUI('requestLocationsList');
    }

    updateJobsList(jobs) {
        this.jobs = jobs || [];
        const container = document.getElementById('jobsList');
        if (!container) return;
        
        container.innerHTML = '';
        
        if (!jobs || jobs.length === 0) {
            container.innerHTML = '<div class="message info">No jobs created yet. Create your first job!</div>';
            return;
        }
        
        jobs.forEach(job => {
            const jobCard = this.createJobCard(job);
            container.appendChild(jobCard);
        });
    }

    createJobCard(job) {
        const card = document.createElement('div');
        card.className = 'item-card';
        
        const gradeCount = Object.keys(job.grades || {}).filter(k => !isNaN(k)).length;
        const hasBossRank = Object.values(job.grades || {}).some(g => g.isboss);
        
        card.innerHTML = `
            <div class="item-header">
                <div class="item-title">${job.label}</div>
                <div class="item-actions">
                    <button class="item-btn edit" onclick="jobUI.editJob('${job.name}')">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                    <button class="item-btn delete" onclick="jobUI.deleteJob('${job.name}')">
                        <i class="fas fa-trash"></i> Delete
                    </button>
                </div>
            </div>
            <div class="item-description">
                Job: ${job.name} | Ranks: ${gradeCount} | Default Duty: ${job.defaultduty ? 'Yes' : 'No'}
            </div>
            ${hasBossRank ? '<span class="item-badge boss">Has Boss Rank</span>' : ''}
        `;
        
        return card;
    }

    updateLocationsList(locations) {
        this.locations = locations || [];
        const container = document.getElementById('locationsList');
        if (!container) return;
        
        container.innerHTML = '';
        
        if (!locations || locations.length === 0) {
            container.innerHTML = '<div class="message info">No locations created yet. Create your first location!</div>';
            return;
        }
        
        locations.forEach(location => {
            const locationCard = this.createLocationCard(location);
            container.appendChild(locationCard);
        });
    }

    createLocationCard(location) {
        const card = document.createElement('div');
        card.className = 'item-card';
        
        const icons = {
            'wardrobe': 'fa-shirt',
            'register': 'fa-cash-register',
            'crafting': 'fa-hammer',
            'bossmenu': 'fa-briefcase',
            'shop': 'fa-shop',
            'seller': 'fa-user-tie',
            'duty': 'fa-clock',
            'stash': 'fa-box'
        };
        
        card.innerHTML = `
            <div class="item-header">
                <div class="item-title">
                    <i class="fas ${icons[location.type] || 'fa-map-marker-alt'}"></i>
                    ${location.label}
                </div>
                <div class="item-actions">
                    <button class="item-btn edit" onclick="jobUI.editLocation(${location.id}, '${location.type}')">
                        <i class="fas fa-edit"></i> Edit
                    </button>
                    <button class="item-btn delete" onclick="jobUI.deleteLocation(${location.id}, '${location.type}')">
                        <i class="fas fa-trash"></i> Delete
                    </button>
                </div>
            </div>
            <div class="item-description">
                Job: ${location.job_name} | Type: ${location.type}
            </div>
        `;
        
        return card;
    }

editJob(jobName) {
    // Find the job data from stored jobs
    const job = this.jobs.find(j => j.name === jobName);
    if (!job) {
        this.showNotification('Job not found!', 'error');
        return;
    }
    
    // Show edit form with existing data
    const formHTML = `
        <div class="form-group">
            <label class="form-label">Job Name</label>
            <input type="text" class="form-input" name="jobName" value="${job.name}" readonly>
            <small style="color: var(--text-muted); font-size: 0.85rem;">Cannot change job name</small>
        </div>
        <div class="form-group">
            <label class="form-label">Job Label</label>
            <input type="text" class="form-input" name="jobLabel" value="${job.label}" required>
        </div>
        <div class="form-row">
            <div class="form-group">
                <div class="form-checkbox">
                    <input type="checkbox" name="defaultDuty" id="defaultDuty" ${job.defaultduty ? 'checked' : ''}>
                    <label for="defaultDuty">Default Duty</label>
                </div>
            </div>
            <div class="form-group">
                <div class="form-checkbox">
                    <input type="checkbox" name="offDutyPay" id="offDutyPay" ${job.offdutyPay ? 'checked' : ''}>
                    <label for="offDutyPay">Off Duty Pay</label>
                </div>
            </div>
        </div>
        <div class="form-group">
            <label class="form-label">Number of Ranks</label>
            <input type="number" class="form-input" name="numRanks" min="1" max="20" value="${Object.keys(job.grades || {}).filter(k => !isNaN(k)).length}" required>
        </div>
        <div id="ranksContainer"></div>
    `;
    
    this.currentData.formType = 'editJob';
    this.currentData.jobName = jobName;
    this.showModal('Edit Job', formHTML);
    
    setTimeout(() => {
        const numRanksInput = document.querySelector('[name="numRanks"]');
        numRanksInput?.addEventListener('change', (e) => {
            this.generateRankInputs(parseInt(e.target.value));
        });
        
        // Generate rank inputs with existing data
        this.generateRankInputsWithData(job.grades);
    }, 100);
}

deleteJob(jobName) {
    this.showConfirmModal(
        'Delete Job',
        `Are you sure you want to delete the job "${jobName}"? This action cannot be undone and will remove all associated locations.`,
        () => {
            this.postNUI('deleteJob', { jobName });
            this.showNotification('Deleting job...', 'info');
            
            // Auto-refresh after 500ms
            setTimeout(() => {
                this.requestJobsList();
            }, 500);
        }
    );
}


editLocation(id, type) {
    // Find location from stored locations
    const location = this.locations.find(l => l.id === id && l.type === type);
    if (!location) {
        this.showNotification('Location not found!', 'error');
        return;
    }
    
    this.showNotification('Edit location feature coming soon!', 'info');
    // You can implement full edit later
}

deleteLocation(id, type) {
    this.showConfirmModal(
        'Delete Location',
        'Are you sure you want to delete this location? This action cannot be undone.',
        () => {
            this.postNUI('deleteLocation', { id, type });
            this.showNotification('Deleting location...', 'info');
            
            // Auto-refresh after 500ms
            setTimeout(() => {
                this.requestLocationsList();
            }, 500);
        }
    );
}

generateRankInputsWithData(grades) {
    const container = document.getElementById('ranksContainer');
    if (!container) return;
    
    container.innerHTML = '';
    
    // Convert grades object to array
    const gradeArray = Object.keys(grades)
        .filter(key => !isNaN(key)) // Only numeric keys
        .sort((a, b) => parseInt(a) - parseInt(b))
        .map(key => ({
            level: parseInt(key),
            ...grades[key]
        }));
    
    gradeArray.forEach((grade, index) => {
        const rankHTML = `
            <div class="rank-item">
                <div class="rank-header">
                    <span class="rank-title">Rank ${grade.level}</span>
                </div>
                <div class="form-row">
                    <div class="form-group">
                        <label class="form-label">Rank Name</label>
                        <input type="text" class="form-input" name="rankName_${grade.level}" value="${grade.name}" required>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Payment</label>
                        <input type="number" class="form-input" name="rankPay_${grade.level}" value="${grade.payment ?? grade.salary ?? 0}" min="0" required>
                    </div>
                </div>
                <div class="form-checkbox">
                    <input type="checkbox" name="isBoss_${grade.level}" id="isBoss_${grade.level}" ${grade.isboss ? 'checked' : ''}>
                    <label for="isBoss_${grade.level}">Boss Rank (Can manage job)</label>
                </div>
            </div>
        `;
        container.insertAdjacentHTML('beforeend', rankHTML);
    });
}

    updateStats(stats) {
        document.getElementById('jobsCount').textContent = stats.jobs?.total || 0;
        document.getElementById('activeJobsCount').textContent = stats.jobs?.active || 0;
        document.getElementById('locationsCount').textContent = stats.locations?.total || 0;
    }

    showNotification(message, type = 'info') {
        const notification = document.createElement('div');
        notification.className = `notification ${type}`;
        notification.textContent = message;
        
        document.body.appendChild(notification);
        
        setTimeout(() => {
            notification.remove();
        }, 5000);
    }

    postNUI(action, data = {}) {
        if (typeof GetParentResourceName === 'function') {
            fetch(`https://${GetParentResourceName()}/${action}`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify(data)
            });
        } else {
            console.log('[Job Creator] NUI:', action, data);
        }
    }
}

// Initialize
document.addEventListener('DOMContentLoaded', () => {
    window.jobUI = new JobCreatorUI();
});

if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
        if (!window.jobUI) {
            window.jobUI = new JobCreatorUI();
        }
    });
} else {
    if (!window.jobUI) {
        window.jobUI = new JobCreatorUI();
    }
}



