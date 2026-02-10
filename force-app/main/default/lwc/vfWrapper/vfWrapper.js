import { LightningElement, api } from 'lwc';

export default class VfWrapper extends LightningElement {
    @api vfUrl;
    @api useIframe = false;
    iframeLoaded = false;

    connectedCallback() {
        const useIframeFlag = String(this.useIframe).toLowerCase() === 'true';
        
        if (!useIframeFlag) {
            // Si no se debe usar iframe, redirige inmediatamente
            this.redirectToUrl();
        }
    }

    renderedCallback() {
        const useIframeFlag = String(this.useIframe).toLowerCase() === 'true';

        // Solo carga el iframe si se ha marcado la opción y aún no se ha cargado
        if (useIframeFlag && !this.iframeLoaded) {
            this.loadIframe();
            this.iframeLoaded = true;
        }
    }

    loadIframe() {
        const iframeContainer = this.template.querySelector('.iframe-container');

        if (iframeContainer) {
            console.log("Cargando en iframe:", this.vfUrl);
            iframeContainer.innerHTML = `
                <iframe src="${this.vfUrl}" width="100%" height="800px" frameborder="0" style="border: none;" sandbox="allow-scripts allow-same-origin allow-forms allow-popups"></iframe>
            `;
        } else {
            console.error("No se encontró el contenedor del iframe.");
        }
    }

    redirectToUrl() {
        if (this.vfUrl) {
            console.log("Redirigiendo a URL:", this.vfUrl);
            window.open(this.vfUrl, '_blank');
        } else {
            console.error("No se proporcionó una URL válida.");
        }
    }
}