import { LightningElement, track } from 'lwc';

import saveLead from '@salesforce/apex/FormComplementoPaternidad2025Controller.createLead';
import calculateArrearsFromLWC from '@salesforce/apex/FormComplementoPaternidad2025Controller.calculateArrearsFromLWC';

export default class FormComplementoPaternidad2025 extends LightningElement {

    @track lead = {};
    @track resultado;
    @track atrasos = 0;
    @track mensajeViabilidad = '';
    @track isLoading = false;
    @track provinciaOptions = [
        { label: 'Álava', value: 'Álava' },
        { label: 'Albacete', value: 'Albacete' },
        { label: 'Alicante', value: 'Alicante' },
        { label: 'Almería', value: 'Almeria' },
        { label: 'Asturias', value: 'Asturias' },
        { label: 'Ávila', value: 'Avila' },
        { label: 'Badajoz', value: 'Badajoz' },
        { label: 'Barcelona', value: 'Barcelona' },
        { label: 'Burgos', value: 'Burgos' },
        { label: 'Cáceres', value: 'Caceres' },
        { label: 'Cádiz', value: 'Cadiz' },
        { label: 'Cantabria', value: 'Cantabria' },
        { label: 'Castellón', value: 'Castellon' },
        { label: 'Ciudad Real', value: 'Ciudad Real' },
        { label: 'Córdoba', value: 'Cordoba' },
        { label: 'A Coruña', value: 'A Coruna' },
        { label: 'Cuenca', value: 'Cuenca' },
        { label: 'Girona', value: 'Girona' },
        { label: 'Granada', value: 'Granada' },
        { label: 'Guadalajara', value: 'Guadalajara' },
        { label: 'Guipúzcoa', value: 'Guipúzcoa' },
        { label: 'Huelva', value: 'Huelva' },
        { label: 'Huesca', value: 'Huesca' },
        { label: 'Islas Baleares', value: 'Islas Baleares' },
        { label: 'Jaén', value: 'Jaén' },
        { label: 'León', value: 'León' },
        { label: 'Lleida', value: 'Lleida' },
        { label: 'Lugo', value: 'Lugo' },
        { label: 'Madrid', value: 'Madrid' },
        { label: 'Málaga', value: 'Málaga' },
        { label: 'Murcia', value: 'Murcia' },
        { label: 'Navarra', value: 'Navarra' },
        { label: 'Ourense', value: 'Orense' },
        { label: 'Palencia', value: 'Palencia' },
        { label: 'Las Palmas', value: 'Las Palmas' },
        { label: 'Pontevedra', value: 'Pontevedra' },
        { label: 'La Rioja', value: 'La Rioja' },
        { label: 'Salamanca', value: 'Salamanca' },
        { label: 'Segovia', value: 'Segovia' },
        { label: 'Sevilla', value: 'Sevilla' },
        { label: 'Soria', value: 'Soria' },
        { label: 'Tarragona', value: 'Tarragona' },
        { label: 'Santa Cruz de Tenerife', value: 'Santa Cruz de Tenerife' },
        { label: 'Teruel', value: 'Teruel' },
        { label: 'Toledo', value: 'Toledo' },
        { label: 'Valencia', value: 'Valencia' },
        { label: 'Valladolid', value: 'Valladolid' },
        { label: 'Vizcaya', value: 'Vizcaya' },
        { label: 'Zamora', value: 'Zamora' },
        { label: 'Zaragoza', value: 'Zaragoza' },
        { label: 'Ceuta', value: 'Ceuta' },
        { label: 'Melilla', value: 'Melilla' }
    ];

    connectedCallback() {
        const url = window.location.href;
        this.setLeadSourceFromUrl(url);
    }

    setLeadSourceFromUrl(url) {
        const urlParams = new URLSearchParams(new URL(url).search);
        const source = urlParams.get('utm_source');
        const campaign = urlParams.get('utm_campaign');
        const medium = urlParams.get('utm_medium');
        const term = urlParams.get('utm_term');
        const content = urlParams.get('utm_content');

        if (!this.lead) this.lead = {};
        if (source) this.lead.UTM_Source__c = source.toLowerCase();
        if (campaign) this.lead.UTM_Campaign__c = campaign;
        if (medium) this.lead.UTM_Medium__c = medium;
        if (term) this.lead.UTM_Term__c = term;
        if (content) this.lead.UTM_Content__c = content;    

        console.log('🟢 UTM params capturados:', {
            source: this.lead.UTM_Source__c,
            campaign: this.lead.UTM_Campaign__c,
            medium: this.lead.UTM_Medium__c,
            term: this.lead.UTM_Term__c,
            content: this.lead.UTM_Content__c
        });

        this.lead = { ...this.lead };
    }

    currentPage = 1;
    get isFirstPage() { return this.currentPage === 1; }
    get isSecondPage() { return this.currentPage === 2; }
    get isThirdPage() { return this.currentPage === 3; }
    get isViable() { return this.resultado && this.resultado.esViable; }

    get prestacionOptions() {
        return [
            { label: 'Selecciona una opción', value: '' },
            { label: 'Incapacidad permanente', value: 'Incapacidad' },
            { label: 'Jubilación', value: 'Jubilacion' },
            { label: 'Viudedad', value: 'Viudedad' }
        ];
    }

    get hijosOptions() {
        return [
            { label: 'Selecciona una opción', value: '' },
            { label: '1', value: '1' },
            { label: '2', value: '2' },
            { label: '3', value: '3' },
            { label: '4 o más', value: '4 o más' }
        ];
    }

    get showPensionQuestion() {
        const raw = this.lead.ResolutionDatePaternity__c;
        if (!raw) return false;
        const fecha = new Date(raw);
        return fecha >= new Date('2021-02-04');
    }

    get showPensionAmounts() {
        const parentDate = this.lead.ResolutionDateMother__c;
        const mainDate = this.lead.ResolutionDatePaternity__c;
        if (!parentDate || !mainDate) return false;
        const parent = new Date(parentDate);
        const main = new Date(mainDate);
        const cutoff = new Date('2021-02-04');
        return parent >= cutoff && main >= cutoff;
    }

    get showPensionAmountField() {
        const mainRaw = this.lead.ResolutionDatePaternity__c;
        const parentRaw = this.lead.ResolutionDateMother__c;
        const children = parseInt(this.lead.Children__c || '0');
        if (!mainRaw || isNaN(children)) return false;
        const mainDate = new Date(mainRaw);
        const parentDate = parentRaw ? new Date(parentRaw) : null;
        const cutoff = new Date('2021-02-04');
        const isMainInEarlyRange = mainDate >= new Date('2016-01-01') && mainDate < cutoff;
        const isParentLater = mainDate && parentDate >= cutoff;
        return (isMainInEarlyRange && children > 1) || isParentLater;
    }

    get showPensionPaternityParentDate() {
        const rawDate = this.lead.ResolutionDatePaternity__c;
        const hasPension = this.lead.HasPensionMother__c === true;
        if (!rawDate || !hasPension) return false;
        const resolutionDate = new Date(rawDate);
        const cutoffDate = new Date('2021-02-04');
        return resolutionDate >= cutoffDate;
    }

    get cuantiaMensual2025() {
        const fechaRaw = this.lead.ResolutionDatePaternity__c;
        const hijos = parseInt(this.lead.Children__c || '0');
        const basePension = parseFloat(this.lead.PensionAmount__c || '0');

        if (!fechaRaw || isNaN(hijos)) return 0;

        const fecha = new Date(fechaRaw);
        const corte = new Date('2021-02-04');

        if (fecha >= corte) {
            return (35.90 * hijos * 14).toFixed(2);
        }

        if (hijos < 2 || isNaN(basePension) || basePension <= 0) {
            return 0;
        }

        let porcentaje = 0;
        if (hijos === 2) porcentaje = 0.05;
        else if (hijos === 3) porcentaje = 0.10;
        else if (hijos >= 4) porcentaje = 0.15;

        return (basePension * porcentaje * 14).toFixed(2);
    }

    evaluarViabilidad() {
        const fecha = new Date(this.lead.ResolutionDatePaternity__c);
        const limite = new Date('2021-02-04');
        const hijos = parseInt(this.lead.Children__c);
        if (fecha < limite && hijos === 1) {
            return { esViable: false, mensaje: 'Inviable: Lo sentimos, para solicitar el complemento, si tu pensión fue reconocida antes de 03/02/2021, es necesario tener 2 o más hijos.' };
        }
        if (fecha >= limite && this.lead.HasPensionMother__c) {
            const pensionPadre = parseFloat(this.lead.PensionAmount__c || 0);
            const pensionOtro = parseFloat(this.lead.PensionAmountMother__c || 0);
            if (pensionPadre >= pensionOtro) {
                return { esViable: false, mensaje: 'Inviable: Lo sentimos, si el padre cobra lo mismo o más que el otro progenitor no es viable solicitar el complemento.' };
            } else {
                return { esViable: true, mensaje: 'Viable: ¡Ojo! Dependiendo del caso, el otro progenitor podría perder su complemento.' };
            }
        }
        return { esViable: true, mensaje: 'Tu caso cumple los requisitos para solicitar el complemento. Puedes continuar.' };
    }

    async calcularAtrasos() {
        try {
            const result = await calculateArrearsFromLWC({
                resolutionDate: this.lead.ResolutionDatePaternity__c,
                children: parseInt(this.lead.Children__c || '0'),
                basePension: parseFloat(this.lead.PensionAmount__c || '0')
            });
            this.atrasos = result.toFixed(2);
            this.cuantiaMensual = this.cuantiaMensual2025;
        } catch (error) {
            console.error('❌ Error al calcular atrasos desde Apex:', error);
            this.atrasos = 0;
        }
    }

    get preventNext() {
        const fecha = this.lead.ResolutionDatePaternity__c;
        const hijos = parseInt(this.lead.Children__c || '0');
        const pension = parseFloat(this.lead.PensionAmount__c || '0');
        const isBefore2021 = fecha && new Date(fecha) < new Date('2021-02-04');
        if (!fecha || hijos < 1) return true;
        if (isBefore2021 && pension <= 0) return true;
        if (this.mensajeViabilidad !== '') return true;
        return false;
    }

    get nextButtonLabel() {
        return this.isLoading ? 'Enviando…' : 'Siguiente';
    }

    async handleNext() {
        if (this.isLoading) return;
        this.isLoading = true;

        if (this.currentPage === 1) {
            this.resultado = this.evaluarViabilidad();
            if (this.resultado.esViable) {
                await this.calcularAtrasos();
                this.currentPage = 2;
                this.scrollToFormTop(); // 👈 scroll after step 1 → 2
            }
        } else if (this.currentPage === 2) {
            const { FirstName, LastName, Email, Phone } = this.lead;
            if (!FirstName || !LastName || !Email || !Phone) {
                alert('Por favor, completa todos los campos de contacto antes de continuar.');
                this.isLoading = false;
                return;
            }
            const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
            if (!emailRegex.test(Email)) {
                alert('Introduce un correo electrónico válido.');
                this.isLoading = false;
                return;
            }
            const phoneDigits = Phone.replace(/\s/g, '');
            const validPhoneRegex = /^(6|7|9)[0-9]{8}$/;
            if (!validPhoneRegex.test(phoneDigits)) {
                alert('Introduce un número de teléfono válido. Debe empezar por 6, 7 o 9 y tener 9 dígitos.');
                this.isLoading = false;
                return;
            }
            if (!Phone.startsWith('+34') && !Phone.startsWith('0034') && !Phone.startsWith('34')) {
                this.lead.Phone = '+34' + phoneDigits;
            }

            this.lead.IncreasedPension__c = parseFloat(this.cuantiaMensual2025);

            try {
                const result = await saveLead({ lead: this.lead });
                console.log('✅ Lead creado con ID:', result);
                this.currentPage = 3;
                this.scrollToFormTop(); // 👈 scroll after final submit
                if (window.gtag) {
                    window.gtag('event', 'conversion', {
                        'send_to': 'AW-996732367/WxdMCNvF9NMaEM_bo9sD'
                    });
                }
                if (window.fbq) {
                    window.fbq('track', 'CompleteRegistration', {
                        content_name: 'Formulario complemento paternidad',
                        status: 'completado',
                        value: 0.00,
                        currency: 'EUR'
                    });
}                if (window.ttq) {
                    window.ttq.track('CompleteRegistration');
                }
            } catch (error) {
                console.error('❌ Error al crear Lead:', error);
                if (error?.body?.pageErrors?.length > 0) {
                    console.error('🔍 Mensaje específico:', error.body.pageErrors[0].message);
                    alert('⚠️ ' + error.body.pageErrors[0].message);
                } else {
                    alert('⚠️ Ocurrió un error al guardar tu solicitud. Intenta más tarde.');
                }
            }
        }

        this.isLoading = false;
    }

    get isNextDisabled() { // Prevents the button to be clicked while loading
    return this.preventNext || this.isLoading;
}
    connectedCallback() {
        this.setLeadSourceFromUrl(window.location.href);
    }

    renderedCallback() {
        document.body.classList.toggle('slds-no-scroll', this.isLoading);
    }

    scrollToFormTop() { // Scrolls into focus after step transition
        const container = this.template.querySelector('[data-id="formContainer"]');
        if (container) {
            const top = container.getBoundingClientRect().top + window.scrollY;
            window.scrollTo({
                top: top - 40, // 👈 scroll 80px above the container
                behavior: 'smooth'
            });
        }
    }

    handleChange(event) {
        const name = event.target.name;
        const value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;
        this.lead[name] = value;
        this.lead = { ...this.lead };
        if ([
            'Children__c',
            'ResolutionDatePaternity__c',
            'HasPensionMother__c',
            'PensionAmount__c',
            'PensionAmountMother__c',
            'ResolutionDateMother__c'
        ].includes(name)) {
            this.resultado = null;
        }
        const fechaRaw = this.lead.ResolutionDatePaternity__c;
        const hijos = parseInt(this.lead.Children__c || '0');
        const tipo = this.lead.ResolutionTypePaternity__c;
        if (!fechaRaw || !tipo) {
            this.mensajeViabilidad = '';
            return;
        }
        const fecha = new Date(fechaRaw);
        const isBefore2021 = fecha < new Date('2021-02-04');
        if (isBefore2021 && hijos === 1) {
            this.mensajeViabilidad = '❌ No puedes solicitarlo con 1 hijo si la fecha es anterior al 04/02/2021';
        } else {
            this.mensajeViabilidad = '';
        }
    }

    get arrearsClass() {
        const atrasosNum = parseFloat(this.atrasos);
        const cuantiaNum = parseFloat(this.cuantiaMensual);
        let classes = 'ca-results-arrears';
        if (atrasosNum < cuantiaNum) {
            classes += ' regular-highlight';
        }
        return classes;
    }

    get potentialBenefitClass() {
        const atrasosNum = parseFloat(this.atrasos);
        const cuantiaNum = parseFloat(this.cuantiaMensual);
        let classes = 'ca-potential-benefit';
        if (cuantiaNum < atrasosNum) {
            classes += ' regular-highlight';
        }
        return classes;
    }

}