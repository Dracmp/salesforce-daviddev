import { LightningElement, track } from 'lwc';
import getUserValoracion from '@salesforce/apex/ValMainFlowController.getUserValoracion';
import getBuyerPersona from '@salesforce/apex/ValMainFlowController.getBuyerPersona';
import getAccountData from '@salesforce/apex/ValMainFlowController.getAccountData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ValValoracionEntryPoint extends LightningElement {
    @track loading = true;
    @track valoracionId;
    @track buyerPersona;
    @track accountFirstName;
    @track preloaderClass = '';
    @track loading = true;
    @track preloaderClass = 'campmany-preloader';

    connectedCallback() {
        console.log('✅ Entró en connectedCallback de valValoracionEntryPoint');

        getUserValoracion()
            .then(valId => {
                console.log('✅ Valoración ID obtenido:', valId);
                this.valoracionId = valId;

                return Promise.all([
                    getBuyerPersona({ valoracionId: valId }),
                    getAccountData({ valoracionId: valId })
                ]);
            })
            .then(([persona, firstName]) => {
                console.log('✅ Buyer Persona obtenido:', persona);
                console.log('✅ Account obtenido:', firstName);

                this.buyerPersona = persona;
                this.accountFirstName = firstName;

                this.fadeOutPreloader();
            })
            .catch(error => {
                console.error('❌ Error al obtener datos de valoración:', error);
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error al cargar datos',
                    message: error.body?.message || 'Error inesperado',
                    variant: 'error'
                }));

                this.fadeOutPreloader();
            });

        // Fallback: ensure spinner doesn't stay stuck
        setTimeout(() => this.fadeOutPreloader(), 6000);
    }
        get computedPreloaderClass() {
            return `campmany-preloader ${this.preloaderClass || ''}`;
        }
    fadeOutPreloader() {
        this.preloaderClass = 'campmany-preloader fade-out';
        setTimeout(() => {
            this.loading = false;
        }, 200); // matches CSS transition
    }
}