import { api, LightningElement } from 'lwc';

export default class ValValorationCard extends LightningElement {

    @api body
    @api warning = false
    @api error = false
    @api finished = false
    @api showbutton
    @api defaultvaloration = false

    yourValorationLink

    LABELS = {
        Title: 'Tu valoración',
        Subtitle: 'ESTADO DEL PROCESO',
        DefaultValoration: 'Para llevar a cabo tu valoración necesitamos que adjuntes la siguiente ',
        DefualtValorationStrong: 'documentación:'
    }

    /*
    *
    *   HANDLERS
    * 
    */
    handlePendingClick(event) {
        this.dispatchEvent(new CustomEvent('pendingclick'))
    }

    handleErrorClick(event) {
        this.dispatchEvent(new CustomEvent('errorclick'))
    }


    /*
    *
    *   GETTERS
    * 
    */
    get warningButton() {
        return this.warning === this.showbutton
    }

    get errorButton() {
        return this.error === this.showbutton
    }
}