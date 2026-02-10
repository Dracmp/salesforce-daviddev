import { LightningElement, api, track, wire } from 'lwc';
import getDiseasesForContext from '@salesforce/apex/ValSectionMedicalDataController.getDiseasesForContext';
import hasPendingDiseaseQuestions from '@salesforce/apex/ValSectionMedicalDataController.hasPendingDiseaseQuestions';
import { refreshApex } from '@salesforce/apex';

export default class ValSectionMedicalData extends LightningElement {
    @api valoracionId;

    @track diseases = [];
    @track hasUnanswered = false;
    @track flowInputVariables = [];
    @track flowKey;

    wiredDiseasesResult;

    @wire(getDiseasesForContext, { valoracionId: '$valoracionId' })
    wiredDiseases(result) {
        this.wiredDiseasesResult = result;

        if (result.data) {
            console.log('✅ Raw data from Apex:', JSON.stringify(result.data));

            // Precompute display values and separators
            const completed = result.data.filter(d => d.QuestionsAnswered__c);
            const enriched = completed.map((d, index) => {
                return {
                    ...d,
                    displayNextVisit: d.Next_Visit__c ? d.Next_Visit__c : 'No prevista',
                    showSeparator: index < completed.length - 1
                };
            });

            this.diseases = enriched;

            const unanswered = result.data.filter(d => !d.QuestionsAnswered__c);
            this.hasUnanswered = unanswered.length > 0;

            console.log('⏳ Unanswered count:', unanswered.length);
            console.log('🚦 hasUnanswered =', this.hasUnanswered);

            if (this.hasUnanswered) {
                this.flowInputVariables = [
                    {
                        name: 'recordId',
                        type: 'String',
                        value: this.valoracionId
                    }
                ];
                this.flowKey = Date.now();
            }
        } else if (result.error) {
            console.error('❌ Error in @wire getDiseasesForContext:', result.error);
        }
    }

    handleFlowStatusChange(event) {
        console.log('🔁 Flow status changed:', event.detail.status);
        if (event.detail.status === 'FINISHED') {
            console.log('🎉 Flow finished — refreshing Apex data');
            refreshApex(this.wiredDiseasesResult);
        }
    }
}