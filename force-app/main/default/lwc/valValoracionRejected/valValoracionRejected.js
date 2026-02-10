import { api, LightningElement, track } from 'lwc';

//Apex
import getFilteredDocuments from '@salesforce/apex/ValMainDocumentTypificationController.getRejectedDocuments';
import getObjectType from '@salesforce/apex/ValMainDocumentTypificationController.getObjectType';

export default class ValValoracionRejected extends LightningElement {
    @api recordId;

    client;
    sObjectType;
    @track selectedDoc;

    @track showTipificationModal = false;

    COLUMNS = [
        {label: 'Nombre', fieldName: 'docTypeUrl', type: 'url', typeAttributes: {label: { fieldName: 'name' },target: '_self'}},
        {label: 'Tipo', fieldName: 'type', type: 'text'},
        {label: 'Motivo de rechazo', fieldName: 'rejectedReason', type: 'text'},
    ]
    

    async connectedCallback() {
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
                    isVidaLaboral: doc.type === 'Vida Laboral',
                    isBasesCotizacion: doc.type === 'Bases de Cotización',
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
                    urlValoracion: '/'+ doc.valoracionId,
                };
            });

            if (this.sObjectType === 'Account') {
                this.COLUMNS = [
                    ...this.COLUMNS,
                    {label: 'Valoracion', fieldName: 'urlValoracion', type: 'url', typeAttributes: {label: { fieldName: 'valoracionName' },target: '_self'}}
                ];
            }
        })
        .catch(error => {
            console.error('Error:', error);
        });
    }
}