import { LightningElement, track } from 'lwc';
import createUserAndLoginFromLead from '@salesforce/apex/WebValorationController.createUserAndLoginFromLead';
import validateClientInfoByLeadId from '@salesforce/apex/WebValorationController.validateClientInfoByLeadId';
import convertedLead from '@salesforce/apex/WebValorationController.convertedLead';
import createValoration from '@salesforce/apex/WebValorationController.createValoration';

import DNI_LOGO from "@salesforce/resourceUrl/DNIicon";
import { NavigationMixin } from 'lightning/navigation';

export default class WebValoration extends NavigationMixin(LightningElement) {
    leadId;
    dniIcon = DNI_LOGO;
    
    LABELS = {           
        DNITitle: "Crea tu cuenta segura",
        Subtitle: "Para empezar tu valoración",
        SubSubtitle: "Necesitamos tu DNI/NIE para poder darte una valoración personalizada. El proceso es gratuito y tus datos están protegidos y bajo el RGPD.",
        SubSubSubtitle: "Datos protegidos con cifrado SSL.",
        DNIPlaceholder: "🪪 Introduce tu DNI o NIE",
        ErrorValidDNI: "El DNI Introducido no es válido",
        ErrorClientSameDNI: "Se ha producido un error al intentar crear su usuario, ya existe un cliente con ese DNI, por favor, ponte en contacto con Campmany.",
        PasswdTitle: "Elige tu contraseña",
        PasswdSubtitle: "PARA COMPLETAR EL REGISTRO",
        PasswdSubSubtitle: "Una vez creado tu usuario, podrás acceder a tu valoración mediante tu correo electrónico y la contraseña que has elegido.",
        ErrorClientSameEmail: "Se ha producido un error al intentar crear su usuario, ya existe un cliente con ese Email, por favor, ponte en contacto con Campmany.",
        ErrorUserSameEmail: "Se ha producido un error al intentar crear su usuario, ya existe un usuario con ese Email, por favor, ponte en contacto con Campmany.",
        UnkownError: "Se ha producido un error al intentar crear su usuario, por favor, ponte en contacto con Campmany.",
        ErrorPasswordLong: "Tu contraseña debe tener al menos 8 caracteres",
        ErrorPasswordNumbers: "Tu contraseña debe debe contener letras y números",
        ErrorPassword: "Tu contraseña debe tener al menos 8 caracteres y debe contener letras y números",
    }    
    
    dni;password;validateRespone;errorMsg;

    showDni = true;
    showPass = false;showSpinner = false;showErrorMsg = false;

    inputType = 'password';
    eyeIcon = 'utility:preview';

    togglePasswordVisibility() {
        this.inputType = this.inputType === 'password' ? 'text' : 'password';
        this.eyeIcon = this.inputType === 'password' ? 'utility:preview' : 'utility:hide';
    }

    handleInput(event) {
        if (event.target.dataset.name === 'pass') {
            this.password = event.target.value;
        }
    }  

    connectedCallback() {
        this.setLeadId();            
    }   

    setLeadId() {
        const url = window.location.href;
        const urlParams = new URLSearchParams(new URL(url).search);
        this.leadId = urlParams.get('Id');
    }

    handleDNI() {    
        this.showSpinner = true;
        this.dni = this.template.querySelector(`[data-name="dni"]`).value;
        
        validateClientInfoByLeadId({ leadId: this.leadId, dni: this.dni })
            .then(result => {
                if (result.dniInvalid) {
                    this.template.querySelector(`[data-name="dni"]`).setCustomValidity(this.LABELS.ErrorValidDNI);
                    this.template.querySelector(`[data-name="dni"]`).reportValidity();
                    this.showSpinner = false;
                } else if (result.otherClientSameDNI) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorClientSameDNI;
                    this.showDni = this.showSpinner = false;
                } else if (result.otherClientWIthSameEmail) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorClientSameEmail;
                    this.showDni = this.showSpinner = false;
                } else if (result.otherUserWIthSameEmail) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorUserSameEmail;
                    this.showDni = this.showSpinner = false;
                } else {
                   this.convertedNewLead();                   
                }
            })
            .catch(error => {
                console.error('Error:', error);
                this.showErrorMsg = true;
                this.errorMsg = this.LABELS.UnkownError
                this.showDni = this.showSpinner = false;
            });
    }

    convertedNewLead(){
        convertedLead({ leadId: this.leadId, dni: this.dni })
            .then((result) => {
                if (result.success){
                    this.accountId = result.id;
                    this.createNewValoration();
                }      
            })
            .catch((error) => {
                console.error('Error convertedLead: ', error);
            });                    
    }

    createNewValoration(){
        createValoration({ accountId: this.accountId, leadId: this.leadId, dni: this.dni })
            .then((result) => { 
                if (result.success){
                    this.valorationId = result.valoration;
                    this.showDni = this.showSpinner = false;
                    this.showPass = true;
                }      
            })
            .catch((error) => {
                console.error('Error createValoration: ', error);
            }); 
    }

    handleSubmit() {
        this.showSpinner = true;
        this.password = this.template.querySelector(`[data-name="pass"]`).value;
        if(this.password.length > 7 && this.contieneNumeros(this.password) && this.password != this.password.toLowerCase()){
            createUserAndLoginFromLead({ accountId: this.accountId, valorationId: this.valorationId, password: this.password })
            .then(result => {
                this.showSpinner = false; 
                window.location.href = result; 
            });
        } else{
            this.showSpinner = false; 
            this.template.querySelector(`[data-name="pass"]`).setCustomValidity(this.LABELS.ErrorPassword);
            this.template.querySelector(`[data-name="pass"]`).reportValidity();
        }        
    }

    contieneNumeros(string) {
        return string.includes('0') || string.includes('1') || string.includes('2') ||
                string.includes('3') || string.includes('4') || string.includes('5') ||
                string.includes('6') || string.includes('7') || string.includes('8') ||
                string.includes('9');
    }
}