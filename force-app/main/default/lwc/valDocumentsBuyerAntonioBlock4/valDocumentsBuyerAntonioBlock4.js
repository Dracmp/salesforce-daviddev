import getValorationResult from '@salesforce/apex/ValDocumentsBuyerAntonioController.getValorationResult';
import { api, LightningElement, track } from 'lwc';

export default class ValDocumentsBuyerAntonioBlock4 extends LightningElement {

    @api valid;
    @track val;
    rejected = false

    showSpinner = true

    rejectedLink;

    LABELS =  {
        YourValorationTitle: 'Tu valoración',
        YourValorationSubtitle: 'DE INCAPACIDAD PERMANENTE',
        YourValorationBody: 'Valoración finalizada',

        ValorationResultsTitle: 'Resultado de tu valoración',
        ValorationResultsSubtitle: 'GRADO Y PENSIÓN QUE COBRARÍAS',
        ValorationResultsBody: 'Tu valoración ha Sido realizada y hemos determinado que ',
        ValorationResultGreen: 'tu caso es viable',
        ValorationResultRed: 'tu caso no es viable',
        ValorationBodyAfterGreen: '. A continuación puedes ver los detalles.',
        
        PensionIncreaseTitle: 'Aumento de pensión',
        PensionIncreaseSubtitle: 'BENEFICIOS ADICIONALES',
        PensionIncreaseBody: 'Según los datos y documentos aportados podrías obtener los siguientes beneficios que aumentarían la cuantía de tu pensión:'
    }


    connectedCallback() {

        getValorationResult({ recordId: this.valid})
        .then(result => {
            this.val = result;

            if (this.val.BuyerPersona__c === 'persona_16') {
                this.LABELS.YourValorationSubtitle = 'de complemento por paternidad';
            } else if (this.val.BuyerPersona__c === 'persona_1') {
                this.LABELS.YourValorationSubtitle = 'de Incapacidad Permanente';
            } else if (this.val.BuyerPersona__c === 'persona_2') {
                this.LABELS.YourValorationSubtitle = 'de impugnación de alta médica';
            } else if (this.val.BuyerPersona__c === 'persona_3') {
                this.LABELS.YourValorationSubtitle = 'de revisión de grado superior';
            } else if (this.val.BuyerPersona__c === 'persona_4') {
                this.LABELS.YourValorationSubtitle = 'de Incapacidad Permanente';
            } else if (this.val.BuyerPersona__c === 'persona_5') {
                this.LABELS.YourValorationSubtitle = 'de reclamación de despido';
            } else if (this.val.BuyerPersona__c === 'persona_6') {
                this.LABELS.YourValorationSubtitle = 'de seguro de vida';
            } else if (this.val.BuyerPersona__c === 'persona_9') {
                this.LABELS.YourValorationSubtitle = 'de Incapacidad Permanente';
            } else if (this.val.BuyerPersona__c === 'persona_10') {
                this.LABELS.YourValorationSubtitle = 'de reconocimiento de discapacidad';
            } else if (this.val.BuyerPersona__c === 'persona_11') {
                this.LABELS.YourValorationSubtitle = 'de Incapacidad Permanente';
            } else if (this.val.BuyerPersona__c === 'persona_7') {
                this.LABELS.YourValorationSubtitle = '';
            } else if (this.val.BuyerPersona__c === 'persona_8') {
                this.LABELS.YourValorationSubtitle = 'de Incapacidad Permanente';
            } else if (this.val.BuyerPersona__c === 'persona_14') {
                this.LABELS.YourValorationSubtitle = '';
            } else if (this.val.BuyerPersona__c === 'persona_17') {
                this.LABELS.YourValorationSubtitle = '';
            }

            if(/Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini/i.test(navigator.userAgent)) {
                this.rejectedLink = "tel:+34934195431";
            }else{
                this.rejectedLink = "mailto:valoraciones@campmanyabogados.com";
            }

            this.showSpinner = false;
        })
        .catch(error => {
            console.error('ERROR: ', error)
        })

    }
}