import { LightningElement, api, wire } from 'lwc';
import fetchValoracionCreatedDate from '@salesforce/apex/valorationContactableController.fetchCreatedDate';
import { NavigationMixin } from 'lightning/navigation';

export default class ValorationContactable extends LightningElement {
    @api recordId; // ID de la Valoración
    @api debugMode; // Forzar modo de depuración: "ForceContactable" o "ForceNotContactable"

    contactable = false; // Estado principal
    message = ''; // Mensaje para el asesor
    timeLeft = ''; // Cuenta regresiva
    error = null; // Error en Apex

    connectedCallback() {
        // Verificar modo de depuración
        if (this.debugMode) {
            this.applyDebugMode();
        } else {
            this.fetchCreatedDate();
        }
    }

    applyDebugMode() {
        if (this.debugMode === 'ForceContactable') {
            this.contactable = true;
            this.message = 'ⓘ Ya puedes contactar a este usuario para ofrecerle asistencia.';
        } else if (this.debugMode === 'ForceNotContactable') {
            this.contactable = false;
            this.timeLeft = '15:00'; // Mostrar 15 minutos como ejemplo
            this.message = '⚠ Debes esperar al menos 15 minutos para contactar al usuario';
        }
    }

    async fetchCreatedDate() {
        try {
            const createdDate = await fetchValoracionCreatedDate({ valoracionId: this.recordId });
            this.calculateTimeLeft(createdDate);
        } catch (error) {
            this.error = error;
        }
    }

    calculateTimeLeft(createdDate) {
        const created = new Date(createdDate);
        const now = new Date();
        const diffMs = created.getTime() + 15 * 60 * 1000 - now.getTime(); // 15 minutos en ms

        if (diffMs <= 0) {
            this.contactable = true;
            this.message = 'ⓘ Ya puedes contactar a este usuario para ofrecerle asistencia.';
        } else {
            this.contactable = false;
            this.startCountdown(diffMs);
        }
    }

    startCountdown(milliseconds) {
        const interval = setInterval(() => {
            milliseconds -= 1000; // Reducir 1 segundo

            if (milliseconds <= 0) {
                clearInterval(interval);
                this.contactable = true;
                this.message = 'ⓘ Ya puedes contactar a este usuario para ofrecerle asistencia.';
            } else {
                const minutes = Math.floor(milliseconds / 60000);
                const seconds = Math.floor((milliseconds % 60000) / 1000);
                this.timeLeft = `${minutes}:${seconds.toString().padStart(2, '0')}`;
                this.message = `⚠ Debes esperar al menos ${this.timeLeft} para contactar a este usuario.`;
            }

            // Actualizar la interfaz
            this.dispatchEvent(new CustomEvent('statechange', { detail: { contactable: this.contactable } }));
        }, 1000);
    }
}