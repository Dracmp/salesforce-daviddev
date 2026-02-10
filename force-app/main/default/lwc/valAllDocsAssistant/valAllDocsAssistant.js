import getDocumentsForValoracion from '@salesforce/apex/ValDocumentsHelper.getDocumentsForValoracion';
import { api, LightningElement, track } from 'lwc';

export default class ValAllDocsAssistant extends LightningElement {
    @api recordId;
    @track showSpinner = true;

    juridicoDocs = [];
    medicoDocs = [];
    otrosDocs = [];
    buyerPersona;
    medicoEnabled = false;

    activeSections = ['juridico', 'medico', 'otros'];

    connectedCallback() {
        console.log('📌 LWC valAllDocsAssistant cargado');
        console.log('📌 RecordId recibido:', this.recordId);
    
        getDocumentsForValoracion({ valoracionId: this.recordId })
            .then((docs) => {
                console.log('✅ Documentos obtenidos:', docs);
    
                // 🔍 Clasificamos los documentos
                this.juridicoDocs = docs.filter(doc => doc.category === 'juridico');
                this.medicoDocs = docs.filter(doc => doc.category === 'medico' || doc.diseaseDetailId);
                this.otrosDocs = docs.filter(doc => doc.category === 'otros');
    
                console.log('📂 Jurídico:', this.juridicoDocs);
                console.log('📂 Médico:', this.medicoDocs);
                console.log('📂 Otros:', this.otrosDocs);
    
                // 👤 Buyer Persona
                if (docs.length > 0) {
                    this.buyerPersona = docs[0].buyerPersona;
                }
    
                // 🩺 Validamos si debe mostrar sección médica
                const buyerPersonasConMedico = [
                    'persona_1', 'persona_2', 'persona_3', 'persona_4',
                    'persona_6', 'persona_8', 'persona_9', 'persona_10', 'persona_11'
                ];
                this.medicoEnabled = buyerPersonasConMedico.includes(this.buyerPersona);
    
                console.log(`🩺 medicoEnabled = ${this.medicoEnabled}`);
                this.showSpinner = false;
            })
            .catch(error => {
                console.error('❌ Error al obtener documentos:', error);
                this.showSpinner = false;
            });
    }

    get hasJuridicoDocs() {
        return this.juridicoDocs.length > 0;
    }

    get hasMedicoDocs() {
        return this.medicoDocs.length > 0;
    }

    get hasOtrosDocs() {
        return this.otrosDocs.length > 0;
    }
    get mostrarRequisitosMedicos() {
        return this.medicoEnabled && this.hasMedicoDocs;
    }
}