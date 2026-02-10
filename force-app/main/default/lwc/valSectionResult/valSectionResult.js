import { LightningElement, api, track } from 'lwc';
import getValoracionData from '@salesforce/apex/ValMainFlowController.getValoracionData';
import getPensionForValoracion from '@salesforce/apex/ValMainFlowController.getPensionForValoracion';
import getBuyerPersona from '@salesforce/apex/ValMainFlowController.getBuyerPersona';

export default class ValSectionResult extends LightningElement {
    @api valoracionId;
    @track isLoading = true;
    @track resultsMessage = '';
    @track resultsExplanation = '';
    @track resultsBenefits = '';
    @track resultsNextSteps = '';
    @track viability = '';
    @track expectedPension = '';
    @track expectedGrade = '';
    @track buyerPersona = '';
    @track dismissalCompensation = '';
    @track dismissalResult = '';
    @track insuranceAmount = '';
    @track arrears = '';
    @track increasedPension = '';
    @track buyerPersona = '';
    @track pension;

    htmlInjected = false;

    connectedCallback() {
        this.loadAllResultData();
    }

loadAllResultData() {
    this.isLoading = true;

    Promise.all([
        getValoracionData({ valoracionId: this.valoracionId }),
        getPensionForValoracion({ valoracionId: this.valoracionId }),
        getBuyerPersona({ valoracionId: this.valoracionId })
    ])
    .then(([val, pension, persona]) => {
        this.viability = val.ValorationViability__c;
        this.resultsMessage = val.ResultsMessage__c || '';
        this.resultsExplanation = val.ResultsExplanation__c || '';
        this.resultsBenefits = val.ResultsBenefits__c || '';
        this.resultsNextSteps = val.ResultsNextSteps__c || '';
        this.expectedPension = val.ExpectedPension__c || '';
        this.expectedGrade = val.ExpectedGrade__c || '';
        this.pension = pension || null;
        this.dismissalCompensation = val.DismissalCompensation__c || '';
        this.dismissalResult = val.DismissalResult__c || '';
        this.insuranceAmount = val.InsuranceAmount__c || '';
        this.arrears = val.Arrears__c || '';
        this.increasedPension = val.IncreasedPension__c || '';
        console.log('👤 Buyer Persona:', persona);
        this.buyerPersona = persona || '';
        this.isLoading = false;
    })
    .catch((error) => {
        console.error('❌ Error loading result data:', error);
        this.isLoading = false;
    });
}

    renderedCallback() {
        if (!this.isLoading && !this.htmlInjected) {
            this.injectHTML('resultsMessage', this.resultsMessage);
            this.injectHTML('resultsExplanation', this.resultsExplanation);
            this.injectHTML('resultsBenefits', this.resultsBenefits);
            this.injectHTML('resultsNextSteps', this.resultsNextSteps);
            this.htmlInjected = true;
        }
    }

    injectHTML(dataId, htmlContent) {
        const el = this.template.querySelector(`[data-id="${dataId}"]`);
        if (el) {
            el.innerHTML = htmlContent;
        }
    }

    get isPersona5() {
        return this.buyerPersona === 'persona_5';
    }

    get isPersona6() {
        return this.buyerPersona === 'persona_6';
    }

    get isPersona16() {
        return this.buyerPersona === 'persona_16';
    }

    get isIncapacidadPersona() {
        const allowed = [
            'persona_1', 'persona_2', 'persona_3',
            'persona_4', 'persona_8', 'persona_9', 'persona_11'
        ];
        return allowed.includes(this.buyerPersona);
    }

    get isViable() {
        return this.viability === 'Viable';
    }

    get isNotViable() {
        return this.viability === 'Inviable';
    }

    get isSeguimiento() {
        return this.viability === 'Seguimiento';
    }

    get isFuturible() {
        return this.viability === 'Futurible';
    }

    get hasBenefits() {
        return this.resultsBenefits && this.resultsBenefits.trim() !== '';
    }

    get viabilityClass() {
        return `result-details-box ${this.isViable ? 'viable' : this.isNotViable ? 'inviable' : this.isSeguimiento ? 'seguimiento' : ''}`;
    }

    // Computes benefit amount shown under expected pension gain
    get expectedBenefit() {
        if (!this.pension || !this.expectedGrade) return null;

        const grade = this.expectedGrade;
        if (grade === 'Absoluta') return this.pension.Ganancia_IPA__c;
        if (grade === 'Total' || grade === 'Total Cualificada') return this.pension.Ganancia_IPT__c;
        if (grade === 'Gran Invalidez') return this.pension.Ganancia_GI__c;

        return null;
    }

    get formattedExpectedGrade() {
    if (!this.expectedGrade) return null;
    return this.expectedGrade === 'Gran Invalidez'
        ? 'Gran Invalidez'
        : 'Incapacidad Permanente ' + this.expectedGrade;
    }
}