import { api, LightningElement, track } from 'lwc';

export default class ValModalTypification extends LightningElement {
    @api doc;
    @api client;

    @track disabledTypification = false;
    @track disabledValoracion = false;

    @track isPdf = false;
    @track isImage = false;

    // @track isDNI = false;
    // @track isInformeMedico = false;
    // @track isCertificadoIAE = false;
    // @track isContratoTrabajo = false;

    imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'svg', 'webp'];

    connectedCallback() {
        this.initData();
        console.log('doc: ', this.doc)
    }

    initData() {
        this.disabledTypification = this.doc.type && this.doc.type.trim() !== '';
        this.disabledValoracion = this.doc.valoracionId && this.doc.valoracionId.trim() !== '';
        this.isPdf = this.doc.extension.toLowerCase() === 'pdf';
        this.isImage = this.imageExtensions.includes(this.doc.extension.toLowerCase());
        this.setTypificationComponent();
    }

    setTypificationComponent() {
        // if (this.doc.type === 'DNI') this.isDNI = true;
        // if (this.doc.type === 'Informe médico') this.isInformeMedico = true;
        // if (this.doc.type === 'Certificado IAE') this.isCertificadoIAE = true;
    }

    // Función para verificar si una extensión es de imagen
    isImageExtension(fileName) {
        const extension = fileName.split('.').pop().toLowerCase();
        return this.imageExtensions.includes(extension);
    }

    @api
    handleSave() {
        //Se comprueba que todos los campos se rellenaron bien
        let allValid = [...this.template.querySelectorAll(".ob-input")];
        let isValid = allValid.reduce((validSoFar, inputFields) => {
            inputFields.reportValidity();
            return validSoFar && inputFields.reportValidity();
        }, true);

        if (isValid) {
            if (this.doc.type === 'DNI') {
                const child = this.template.querySelector('c-val-typification-dni');
                child.createTypification();
            }

            if (this.doc.type === 'Informe médico') {
                const child = this.template.querySelector('c-val-typification-informe-medico');
                child.createTypification();
            }

            if (this.doc.type === 'Certificado IAE') {
                const child = this.template.querySelector('c-val-typification-certificado-i-a-e');
                child.createTypification();
            }

            if (this.doc.type === 'Contrato de trabajo') {
                const child = this.template.querySelector('c-val-typification-contrato-trabajo');
                child.createTypification();
            }

            if (this.doc.type === 'Resolución Paro') {
                const child = this.template.querySelector('c-val-typification-resolucion-paro');
                child.createTypification();
            }

            if (this.doc.type === 'Parte Baja') {
                const child = this.template.querySelector('c-val-typification-parte-baja');
                child.createTypification();
            }

            if (this.doc.type === 'IMS/dictamen') {
                const child = this.template.querySelector('c-val-typification-i-m-s-dictamen');
                child.createTypification();
            }

            if (this.doc.type === 'Carta de despido') {
                const child = this.template.querySelector('c-val-typification-carta-despido');
                child.createTypification();
            }

            if (this.doc.type === 'Finiquito') {
                const child = this.template.querySelector('c-val-typification-finiquito');
                child.createTypification();
            }

            if (this.doc.type === 'Condiciones Particulares') {
                const child = this.template.querySelector('c-val-typification-condiciones-particulares');
                child.createTypification();
            }

            if (this.doc.type === 'Condiciones Generales') {
                const child = this.template.querySelector('c-val-typification-condiciones-generales');
                child.createTypification();
            }

            if (this.doc.type === 'Cuestionario de salud') {
                const child = this.template.querySelector('c-val-typification-cuestionario-salud');
                child.createTypification();
            }

            if (this.doc.type === 'Informe Demandante Empleo') {
                const child = this.template.querySelector('c-val-typification-informe-empleo');
                child.createTypification();
            }

            if (this.doc.type === 'Resolución discapacidad') {
                const child = this.template.querySelector('c-val-typification-grado-discapacidad');
                child.createTypification();
            }

            if (this.doc.type === 'Resolución dependencia') {
                const child = this.template.querySelector('c-val-typification-dependencia');
                child.createTypification();
            }

            if (this.doc.type === 'Certificado Servicios Prestados') {
                const child = this.template.querySelector('c-val-typification-servicios-prestados');
                child.createTypification();
            }
            
            if (this.doc.type === 'Nombramiento') {
                const child = this.template.querySelector('c-val-typification-clases-pasivas');
                child.createTypification();
            }
            if (this.doc.type === 'Nómina') {
                const child = this.template.querySelector('c-val-typification-nomina');
                child.createTypification();
            }
            if (this.doc.type === 'Certificado de defunción') {
                const child = this.template.querySelector('c-val-typification-certificado-defuncion');
                child.createTypification();
            }
            if (this.doc.type === 'Libro de familia') {
                const child = this.template.querySelector('c-val-typification-libro-familia');
                child.createTypification();
            }
            if (this.doc.type === 'Vida Laboral' || this.doc.type === 'Documentos VL') {
                const child = this.template.querySelector('c-val-typification-vida-laboral');
                child.createTypification();
            }
            if (this.doc.type === 'Bases de Cotización' || this.doc.type === 'Documentos BC') {
                const child = this.template.querySelector('c-val-typification-base-cotizacion');
                child.createTypification();
            }
            if (this.doc.type === 'Resolución inicial INSS IP' || this.doc.type === 'Resolución INSS') {
                const child = this.template.querySelector('c-val-typification-resolucion-i-n-s-s');
                child.createTypification();
            }

            if (this.doc.type === 'Sentencia') {
                const child = this.template.querySelector('c-val-typification-sentencia');
                child.createTypification();
            }

            if (this.doc.type === 'Seguro de vida') {
                const child = this.template.querySelector('c-val-typification-seguro-de-vida');
                child.createTypification();
            }

            if (this.doc.type === 'Informe síntesis / Dictamen ICAMS (CAT)') {
                const child = this.template.querySelector('c-val-typification-informe-sintesis');
                child.createTypification();
            }

            if (this.doc.type === 'Recargo de prestaciones') {
                const child = this.template.querySelector('c-val-typification-recargo-prestaciones');
                child.createTypification();
            }
        }
    }

    handleCloseModal(event) {
        this.dispatchEvent(new CustomEvent('closemodal', { detail: { Id: event.detail.Id } }));
    }

    handleOnChange(event) {
        this.doc = { ...this.doc, [event.target.name]: event.target.value };
    }

    handleOnChangeType(event) {
        const type = event.target.value;
        this.doc = {
            ...this.doc, // Mantener el resto de las propiedades
            type: event.target.value,
            isDni: type === 'DNI',
            isCertSerPrestados: type === 'Certificado Servicios Prestados',
            isParteBaja: type === 'Parte Baja',
            isResolucionParo: type === 'Resolución Paro',
            isVidaLaboral: type === 'Vida Laboral' || type === 'Documentos VL',
            isBasesCotizacion: type === 'Bases de Cotización' || type === 'Documentos BC',
            isInformeMedico: type === 'Informe médico',
            isCertificadoIAE: type === 'Certificado IAE',
            isContratoTrabajo: type === 'Contrato de trabajo',
            isIMSDictamen: type === 'IMS/dictamen',
            isCartaDespido: type === 'Carta de despido',
            isFiniquito: type === 'Finiquito',
            isCondicionesParticulares: type === 'Condiciones Particulares',
            isCondicionesGenerales: type === 'Condiciones Generales',
            isCuestionarioSalud: type === 'Cuestionario de salud',
            isInformeEmpleo: type === 'Informe Demandante Empleo',
            isGradoDiscapacidad: type === 'Resolución discapacidad',
            isDependencia: type === 'Resolución dependencia',
            isServiciosPrestados: type === 'Certificado Servicios Prestados',
            isNombramiento: type === 'Nombramiento',
            isNomina: type === 'Nómina',
            isCertificadoDefuncion: type === 'Certificado de defunción',
            isLibroFamilia: type === 'Libro de familia',
            isINSSResolution: type === 'Resolución inicial INSS IP' || type === 'Resolución INSS',
            isSentencia: type === 'Sentencia',
            isSeguroDeVida: type === 'Seguro de vida',
            isInformeSintesis: type == 'Informe síntesis / Dictamen ICAMS (CAT)',
            isRecargoPrestaciones: type === 'Recargo de prestaciones',
        };
    }

    get valoracionesOptions() {
        return this.client.valorationList.map(client => {
            return { label: client.Name, value: client.Id };
        });
    }

    get showTypification() {
        return (this.doc.type !== null && this.doc.valoracionId !== null) && (this.doc.type !== '' && this.doc.valoracionId !== '');
    }
}