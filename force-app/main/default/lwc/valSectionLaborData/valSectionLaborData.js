import { LightningElement, api, track } from 'lwc';
import getLaborSituationDetailForValoracion from '@salesforce/apex/ValMainFlowController.getLaborSituationDetailForValoracion';

export default class ValSectionLaborData extends LightningElement {
    @api valoracionId;
    @track laborsituation;
    @track isLoading = true;

    connectedCallback() {
        console.log('🔄 [ValSectionLaborData] cargando datos para valoracionId:', this.valoracionId);
        Promise.all([
            getLaborSituationDetailForValoracion({ valoracionId: this.valoracionId }),
        ])
        .then(([laborsituationResult]) => {
            this.laborsituation = laborsituationResult;
            this.isLoading = false;
            console.log('✅ [ValSectionLaborData] Situacion Laboral:', this.laborsituation);
        })
        .catch(error => {
            console.error('❌ [ValSectionLaborData] Error:', error);
            this.isLoading = false;
        });
    }

    get hasLaborSituation() {
        return this.laborsituation != null;
    }
}