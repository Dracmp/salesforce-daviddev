import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi'; 
import getPermissionSets from '@salesforce/apex/Consultation131Controller.getPermissionSets';
import USER_ID from '@salesforce/user/Id';
import LightningAlert from 'lightning/alert';
import { CloseActionScreenEvent } from 'lightning/actions';

const PERMISSION_SET_NAMES = ['Consultation_131_Request', 'Consultation_131_Review'];
const FIELDS = ['Case.OwnerId', 'Case.CreatedById', 'Case.Id'];

export default class Consultation131WrapperLWC extends LightningElement {
    @api recordId;
    @api objectApiName;
    showConsultation131Review = false;
    showConsultation131 = false;

    caseOwnerId;
    caseCreatedById;
    userId = USER_ID;

    connectedCallback() {
        this.checkPermissions();
    }

    async checkPermissions() {
        try {
            const permissionSetMap = await getPermissionSets({ permissionSetNames: PERMISSION_SET_NAMES });
            const hasRequestPermission = permissionSetMap['Consultation_131_Request'];
            const hasReviewPermission = permissionSetMap['Consultation_131_Review'];
            this.evaluateComponents(hasRequestPermission, hasReviewPermission);
        } catch (error) {
            console.error('Error checking permissions:', error);
            LightningAlert.open({
                message: 'Error al verificar los permisos del usuario.',
                theme: 'error',
                label: 'Error',
            });
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    getCaseDetails({ error, data }) {
        if (this.objectApiName === 'Case' && data) {
            this.caseOwnerId = data.fields.OwnerId.value;
            this.caseCreatedById = data.fields.CreatedById.value;
        } else if (error) {
            console.error('Error fetching case details:', error);
        }
    }

    evaluateComponents(hasRequestPermission, hasReviewPermission) {
        const isOwner = this.caseOwnerId === this.caseCreatedById;
        const isCreator = USER_ID === this.caseCreatedById;
        
        if (hasReviewPermission && !isCreator && this.objectApiName === 'Case') {
            this.showConsultation131Review = true;
            this.showConsultation131 = false;
        } else if (hasRequestPermission && isCreator && this.objectApiName === 'Case') {
            this.showConsultation131 = true;
            this.showConsultation131Review = false;
        } else if (this.objectApiName !== 'Case' && hasRequestPermission){
          this.showConsultation131 = true;
          this.showConsultation131Review = false;
        }else {
            this.handleAlertClick();
        }
    }

    async handleAlertClick() {
        await LightningAlert.open({
            message: 'No tienes permiso para ver esta consulta.',
            theme: 'error',
            label: 'Error!',
        });
        this.handleCloseModal();
    }

    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleCloseModal(event) {
        this.closeModal();
    }
}