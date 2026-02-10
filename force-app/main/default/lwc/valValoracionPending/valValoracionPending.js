import { api, LightningElement, track } from 'lwc';

//Apex
import getFilteredDocuments from '@salesforce/apex/ValMainDocumentTypificationController.getFilteredDocuments';
import getObjectType from '@salesforce/apex/ValMainDocumentTypificationController.getObjectType';
export default class ValValoracionPending extends LightningElement {
    @api recordId;

    client;
    sObjectType
    @track selectedDoc;

    @track showTipificationModal = false;
    @track showDiscardModal = false;

    connectedCallback() {
        this.getDocuments();
    }

    @api
    async getDocuments(){
        this.sObjectType = await getObjectType({recordId: this.recordId})

        getFilteredDocuments({ recordId: this.recordId, mode: this.sObjectType })
            .then(result => {
                this.client = result[0];
                // Agregar la propiedad `is + Documento` a cada documento según su tipo
                this.client.documentList = this.client.documentList.map(doc => {
                    return {
                        ...doc,
                        isDni: doc.type === 'DNI',
                        isCertSerPrestados: doc.type === 'Certificado Servicios Prestados',
                        isParteBaja: doc.type === 'Parte Baja',
                        isResolucionParo: doc.type === 'Resolución Paro',
                        isVidaLaboral: doc.type === 'Vida Laboral' || doc.type === 'Documentos VL',
                        isBasesCotizacion: doc.type === 'Bases de Cotización' || doc.type === 'Documentos BC',
                        isInformeMedico: doc.type === 'Informe médico',
                        isCertificadoIAE: doc.type === 'Certificado IAE',
                        isContratoTrabajo: doc.type === 'Contrato de trabajo',
                        isIMSDictamen: doc.type === 'IMS/dictamen',
                        isCartaDespido: doc.type === 'Carta de despido',
                        isFiniquito: doc.type === 'Finiquito',
                        isCondicionesParticulares: doc.type === 'Condiciones Particulares',
                        isCondicionesGenerales: doc.type === 'Condiciones Generales',
                        isCuestionarioSalud: doc.type === 'Cuestionario de salud',
                        isInformeEmpleo: doc.type === 'Informe Demandante Empleo',
                        isGradoDiscapacidad: doc.type === 'Resolución discapacidad',
                        isDependencia: doc.type === 'Resolución dependencia',
                        isServiciosPrestados: doc.type === 'Certificado Servicios Prestados',
                        isNombramiento: doc.type === 'Nombramiento',
                        isNomina: doc.type === 'Nómina',
                        isCertificadoDefuncion: doc.type === 'Certificado de defunción',
                        isLibroFamilia: doc.type === 'Libro de familia',
                        isINSSResolution: doc.type === 'Resolución inicial INSS IP' || doc.type === 'Resolución INSS',
                        isSentencia: doc.type === 'Sentencia',
                        isSeguroDeVida: doc.type === 'Seguro de vida',
                        isInformeSintesis: doc.type == 'Informe síntesis / Dictamen ICAMS (CAT)',
                        isRecargoPrestaciones: doc.type === 'Recargo de prestaciones',
                        urlValoracion: '/'+ doc.valoracionId,
                    };
                });
            })
            .catch(error => {
                console.error('Error:', error);
            });
    }

    actions(event) {
        const docId = event.target.dataset.id;
        const type = event.target.dataset.name;

        this.client.documentList.forEach(doc => {
            if (doc.id === docId) {
                this.selectedDoc = doc;
            }   
        });

        if (type === 'tipification') {
            this.showTipificationModal = true;
        }

        if(type === 'discard') {
            this.showDiscardModal = true;
        }
    }
    handleCloseModal(event) {
        this.client.documentList = this.client.documentList.filter((item) => item.id !== event.detail.Id);
        this.showTipificationModal = false;
        this.showDiscardModal = false;
    }

    handleCancel() {
        this.showTipificationModal = false;
        this.showDiscardModal = false;
    }

    handleSave(){
        const child = this.showTipificationModal ? this.template.querySelector('c-val-modal-typification') : this.showDiscardModal ? this.template.querySelector('c-val-modal-discard') : '';
        child.handleSave();
    }

    // Método para verificar si el tipo es "dni"
    docIsDni(doc) {
        return doc.type === 'dni';
    }

    // Método para verificar si el registro es una cuenta
    get isAccountRecord() {
        return this.sObjectType === 'Account'
    }
}