import { api, LightningElement } from 'lwc';
import START_DOCUMENTS_IMAGE from "@salesforce/resourceUrl/StartDocumentsImg";
import getAccountName from '@salesforce/apex/ValStartDocumentsController.getAccountName';
import getDefaultScreen from '@salesforce/apex/valDocumentsBuyerMontseController.getDefaultScreen';
import updateValoracionStage from '@salesforce/apex/valDocumentsBuyerMontseController.updateValoracionStage';

export default class ValDocumentsBuyerMontse extends LightningElement {

    @api valid
    name

    showSpinner = true;
     
    // Screen visibilities variablesç
    homeScreenVisible = false
    block0ScreenVisible = false
    block1ScreenVisible = false
    block2ScreenVisible = false
    block4ScreenVisible = false

    // Home screen image static resource
    homeImage = START_DOCUMENTS_IMAGE;

    // Labels for home screen texts
    LABELS = {
        Title: ", empecemos con tu valoración",
        Subtitle: "Te pediremos que adjuntes documentación para poder llevar a cabo la valoración y los cálculos asociados. Si necesitas tiempo para recopilar algún documento, no te preocupes, podrás continuarla en cualquier momento."
    }

    connectedCallback() {
        getDefaultScreen({valoracionId: this.valid})
            .then(result => {
                this.homeScreenVisible = result.homeScreenVisible
                this.block0ScreenVisible = result.block0ScreenVisible
                this.block1ScreenVisible = result.block1ScreenVisible
                this.block2ScreenVisible = result.block2ScreenVisible
                this.block4ScreenVisible = result.block4ScreenVisible

                if(this.homeScreenVisible) {
                    getAccountName({ recordId: this.valid})
                    .then(result => {
                        this.name = result
                    })
                    .catch(error => {
                        console.error('ERROR: ', error)
                    })
                }
                this.showSpinner = false
            })
            .catch(error => {
                console.error('-- ERROR IN getDefaultScreen METHOD: ', error)
            })
    }

    /*
    *
    *   HANDLERS
    *
    */
    handleClick(event) {
        this.homeScreenVisible = false;
        this.block0ScreenVisible = true;

        updateValoracionStage({recordId: this.valid})
        .catch(error => {
            console.error('ERROR: ', error)
        })
    }

    handleNotificationDateSent(event) {
        this.block0ScreenVisible = false
        this.block1ScreenVisible = true
    }
}