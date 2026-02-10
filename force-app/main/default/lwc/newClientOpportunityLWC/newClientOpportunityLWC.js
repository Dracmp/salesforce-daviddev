import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import checkEmail from '@salesforce/apex/NewClientOpportunityController.getAccountByEmail';
import getDiseases from '@salesforce/apex/CipCausaEnfermedadController.getDiseases';
import getPicklistValuesSpeciality from '@salesforce/apex/CipCausaEnfermedadController.getPicklistSpecialityValues';
import calculateDeadline from '@salesforce/apex/NewClientOpportunityController.calculateDeadline';
import saveDisease from '@salesforce/apex/NewClientOpportunityController.createDisease';
import getSSTypePicklistValues from '@salesforce/apex/NewClientOpportunityController.getSSTypePicklistValues';
import getOpportunitiesWithValoration from '@salesforce/apex/NewClientOpportunityController.getOpportunitiesWithValoration';
import getOpportunitiesWithoutValoration from '@salesforce/apex/NewClientOpportunityController.getOpportunitiesWithoutValoration';
import createNewOpportunity from '@salesforce/apex/NewClientOpportunityController.createNewOpportunity';
import createLaborSituationDetail from '@salesforce/apex/NewClientOpportunityController.createLaborSituationDetail';
import createNewValoration from '@salesforce/apex/NewClientOpportunityController.createValoration';
import updateClosedOpportunity from '@salesforce/apex/NewClientOpportunityController.updateClosedOpportunity';
import deleteAccount from '@salesforce/apex/NewClientOpportunityController.deleteAccountDuplicated';
import setAccountFields from '@salesforce/apex/NewClientOpportunityController.setAccountFields';
import encode from '@salesforce/apex/OpportunityWizardService.base64EncodeString';
import { createRecord, updateRecord, getRecord } from 'lightning/uiRecordApi';
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import ACTUAL_IP_GRADE_FIELD from '@salesforce/schema/Account.ActualIPGrade__c';
import ORIGINAL_IP_GRADE_FIELD from '@salesforce/schema/Account.OriginalIP__c';
import { CloseActionScreenEvent } from 'lightning/actions';
import Id from '@salesforce/user/Id';

const FIELDS = [
    'Account.Id',
    'Account.Name',
    'Account.Province__pc',
    'Account.PersonEmail',
    'Account.PersonContactId',
    'Account.PersonBirthdate'
];

const USER_FIELDS = [
    'User.Division'
];

export default class newClientOpportunityLWC extends LightningElement {

    @api recordId;
    showSpinner = false;
    recordTypeId;
    valorationObj = {};
    opportunityObj = {};
    accountObj = {};
    //inssResolutionObj = {};
    showSaveButton = false;
    email;

    isCheckValorationStep = false;

    //Step-0
    isFirstStep = true;
    showEmail = false;
    isDuplicatedVersion = false;
    dataEntryResponse;
    notes;
    //Step 1 YES
    existingAccount = false;
    noDuplicateAccountFound = false;
    showContinue = false;
    showValoration = false;
    showOpenValoration = false;
    selectedValoration;
    duplicateAccountList;
    valorationList;
    actualAccountId;
    opportunitiesWithValoration;
    opportunitiesWithoutValoration;
    oppIdWithValorationLess90Days;
    oppIdWithoutValorationLess90Days;
    //Step-1-NO
    isNoResponse = false;
    province;
    birthdate;
    isInPerson = false;

    //Step-NO-IP
    isIP = false;
    isNotIP = false;
    isPremium = false;
    isRevision = false;
    isCompatibilidad = false;
    isComplementoPaternidad = false;
    isJubilacion = false;
    isCP = false;
    isDespido = false;

    //<!-- Step INSS -->
    showIpGrade = false;
    showOriginalIpGrade = false;
    showInssDetails = false;
    notShowInssDetails = false;
    showBuyerPersona = false;
    showDeadline = false;
    //createINSS = true;
    notificationDate;
    resolutionType;
    currentIPGrade;
    previousIPGrade;
    buyerP;

    // <!-- Step DISABILITY -->
    showDisabilityDetails = false;
    showWorkAccidentDate = false;
    actualIPGradeOptions;
    workAccidentValue;
    originalIPGradeOptions;
    actualIPGrade;
    disabilityDate;
    isWorking;
    workAccidentDate;
    // <!-- Step - NO DISABILITY -->
    showWorkAccidentDateNoDisability = false;
    workAccidentDateNoDisability;

    // <!-- Step DISEASE -->
    diseaObj = {};
    showDisease = false;
    diseasePrimarySearchBar;
    diseaseSecondarySearchBar;

    diseaseOptions = [];
    secondaryDiseaseOptions = [];
    selectedPrimaryDisease;
    selectedPrimaryDiseaseLabel;
    selectedSecondaryDiseaseList = [];
    specialityOptions = [];
    inputIntentionMap = [];
    debounceTimeout;
    secondDisease;

    showFirstSearchBar = true;
    showSecondSearchBar = false;
    showPrimaryPicklist = false;
    showDiseaseNotFound = false;
    showSecondPicklist = false;
    showPrimaryDisease = false;
    showSecondaryDiseaseList = false;
    showInputIntentionMap = false;

    // <!-- Step LABOR SITUATION DETAIL -->
    isLaborSituation = false;
    showSickLeaveDate = false;
    showUnemploymentDate = false;
    laborSituationObj = {};
    laborSituation;
    ssTypeOptions;
    ssTypeOptionSelected;
    usualProfession;

    // <!-- RESULTS -->
    oppId;
    valorationId;
    laborSituationId;
    diseaseDetailId;

    //Other Services
    showNextButton = false;
    showSaveButton = false;
    showPayButton = false;

    showIsWork = false;

    /* ===============================
       Wires para datos de registro y usuario
       =============================== */

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ error, data }) {
        if (error) {
            console.error('Error: ', error);
        } else if (data) {
            this.recordTypeId = data.recordTypeId;
            this.email = data.fields.PersonEmail.value;
            this.opportunityObj.accountId = this.recordId;
            this.opportunityObj.Name = data.fields.Name.value;
            this.valorationObj.Name = data.fields.Name.value;
            this.valorationObj.ContactId = data.fields.PersonContactId.value;
            if (data.fields.Province__pc.value !== null && data.fields.Province__pc.value !== undefined) {
                this.province = data.fields.Province__pc.value;
            }
            if (data.fields.PersonBirthdate.value !== null && data.fields.PersonBirthdate.value !== undefined) {
                this.birthdate = data.fields.PersonBirthdate.value;
            }
        }
    }

    @wire(getRecord, { recordId: Id, fields: USER_FIELDS })
    wiredUser({ error, data }) {
        if (data) {
            this.currentUser = {
                division: data.fields.Division.value
            };
        } else if (error) {
            console.error('Error al obtener información del usuario:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: ACTUAL_IP_GRADE_FIELD })
    actualIPGradePicklist({ error, data }) {
        if (data) {
            this.actualIPGradeOptions = data.values;
        } else if (error) {
            console.error('Error loading IP grade picklist:', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: ORIGINAL_IP_GRADE_FIELD })
    originalIPGradePicklist({ error, data }) {
        if (data) {
            this.originalIPGradeOptions = data.values;
        } else if (error) {
            console.error('Error loading IP grade picklist:', error);
        }
    }

    @wire(getSSTypePicklistValues)
    ssTypePicklist({ error, data }) {
        if (data) {
            this.ssTypeOptions = data.map(value => ({ label: value.label, value: value.value }));
        } else if (error) {
            console.error('Error cargando valores de SSType:', error);
        }
    }

    @wire(CurrentPageReference)
    getPageReferenceParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state.recordId;
            this.isCheckValorationStep = true;
            this.handleOpportunitiesWithValoration();
        }
    }

    handleShowFirstStep() {
        this.isFirstStep = !this.isCheckValorationStep;
    }

    handleNotesChange(event) {
        this.notes = event.target.value;
    }

    get yesNoOptions() {
        return [
            { label: 'Sí', value: 'si' },
            { label: 'No', value: 'no' }
        ];
    }

    handleQuestion(event) {
        this.dataEntryResponse = event.target.value;
        if (this.dataEntryResponse === 'no') {
            this.isYesResponse = false;
            this.isFirstStep = false;
            this.isNoResponse = true;
        } else {
            this.isYesResponse = true;
            this.showEmail = true;
            this.isNoResponse = false;
            this.isFirstStep = false;
        }
    }

    //Step-1-YES
    handleEmailChange(event) {
        this.email = event.target.value;
    }

    handleSearchEmail() {
        if (!this.email) {
            alert('El email no puede estar vacío.');
            return;
        }
        this.checkEmail();
    }

    checkEmail() {
        checkEmail({ email: this.email })
            .then(result => {
                if (result && result.some(account => account.Id !== this.recordId)) {
                    this.existingAccount = true;
                    this.noDuplicateAccountFound = false;
                    this.duplicateAccountList = result.filter(account => account.Id !== this.recordId).map(account => ({
                        id: account.Id,
                        name: account.Name,
                        email: account.PersonEmail,
                        phone: account.Phone
                    }));
                    this.columns = [
                        { label: 'Nombre', fieldName: 'name', type: 'text' },
                        { label: 'Email', fieldName: 'email', type: 'email' },
                        { label: 'Teléfono', fieldName: 'phone', type: 'phone' }
                    ];
                    this.showEmail = false;
                } else {
                    this.existingAccount = false;
                    this.noDuplicateAccountFound = true;
                }
            })
            .catch(error => {
                console.error('Error:', error);
            });
    }

    handleStartForm() {
        this.isYesResponse = false;
        this.isNoResponse = true;
        this.showEmail = false;
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        if (selectedRows.length > 0) {
            this.selectedAccount = selectedRows[0];
            this.showContinue = true;
            this.actualAccountId = this.recordId;
            this.recordId = this.selectedAccount.id;
        }
    }

    handleContinue() {
        this.handleOpportunitiesWithValoration();
        if (!this.showValoration) {
            this.handleOpportunitiesWithoutValoration();
            this.isYesResponse = false;
            this.isNoResponse = true;
        } else if (this.oppIdWithValorationLess90Days) {
            this.isYesResponse = false;
            this.isNoResponse = true;
        }
    }

    handleOpportunitiesWithValoration() {
        getOpportunitiesWithValoration({ accountId: this.recordId })
            .then(result => {
                if (result && result.opportunities && result.opportunities.length > 0) {
                    this.opportunitiesWithValoration = result.opportunities.map(opportunity => ({
                        id: opportunity.Id,
                        stageName: opportunity.StageName,
                        createdDate: opportunity.CreatedDate,
                        canReopen: opportunity.StageName === 'Closed Lost' && new Date() - new Date(opportunity.CreatedDate) < 90 * 24 * 60 * 60 * 1000,
                        valoracionId: result.valoracionMap[opportunity.Id]?.id,
                        valoracionName: result.valoracionMap[opportunity.Id]?.name
                    }));


                    // Identificamos la última oportunidad creada de opportunitiesWithValoration
                    let mostRecentOpportunityWithValoration = this.opportunitiesWithValoration.reduce((mostRecent, current) => {
                        return new Date(current.createdDate) > new Date(mostRecent.createdDate) ? current : mostRecent;
                    }, this.opportunitiesWithValoration[0]);

                    // Si la última oportunidad creada tiene canReopen a true, guardamos su ID en oppIdWithValorationLess90Days
                    if (mostRecentOpportunityWithValoration && mostRecentOpportunityWithValoration.canReopen) {
                        this.oppIdWithValorationLess90Days = mostRecentOpportunityWithValoration.id;
                        this.opportunityObj.oldValorationId = mostRecentOpportunityWithValoration.valoracionId;
                        //Aqui se actualiza la valoracion y opp y los nuevos objetos se linkean a estos.
                    }

                    // Si la última oportunidad creada tiene valoración pero StageName !== 'Closed Lost'
                    //Caso Idiota
                    if (!this.oppIdWithValorationLess90Days && mostRecentOpportunityWithValoration && mostRecentOpportunityWithValoration.stageName !== 'Closed Lost') {
                        this.showValoration = true;
                        this.showContinue = false;
                        this.valorationList = [{
                            id: mostRecentOpportunityWithValoration.valoracionId,
                            name: mostRecentOpportunityWithValoration.valoracionName
                        }];

                        this.columns2 = [
                            { label: 'Nombre', fieldName: 'name', type: 'text' }
                        ];
                        //Aqui simplemente se muestra en una tabla la valoracion para que el agente la abra.
                    }
                }
            })
            .catch(error => {
                console.error('Error:', error);
            });

        if (this.showValoration) {
            this.handleShowFirstStep();
        }

    }

    handleRowSelectionValoration(event) {
        const selectedRows = event.detail.selectedRows;
        if (selectedRows.length > 0) {
            this.selectedValoration = selectedRows[0];
            this.showOpenValoration = true;
        }
    }

    handleOpenValoration() {
        const url = `/lightning/r/Valoracion__c/${this.selectedValoration.id}/view`;
        window.open(url, '_blank');
        this.closeModal();

    }

    handleOpportunitiesWithoutValoration() {
        getOpportunitiesWithoutValoration({ accountId: this.recordId })
            .then(result => {
                if (result && result.length > 0) {
                    this.opportunitiesWithoutValoration = result.map(opportunity => ({
                        id: opportunity.Id,
                        stageName: opportunity.StageName,
                        createdDate: opportunity.CreatedDate,
                        canReopen: new Date() - new Date(opportunity.CreatedDate) < 90 * 24 * 60 * 60 * 1000
                    }));

                    // Identificar la oportunidad más reciente sin valoración
                    let mostRecentOpportunityWithoutValoration = this.opportunitiesWithoutValoration.reduce((mostRecent, current) => {
                        return new Date(current.createdDate) > new Date(mostRecent.createdDate) ? current : mostRecent;
                    }, this.opportunitiesWithoutValoration[0]);

                    // Si la oportunidad más reciente tiene menos de 90 días, tomar su ID y hora de creación
                    if (new Date() - new Date(mostRecentOpportunityWithoutValoration.createdDate) < 90 * 24 * 60 * 60 * 1000) {
                        this.oppIdWithoutValorationLess90Days = mostRecentOpportunityWithoutValoration.id;
                    }

                }
            })
            .catch(error => {
                console.error('Error:', error);
            });
    }

    handleProvinceChange(event) {
        this.province = event.target.value;
    }

    handlePersonBirthdateChange(event) {
        this.birthdate = event.target.value;
    }

    handleSourceChange(event) {
        this.isInPerson = event.currentTarget.checked;
        this.opportunityObj.Source = this.isInPerson ? '04' : '03';
        this.opportunityObj.InPersonBooking = this.isInPerson;
    }

    get serviceOptions() {
        return [
            { label: 'IP', value: '01' },
            { label: 'Premium', value: '02' },
            { label: 'RO', value: '03' },
            { label: 'Compatibilidad', value: '04' },
            { label: 'Complemento Paternidad', value: '05' },
            /* { label: 'Jubilación', value: '06' }, */
            { label: 'CP', value: '07' },
            { label: 'Despido', value: '08' },
            { label: 'Discapacidad', value: '09' },
            { label: 'Alta médica', value: '10' },
            { label: 'Seguro de vida', value: '11' }
        ];
    }

    handleServiceChange(event) {
        const selectedService = this.service = event.target.value;
        const serviceMap = {
            '01': 'isIP',
            '02': 'isPremium',
            '03': 'isRevisionOficio',
            '04': 'isCompatibilidad',
            '05': 'isComplementoPaternidad',
            /* '06': 'isJubilacion', */
            '07': 'isConsultoriaPrivada',
            '08': 'isDespido',
            '09': 'isDiscapacidad',
            '10': 'isAltaMedica',
            '11': 'isSeguroVida'
        };

        const typeMap = {
            '01': 'IP',
            '02': 'Premium',
            '03': 'Revision de oficio',
            '04': 'Compatibilidad',
            '05': 'Complemento Paternidad',
            '07': 'CP',
            '08': 'Despido',
            '09': 'Discapacidad',
            '10': 'Alta medica',
            '11': 'Seguro de vida'
        };
        this.opportunityObj.Type = typeMap[selectedService];

        Object.keys(serviceMap).forEach(key => {
            this[serviceMap[key]] = false;
        });

        if (serviceMap.hasOwnProperty(selectedService)) {
            this[serviceMap[selectedService]] = true;
        }
        this.isNotIP = selectedService !== '01';


        if (this.refs.service) {
            if (selectedService !== '01') {
                this.refs.service.classList.add('slds-hide');
                event.currentTarget.dataset.action = 'next';
                this.refs.service.classList.remove('slds-hide');
                this.handleClick(event);
                this.validateForm();
            }
        } else {
            console.error('El elemento "service" no está definido.');
        }

        this.updateAccountInfo(event);
    }

    updateAccountInfo(event) {
        event.preventDefault();
        const fields = event.detail.fields;
        this.template.querySelector('lightning-record-edit-form').submit(fields);
    }

    //<!-- Step INSS -->
    handleInssNotificationChange(event) {
        this.showSaveButton = false;
        this.showInssDetails = false;
        this.notShowInssDetails = false;
        let inssNotification = event.target.value;
        this.showInssDetails = inssNotification === 'si';
        this.notShowInssDetails = inssNotification === 'no';
        this.showIsWork = inssNotification === 'si';
        this.resolutionType = undefined;
        this.isWorking = undefined;
        this.notificationDate = undefined;
        this.valorationObj.EndDate = undefined;
        this.showDeadline = false;
        this.showDisabilityDetails = false;
        this.disabilityDate = undefined;
        this.resetGradeOptions();
        this.resetWorkAccidentValues();
        this.resetLaborSituationDetail();
        this.resetDiseaseInformation();
        this.resetBuyerPersona();
    }

    resetLaborSituationDetail() {
        this.laborSituationObj = {};
        this.isLaborSituation = false;
        this.resetWorkAccidentValues();
    }

    resetDiseaseInformation() {
        this.selectedPrimaryDisease = null;
        this.selectedSecondaryDiseaseList = [];
        this.inputIntentionMap = {};
        this.showDisease = false;
    }

    resetBuyerPersona() {
        this.showBuyerPersona = false;
        this.buyerP = undefined;
    }

    get resolutionTypeOptions() {
        return [
            { label: 'Resolución de revisión de grado', value: 'resolucion_revision_grado' },
            { label: 'Denegación inicial', value: 'denegacion_inicial' },
            { label: 'Desestimación de la reclamación previa', value: 'desestimacion_reclamacion' },
            { label: 'Resolución inicial concede', value: 'resolucion_inicial_concede' }
        ];
    }

    handleNotificationDateChange(event) {
        this.notificationDate = event.target.value;
        this.valorationObj.NotificationDate = this.opportunityObj.NotificationDate = this.notificationDate;
        this.calculateDeadline();
        this.updateVisibility();
    }

    calculateDeadline() {
        if (this.notificationDate && this.province) {
            calculateDeadline({ notificationDate: this.notificationDate, province: this.province })
                .then(result => {
                    this.valorationObj.EndDate = this.opportunityObj.FinePlazo = result;
                    this.showDeadline = true;
                })
                .catch(error => {
                    console.error('Error calculating deadline:', error);
                });
        }
    }

    handleResolutionTypeChange(event) {
        this.showSaveButton = false;
        this.isWorking = undefined;
        this.resetLaborSituationDetail();
        this.resetDiseaseInformation();
        this.ssTypeOptionSelected = undefined;
        this.resolutionType = event.target.value;
        this.updateVisibility();
    }

    updateVisibility() {
        if (this.notificationDate && this.resolutionType) {
            if (this.resolutionType === 'resolucion_revision_grado') {
                this.showIpGrade = true;
                this.showOriginalIpGrade = true;
                this.notShowInssDetails = false;
            } else if (this.resolutionType === 'denegacion_inicial' || this.resolutionType === 'desestimacion_reclamacion') {
                this.resetGradeOptions();
                this.resetWorkAccidentValues();
                this.showBuyerPersona = false;
                this.notShowInssDetails = false;
            } else {
                this.resetGradeOptions();
                this.resetWorkAccidentValues();
                this.showBuyerPersona = false;
                this.showIpGrade = true;
                this.showOriginalIpGrade = false;
            }
            this.handleBuyerPersonaAssignmentINSS();
        } else {
            this.resetGradeOptions();
            this.resetWorkAccidentValues();
            this.showBuyerPersona = false;
            this.notShowInssDetails = false;
        }
    }

    resetGradeOptions() {
        this.showIpGrade = false;
        this.showOriginalIpGrade = false;
        this.currentIPGrade = this.previousIPGrade = undefined;
    }

    resetWorkAccidentValues() {
        this.showWorkAccidentDate = false;
        this.workAccidentValue = undefined;
        this.workAccidentDate = undefined;
    }

    hanldeDiseaseChange(event) {
        this.disease = event.detail.recordId;
    }

    handleCurrentIPGradeChange(event) {
        this.currentIPGrade = event.target.value;
        this.valorationObj.ipActualGrade = this.opportunityObj.ipActualGrade = this.currentIPGrade;        
    }

    handlePreviousIPGradeChange(event) {
        this.previousIPGrade = event.target.value;      
        this.valorationObj.ipLastGrade = this.opportunityObj.ipLastGrade = this.previousIPGrade;
    }

    handleBuyerPersonaAssignmentINSS() {
        this.resetBuyerPersona();
        if (this.resolutionType === 'resolucion_revision_grado') {
            if (this.currentIPGrade === '99' || (this.currentIPGrade === '03' && this.previousIPGrade !== '04') 
                || (this.currentIPGrade === '01' && (this.previousIPGrade === '03' || this.previousIPGrade === '04')) 
                || this.currentIPGrade === this.previousIPGrade) {
                this.buyerP = 'BP Manuel';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_4';
                this.opportunityObj.BuyerPersona = '04';
            } 
        } else if (this.resolutionType === 'denegacion_inicial') {
            this.buyerP = 'BP Carolina';
            this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_8';
            this.opportunityObj.BuyerPersona = '08';
        } else if (this.resolutionType === 'resolucion_inicial_concede') {
            this.buyerP = 'BP Montse';
            this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_9';
            this.opportunityObj.BuyerPersona = '09';
        } else {
            if (this.currentIPGrade !== 'Ninguno' && this.previousIPGrade === undefined) {
                this.buyerP = 'BP Pablo';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_3';
                this.opportunityObj.BuyerPersona = '03';
            }
        }

        if (this.buyerP !== undefined) {
            this.showBuyerPersona = true;
        }        
        let buyer = this.buyerP;
        return buyer;
    }

    handleBuyerPersonaAssignmentNoINSS() {
        this.resetBuyerPersona();
        if (this.showDisabilityDetails) {
            this.buyerP = 'BP Pablo';
            this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_3';
            this.opportunityObj.BuyerPersona = '03';
        } else {
            if (this.showWorkAccidentDateNoDisability) {
                this.buyerP = 'BP Mauricio';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_11';
                this.opportunityObj.BuyerPersona = '11';
            } else {
                this.buyerP = 'BP Antonio';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_1';
                this.opportunityObj.BuyerPersona = '01';
            }
        }

        if (this.buyerP !== undefined) {
            this.showBuyerPersona = true;
        }
        let buyer = this.buyerP;
        return buyer;
    }

    // Manejo de incapacidad y accidentes para NO INSS
    handleHasDisabilityChange(event) {
        this.disabilityDate = undefined;
        this.isWorking = undefined;
        let hasDisability = event.target.value;
        this.showDisabilityDetails = this.showIpGrade = hasDisability === 'si';
        this.showNoDisabilityDetails = hasDisability === 'no';
        this.showIsWork = true;
        this.handleBuyerPersonaAssignmentNoINSS();
        this.opportunityObj.TieneIpReconocida = hasDisability == 'si' ? '1': '0';
    }

    handleDisabilityGradeChange(event) {
        this.actualIPGrade = event.target.value;
    }

    handleDisabilityDateChange(event) {
        this.disabilityDate = event.target.value;
    }

    handleIsWorkingChange(event) {
        this.resetLaborSituationDetail();
        this.isWorking = event.target.value;

        this.showWorkAccident =  true;
        this.isLaborSituation = true;

        if(this.notShowInssDetails){
            this.handleBuyerPersonaAssignmentNoINSS();
        } 
    }

    //<!--MODULO INDEPENDIENTE "DERIVADO ACCIDENTE TRABAJO" -->
    handleIsWorkAccidentChange(event) {
        this.workAccidentValue = event.target.value;
        this.showWorkAccidentDate = this.workAccidentValue === 'si';

        if (this.notShowInssDetails && this.showNoDisabilityDetails) {
            if (this.workAccidentValue === 'si') {
                this.buyerP = 'BP Mauricio';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_11';
                this.opportunityObj.BuyerPersona = '11';
            } else {
                this.buyerP = 'BP Antonio';
                this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_1';
                this.opportunityObj.BuyerPersona = '01';
            }
        }

        if (this.buyerP !== undefined) {
            this.showBuyerPersona = true;
        }
    }

    handleWorkAccidentDateChange(event) {
        this.workAccidentDate = event.target.value;
        if (this.notShowInssDetails && this.showDisabilityDetails) {
            this.buyerP = 'BP Pablo';
            this.valorationObj.BuyerPersona = this.accountObj.BuyerPersona = 'persona_3';
            this.opportunityObj.BuyerPersona = '03';
        }
    }

    // <!-- Step - NO DISABILITY -->
    handleIsWorkAccidentNoDisabilityChange(event) {
        this.showWorkAccidentDateNoDisability = (event.target.value === 'si');
    }

    handleWorkAccidentDateNoDisabilityChange(event) {
        this.workAccidentDateNoDisability = event.target.value;
    }

    // <!-- Step DISEASE -->
    handleInputChange(event) {
        clearTimeout(this.debounceTimeout);
        this.handleResetForm();
        this.selectedPrimaryDisease = '';
        this.diseasePrimarySearchBar = event.target.value.trim();

        if (this.diseasePrimarySearchBar.length >= 3) {
            this.searchDiseases(this.diseasePrimarySearchBar, 'primary');
        } else {
            this.diseaseOptions = [];
        }
    }

    handleSecondaryInputChange(event) {
        const secondSearchBar = this.template.querySelector('.secondSearchBar');
        secondSearchBar.setCustomValidity('');
        secondSearchBar.reportValidity();
        this.showSecondPicklist = false;

        clearTimeout(this.debounceTimeout);
        this.diseaseSecondarySearchBar = event.target.value.trim();

        if (this.diseaseSecondarySearchBar.length >= 3) {

            this.searchDiseases(this.diseaseSecondarySearchBar, 'secondary');
        } else {
            this.secondaryDiseaseOptions = [];
        }
    }

    searchDiseases(query, type) {
        getDiseases({ param: query })
            .then((result) => {
                if (result.found) {
                    const diseaseMap = result.diseases;
                    const options = Object.keys(diseaseMap).map((diseaseId) => ({
                        label: diseaseMap[diseaseId].Name,
                        value: diseaseId
                    }));

                    const noDiseaseOption = {
                        label: '*No encuentro mi enfermedad*',
                        value: 'no-id'
                    };
                    options.unshift(noDiseaseOption);

                    if (type === 'primary') {
                        this.diseaseOptions = options;
                        this.showPrimaryPicklist = true;
                        this.showDiseaseNotFound = false;
                        this.labelSearchMainDisease = 'Estos son los resultados para ' + query + ':';
                    } else if (type === 'secondary') {
                        this.labelSearchSecondDisease = 'Estos son los resultados para ' + query + ':';
                        this.showSecondPicklist = true;
                        this.secondaryDiseaseOptions = options;
                        this.showDiseaseNotFound = false;
                    }
                } else {
                    if (type === 'primary') {
                        this.diseaseOptions = [];
                    } else if (type === 'secondary') {
                        this.secondaryDiseaseOptions = [];
                    }
                    this.showDiseaseNotFound = true;
                    this.getPicklistValuesSpeciality();
                }
            })
            .catch((error) => {
                console.error('Error fetching diseases:', error);
            });

        this.showSaveButton = true;
    }

    getPicklistValuesSpeciality() {
        getPicklistValuesSpeciality({})
            .then((result) => {
                this.specialityOptions = result.map((value) => {
                    return { label: value, value: value };
                });
            })
            .catch((error) => {
                console.error('Error fetching values:', error);
            });
    }

    handlePrimaryDiseaseSelection(event) {
        this.selectedPrimaryDisease = event.detail.value;
        if (this.selectedPrimaryDisease !== 'no-id') {
            this.selectedPrimaryDiseaseLabel = this.diseaseOptions.find(
                (option) => option.value === this.selectedPrimaryDisease
            ).label;

            this.showPrimaryPicklist = false;
            this.showFirstSearchBar = false;
            this.showPrimaryDisease = true;
            this.showSecondSearchBar = true;
            this.selectedSecondaryDiseaseList = [];
            this.showReasonDisease = true;
            this.showContainer = true;
            this.showSaveButton = true;
        } else {
            this.showPrimaryDisease = false;
            this.showDiseaseNotFound = true;
            this.showPrimaryPicklist = false;
            this.getPicklistValuesSpeciality();
        }
    }


    handleSecondaryDiseaseSelection(event) {
        const selectedValue = event.detail.value;
        const selectedLabel = this.secondaryDiseaseOptions.find((option) => option.value === selectedValue).label;
        if (selectedValue !== 'no-id') {
            if (!this.checkLimitDisea() && !this.checkDiseaAlreadyAdded(selectedValue)) {
                this.selectedSecondaryDiseaseList = [
                    ...this.selectedSecondaryDiseaseList,
                    { value: selectedValue, label: selectedLabel }
                ];
                this.showSecondaryDiseaseList = true;
                this.showContainer = true;
                this.showSecondPicklist = false;
                this.secondDisease = undefined;
            }
        } else {
            this.showDiseaseNotFound = true;
            this.showSecondPicklist = false;
            this.getPicklistValuesSpeciality();
        }
    }

    handleSpecialityDiseaseSelection(event) {
        const inputTypeValue = this.showFirstSearchBar ? 'primary' : 'secondary';
        const inputValue = this.showFirstSearchBar ? this.diseasePrimarySearchBar : this.diseaseSecondarySearchBar;
        if (!this.checkLimitDisea()) {
            this.inputIntentionMap = [
                ...this.inputIntentionMap,
                { input: inputValue, speciality: event.detail.value, type: inputTypeValue }
            ];
            this.showInputIntentionMap = this.showSecondSearchBar = inputTypeValue === 'secondary' ? true : false;
        }

        this.showDiseaseNotFound = inputTypeValue === 'primary' ? true : false;
        this.showReasonDisease = true;
        this.secondDisease = undefined;
        this.showContainer = true;
    }

    handleResetForm() {
        this.selectedPrimaryDiseaseLabel = this.selectedPrimaryDisease = undefined;
        this.showFirstSearchBar = true;
        this.showPrimaryPicklist = this.showSecondSearchBar = this.showDiseaseNotFound = this.showReasonDisease = this.showContainer = false;
        this.selectedSecondaryDiseaseList = this.inputIntentionMap = [];
        this.showSecondPicklist = this.showSecondaryDiseaseList = this.showPrimaryDisease = this.showInputIntentionMap = false;
    }

    handleRemoveSecondaryDisease(event) {
        const diseaseIdToRemove = event.currentTarget.dataset.id;
        this.selectedSecondaryDiseaseList = this.selectedSecondaryDiseaseList.filter(
            (disease) => disease.value !== diseaseIdToRemove
        );
        if (this.selectedSecondaryDiseaseList.length === 0) this.showSecondaryDiseaseList = false;
    }

    handleRemoveDiseaseNotFound(event) {
        const diseaseNameToRemove = event.currentTarget.dataset.id;
        this.inputIntentionMap = this.inputIntentionMap.filter((disease) => disease.input !== diseaseNameToRemove);
        this.showInputIntentionMap = this.inputIntentionMap.length > 0 ? true : false;
    }

    checkDiseaAlreadyAdded(diseaseId) {
        const secondSearchBar = this.template.querySelector('.secondSearchBar');
        const isDuplicate =
            this.selectedSecondaryDiseaseList.some((disease) => disease.value === diseaseId) ||
            this.selectedPrimaryDisease === diseaseId;

        secondSearchBar.setCustomValidity(isDuplicate ? 'No puedes añadir enfermedades duplicadas.' : '');
        secondSearchBar.reportValidity();
        return isDuplicate;
    }

    checkLimitDisea() {
        const secondSearchBar = this.template.querySelector('.secondSearchBar');
        const isLimitReached = this.selectedSecondaryDiseaseList.length + this.inputIntentionMap.length >= 3;

        if (secondSearchBar !== null) {
            secondSearchBar.setCustomValidity(isLimitReached ? 'Hay un limite de 3 enfermedades extra.' : '');
            secondSearchBar.reportValidity();
        }

        return isLimitReached;
    }

    async saveDisease() {
        this.selectedPrimaryDisease = this.selectedPrimaryDisease === 'no-id' ? null : this.selectedPrimaryDisease
        this.diseaObj.mainDiseaseId = this.selectedPrimaryDisease || null;
        this.diseaObj.accountId = this.recordId;
        this.diseaObj.oppId = this.oppId;
        this.diseaObj.valorationId = this.valorationId;
        this.diseaObj.secondaryDiseasesMap = this.selectedSecondaryDiseaseList;
        this.diseaObj.inputDiseaseNotFoundMap = this.inputIntentionMap;
        return saveDisease({
            diseaseDetailDTO: this.diseaObj
        })
            .then((result) => {
                console.log(result);
                this.diseaseDetailId = result.diseaseDetailId;
            })
            .catch((error) => {
                console.error('Error fetching values:', error);
            });
    }

    //LABOR SITUATION
    get laborSituationOptions() {
        return [
            { label: 'Baja médica', value: 'baja_medica' },
            { label: 'Desempleo', value: 'desempleo' },
            { label: 'Alta', value: 'alta_trabajando' },
            { label: 'Pensionista', value: 'pensionista' }
        ];
    }

    handleLaborSituationChange(event) {
        this.laborSituationObj.Type = event.target.options.find(opt => opt.value === event.detail.value).label;
        let laborSituationType = event.detail.value;
        if (laborSituationType === 'baja_medica') {
            this.showSickLeaveDate = true;
            this.showUnemploymentDate = false;
            this.valorationObj.LaboralSituation = 'Baja médica';
            this.opportunityObj.WorkingSituation = this.accountObj.WorkSituation = '01';
        } else if (laborSituationType === 'desempleo') {
            this.showUnemploymentDate = true;
            this.showSickLeaveDate = false;
            this.valorationObj.LaboralSituation = 'Paro'; 
            this.opportunityObj.WorkingSituation = this.accountObj.WorkSituation = '03';
        } else if(laborSituationType === 'pensionista') {
            this.showUnemploymentDate = false;
            this.showSickLeaveDate = false;
            this.valorationObj.LaboralSituation = 'Pensionista';
            this.opportunityObj.WorkingSituation = this.accountObj.WorkSituation = '04';
        }else{
            this.showUnemploymentDate = false;
            this.showSickLeaveDate = false;
            this.valorationObj.LaboralSituation = 'Alta';
            this.opportunityObj.WorkingSituation = this.accountObj.WorkSituation = '02';
        }
        this.checkLaborFields();
    }

    handleSickLeaveDateChange(event) {
        this.laborSituationObj.InitialDate = event.detail.value;
        this.checkLaborFields();
    }

    handleUnemploymentDateChange(event) {
        this.laborSituationObj.InitialDate = event.detail.value;
        this.checkLaborFields();
    }

    handleSSTypeChange(event) {
        this.ssTypeOptionSelected =  this.accountObj.Regimen = event.detail.value;

        this.opportunityObj.SStype = [...this.ssTypeOptionSelected];

        const codeToLabel = {
            '01': 'Régimen General',
            '02': 'RETA',
            '03': 'Trabajadores del Hogar',
            '04': 'Régimen del Mar',
            '05': 'Funcionario - Clases Pasivas'
        };

        this.valorationObj.Regimen = this.ssTypeOptionSelected.map(code => codeToLabel[code] || code);

        this.checkLaborFields();
    }

    handleUsualProfessionChange(event) {
        this.valorationObj.Profession = this.opportunityObj.Profession = this.accountObj.Profession = event.detail.value;
        this.laborSituationObj.Description = event.detail.value;
        this.checkLaborFields();
    }
    
    handleYearsWorkedChange(event) {
        this.opportunityObj.YearsWorked = this.accountObj.LeadScoringYearsCotizados = event.detail.value;
        this.checkLaborFields();
    }
        
    handleWorkedYearsLast10Change(event) {
        this.opportunityObj.WorkedYearsLast10 = this.accountObj.LeadScoringYearsLast10 = event.detail.value;
        this.checkLaborFields();
    }
    
    checkLaborFields() {
        if (this.opportunityObj.SStype && this.laborSituationObj.Description && this.laborSituationObj.Type) {
            this.showDisease = true;
        }
    }

    async handleSave(event) {
        try {
            this.showSpinner = true;
            if (!this.email || !this.email.includes('@')) {
                alert('Por favor, introduce un correo electrónico válido.');
                this.showSpinner = false;
                return;
            }

            const fields = { Id: this.recordId, PersonEmail: this.email };
            updateRecord({ fields })
                .then(() => {
                    console.log('El correo electrónico se ha actualizado correctamente.');
                })
                .catch(error => {
                    console.error('Error al actualizar el correo electrónico:', error);
                    alert('Hubo un error al actualizar el correo electrónico.');
                });

            if (!this.oppIdWithValorationLess90Days && !this.oppIdWithoutValorationLess90Days) {
                await this.createOpportunity();
                this.saveNote(this.oppId, false);
            } else if (this.oppIdWithValorationLess90Days || this.oppIdWithoutValorationLess90Days) {
                await this.updateClosedOpportunity();
            }

            if (this.oppIdWithValorationLess90Days === undefined) {
                await this.createValoration();
                await this.createLaborSituation();            
                await this.saveDisease();                
            }    

            if (this.actualAccountId !== undefined && this.selectedAccount !== undefined && this.recordId !== this.actualAccountId) {
                await this.deleteAccount();
            }else{
                await this.setAccountFields();
            }

            if (this.oppId) {
                const url = `/lightning/r/Opportunity/${this.oppId}/view`;
                window.open(url, '_blank');
            } else if (this.oppIdWithValorationLess90Days) {
                const url = `/lightning/r/Opportunity/${this.oppIdWithValorationLess90Days}/view`;
                window.open(url, '_blank');
            } else if (this.oppIdWithoutValorationLess90Days) {
                const url = `/lightning/r/Opportunity/${this.oppIdWithoutValorationLess90Days}/view`;
                window.open(url, '_blank');
            }

            this.closeModal();
            this.showSpinner = false;

        } catch (error) {
            this.showSpinner = false;
            console.log(error);
            return { success: false, error: error.message };
        }

        this.closeModal();
        this.showSpinner = false;
    }

    async deleteAccount() {
        return deleteAccount({
            accountId: this.actualAccountId
        })
            .then((result) => {
                if (result.success) {
                    console.log('Cuenta eliminada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al eliminar cuenta:', error);
                return { success: false, error: error.message };
            });
    }

    async createOpportunity() {
        this.opportunityObj.inPersonBooking = false;

        return createNewOpportunity({
            opportunityDTO: this.opportunityObj
        })
            .then((result) => {
                if (result.success) {
                    this.oppId = result.oppId
                    console.log('Opp creada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al crear oportunidad:', error);
                return { success: false, error: error.message };
            });
    }

    async updateClosedOpportunity() {
        return updateClosedOpportunity({
            opportunityId: this.oppIdWithValorationLess90Days || this.oppIdWithoutValorationLess90Days
        })
            .then((result) => {
                if (result.success) {
                    console.log('Oportunidad actualizada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al actualizar oportunidad:', error);
                return { success: false, error: error.message };
            });
    }

    async setAccountFields() {
        this.accountObj.accountId = this.recordId;
        return setAccountFields({
            accountDTO: this.accountObj
        })
            .then((result) => {
                if (result.success) {
                    console.log('Cuenta actualizada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al actualizar la cuenta:', error);
                return { success: false, error: error.message };
            });
    }

    async createValoration() {
        this.translateIPGrade(this.valorationObj);
        this.valorationObj.oppId = this.oppId;
        this.valorationObj.clientEmail = this.email;
        this.valorationObj.currentUserDivision = this.currentUser.profileName;
        return createNewValoration({
            valorationDTO: this.valorationObj
        })
            .then((result) => {
                if (result.success) {
                    this.valorationId = result.valorationId
                    console.log('Valoracion creada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al crear valoración:', error);
                return { success: false, error: error.message };
            });
    }

    async createLaborSituation() {
        this.laborSituationObj.accountId = this.recordId;
        this.laborSituationObj.valorationId = this.valorationId;
        this.laborSituationObj.active = true;
        this.laborSituationObj.Name = this.valorationObj.Name;
        return createLaborSituationDetail({
            laborDetailDTO: this.laborSituationObj
        })
            .then((result) => {
                if (result.success) {
                    this.laborSituationId = result.laborSituationId
                    console.log('Situación laboral creada con éxito');
                }
            })
            .catch((error) => {
                console.error('Error al crear situación laboral:', error);
                return { success: false, error: error.message };
            });
    }

    translateIPGrade(obj) {
        const gradeMap = {
            '01': 'IPT',
            '02': 'IPP',
            '03': 'IPA',
            '04': 'GI',
            '99': 'Ninguno',
        };

        obj.ipActualGrade = gradeMap[obj.ipActualGrade] || obj.ipActualGrade;
        obj.ipLastGrade = gradeMap[obj.ipLastGrade] || obj.ipLastGrade;
    }

    handleEmailChange(event) {
        this.email = event.target.value;
    }

    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    //////////////////////////////////////////////////////////////////////Other Services//////////////////////////////////////////////////////////////////////////////////////////
    //Other Services
    service;
    currentUser = {};
    @track _preventNext = {
        account: true,
        opportunity: true
    };


    @wire(getRecord, { recordId: Id, fields: ['User.Profile.Name', 'User.Alias'] })
    wiredUser({ error, data }) {
        if (data) {
            this.currentUser = data;
            this.validateForm();
        }

        if (error) {
            console.log(error);
        }
    }

    async handleSuccess(event) { }

    handleError(error) {
        console.error(error);
    }

    handleOkay(event) {
        this.close();
        window.open(`/${event.detail.recordId}`, '_self');
    }

    handleButtonUpdate(event) {
        event.detail.forEach((button) => {
            switch (button.action) {
                case 'next':
                    if (button.isVisible) {
                        this.showNextButton = true;
                    } else {
                        this.showNextButton = false;
                    }

                    break;
                case 'save':
                    if (button.isVisible) {
                        this.showSaveButton = true;
                    } else {
                        this.showSaveButton = false;
                    }
                    break;
                case 'pay':
                    if (button.isVisible) {
                        this.showPayButton = true;
                    } else {
                        this.showPayButton = false;
                    }
                    break;
            }
        });
    }

    handleLoad(event) {

    }


    async handleRecordCreated(event) {
        if (event.detail.recordId) {
            this.saveNote(event.detail.recordId, event.detail.doRedirect);
        }
    }

    async saveNote(opportunityId, doRedirect) {
        this.notes = this.template.querySelector('lightning-textarea[data-name="notes"]').value;

        if (!this.notes) {
            if (doRedirect) {
                this.close();
                window.open(`/${opportunityId}`, '_self');
            }

            return;
        }

        let contentData = await encode({ input: this.notes });

        if (!this.noteId) {
            let note = await createRecord({
                apiName: 'ContentNote',
                fields: { Title: 'Notas de creación', Content: contentData }
            });

            this.noteId = note.id;

            await createRecord({
                apiName: 'ContentDocumentLink',
                fields: {
                    LinkedEntityId: opportunityId,
                    ShareType: 'I',
                    ContentDocumentId: this.noteId
                }
            });

            await createRecord({
                apiName: 'ContentDocumentLink',
                fields: {
                    LinkedEntityId: this.recordId,
                    ShareType: 'I',
                    ContentDocumentId: this.noteId
                }
            });

            if (doRedirect) {
                this.close();
                window.open(`/${opportunityId}`, '_self');
            }

            return;
        }
    }

    get preventNext() {
        return this._preventNext.account || this._preventNext.opportunity;
    }

    handlePreventNext(event) {
        this._preventNext.opportunity = event.detail;
    }

    startLoading() {
        this.refs.spinnerContainer.classList.remove('slds-hide');
        this.refs.mainContainer.classList.add('slds-hide');
    }

    stopLoading() {
        this.refs.spinnerContainer.classList.add('slds-hide');
        this.refs.mainContainer.classList.remove('slds-hide');
    }

    handleStartLoading() {
        this.startLoading();
    }

    handleStopLoading() {
        this.stopLoading();
    }


    handleClick(event) {
        this.startLoading();
        this.saveAccount();
        switch (event.currentTarget.dataset.action) {
            case 'next':
            case 'save':
                if ([...this.refs.service.classList].includes('slds-hide')) {
                    switch (this.service) {
                        case '01':
                            if (this.hasLimitedAccess) {
                                this.template.querySelector('c-opportunity-wizard-incapacidad-permanente-basic').action = 'save';
                                this.template.querySelector('c-opportunity-wizard-incapacidad-permanente-basic').save();
                                break;
                            }
                            this.template.querySelector('c-opportunity-wizard-incapacidad-permanente').next();
                            break;
                        case '02':
                            this.template.querySelector('c-opportunity-wizard-premium').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-premium').next();
                            break;
                        case '03':
                            this.template.querySelector('c-opportunity-wizard-revision-oficio').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-revision-oficio').save();
                            break;
                        case '04':
                            this.template.querySelector('c-opportunity-wizard-compatibilidad').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-compatibilidad').save();
                            break;
                        case '05':
                            this.template.querySelector('c-opportunity-wizard-complemento-paternidad').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-complemento-paternidad').save();
                            break;
                        case '06':
                            this.template.querySelector('c-opportunity-wizard-jubilacion').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-jubilacion').next();
                            break;
                        case '07':
                            this.template.querySelector('c-opportunity-wizard-consultoria-privada').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-consultoria-privada').save();
                            break;
                        case '08':
                            this.template.querySelector('c-opportunity-wizard-despido').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-despido').save();
                            break;
                        case '09':
                            this.template.querySelector('c-opportunity-wizard-discapacidad').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-discapacidad').save();
                            break;
                        case '10':
                            this.template.querySelector('c-opportunity-wizard-alta-medica').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-alta-medica').save();
                            break;
                        case '11':
                            this.template.querySelector('c-opportunity-wizard-seguro-vida').action = 'save';
                            this.template.querySelector('c-opportunity-wizard-seguro-vida').save();
                            break;
                        default:
                            break;
                    }
                    this.stopLoading();
                    return;
                }

                this.refs.service.classList.add('slds-hide');

                this._preventNext.opportunity = true;

                switch (this.service) {
                    case '01':
                        if (this.hasLimitedAccess) {
                            /* this.template.querySelector('c-opportunity-wizard-incapacidad-permanente-basic').classList.remove('slds-hide');

                            this.handleButtonUpdate({
                                detail: [
                                    {
                                        action: 'next',
                                        isVisible: false
                                    },
                                    {
                                        action: 'save',
                                        isVisible: true
                                    },
                                    {
                                        action: 'pay',
                                        isVisible: false
                                    }
                                ]
                            }); */

                            this.showNextButton = false;
                            this.showSaveButton = true;
                            this.showPayButton = false;
                            this.stopLoading();
                            break;
                        }
                        this.template.querySelector('c-opportunity-wizard-incapacidad-permanente').classList.remove('slds-hide');
                        this.stopLoading();
                        break;
                    case '02':
                        //this.template.querySelector('c-opportunity-wizard-premium').classList.remove('slds-hide');
                        this.showNextButton = true;
                        this.stopLoading();
                        break;
                    case '03':
                        //this.template.querySelector('c-opportunity-wizard-revision-oficio').classList.remove('slds-hide');

                        /*          this.handleButtonUpdate({
                                     detail: [
                                         {
                                             action: 'next',
                                             isVisible: false,
                                             
                                         },
                                         {
                                             action: 'save',
                                             isVisible: true,
                                             
                                         },
                                         {
                                             action: 'pay',
                                             isVisible: true                               
                                         }
                                     ]
                                 }); */

                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    case '04':
                        /* this.template.querySelector('c-opportunity-wizard-compatibilidad').classList.remove('slds-hide');

                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: true
                                }
                            ]
                        }); */

                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    case '05':
                        /* this.template.querySelector('c-opportunity-wizard-complemento-paternidad').classList.remove('slds-hide');

                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: false
                                }
                            ]
                        });
 */
                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = false;
                        this.stopLoading();
                        break;
                    /* case '06':
                        this.template.querySelector('c-opportunity-wizard-jubilacion').classList.remove('slds-hide');
                        this.stopLoading();
                        break; */
                    case '07':
                        /* this.template.querySelector('c-opportunity-wizard-consultoria-privada').classList.remove('slds-hide');

                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: true
                                }
                            ]
                        });
 */
                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    case '08':
                        /* this.template.querySelector('c-opportunity-wizard-despido').classList.remove('slds-hide');

                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: true
                                }
                            ]
                        }); */

                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    case '09':
                        /*  this.template.querySelector('c-opportunity-wizard-discapacidad').classList.remove('slds-hide');
 
                         this.handleButtonUpdate({
                             detail: [
                                 {
                                     action: 'next',
                                     isVisible: false
                                 },
                                 {
                                     action: 'save',
                                     isVisible: true
                                 },
                                 {
                                     action: 'pay',
                                     isVisible: true
                                 }
                             ]
                         }); */

                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;

                        this.stopLoading();
                        break;
                    case '10':
                        /* this.template.querySelector('c-opportunity-wizard-alta-medica').classList.remove('slds-hide');

                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: true
                                }
                            ]
                        });
 */
                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    case '11':
                        /* this.template.querySelector('c-opportunity-wizard-seguro-vida').classList.remove('slds-hide');


                        this.handleButtonUpdate({
                            detail: [
                                {
                                    action: 'next',
                                    isVisible: false
                                },
                                {
                                    action: 'save',
                                    isVisible: true
                                },
                                {
                                    action: 'pay',
                                    isVisible: true
                                }
                            ]
                        });
 */
                        this.showNextButton = false;
                        this.showSaveButton = true;
                        this.showPayButton = true;
                        this.stopLoading();
                        break;
                    default:
                        break;
                }
                break;
            case 'pay':
                switch (this.service) {
                    case '02':
                        this.template.querySelector('c-opportunity-wizard-premium').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-premium').next();
                        break;
                    case '03':
                        this.template.querySelector('c-opportunity-wizard-revision-oficio').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-revision-oficio').save();
                        break;
                    case '04':
                        this.template.querySelector('c-opportunity-wizard-compatibilidad').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-compatibilidad').save();
                        break;
                    case '05':
                        this.template.querySelector('c-opportunity-wizard-complemento-paternidad').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-complemento-paternidad').save();
                        break;
                    case '06':
                        this.template.querySelector('c-opportunity-wizard-jubilacion').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-jubilacion').save();
                        break;
                    case '07':
                        this.template.querySelector('c-opportunity-wizard-consultoria-privada').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-consultoria-privada').save();
                        break;
                    case '08':
                        this.template.querySelector('c-opportunity-wizard-despido').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-despido').save();
                        break;
                    case '09':
                        this.template.querySelector('c-opportunity-wizard-discapacidad').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-discapacidad').save();
                        break;
                    case '10':
                        this.template.querySelector('c-opportunity-wizard-alta-medica').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-alta-medica').save();
                        break;
                    case '11':
                        this.template.querySelector('c-opportunity-wizard-seguro-vida').action = 'pay';
                        this.template.querySelector('c-opportunity-wizard-seguro-vida').save();
                        break;
                    default:
                        break;
                }
                break;

            default:
                break;
        }
        console.log(event);
    }

    saveAccount() {
        var fields = {};

        [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
            fields[field.fieldName] = field.value;
        });

        this.template.querySelector('lightning-record-edit-form').submit(fields);
    }

    validateForm() {
        var fields = {};

        [...this.template.querySelectorAll('lightning-input-field')].forEach((field) => {
            fields[field.fieldName] = field.value;
        });

        if (
            this.currentUser
        ) {
            this._preventNext.account = !(fields?.LastName && this.service);

            return;
        }

        this._preventNext.account = !(
            fields?.FirstName &&
            fields?.LastName &&
            fields?.Phone &&
            fields?.Province__pc &&
            fields?.PersonBirthdate &&
            this.service
        );
    }

    close() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}