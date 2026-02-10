import { LightningElement, track, wire } from 'lwc';
import DNI_LOGO from "@salesforce/resourceUrl/DNIicon";

//Navigation
import { NavigationMixin } from 'lightning/navigation';

//Apex methods
import createUserAndLogin from '@salesforce/apex/ValCustomLoginController.createUserAndLogin';
import validateClientInfo from '@salesforce/apex/ValCustomLoginController.validateClientInfo';
import isUserLoggedIn from '@salesforce/apex/ValCustomLoginController.isUserLoggedIn';
import updateStage from '@salesforce/apex/ValCustomLoginController.updateStage';
import siteCreateExternalUser from '@salesforce/apex/ValCustomLoginController.siteCreateExternalUser';

export default class UserCreationModal extends NavigationMixin(LightningElement){

    valoracionId;
    dniIcon = DNI_LOGO;

    LABELS = {
        PasswdTitle: "Elige tu contraseña",
        PasswdSubtitle: "PARA COMPLETAR EL REGISTRO",
        DNITitle: "Crea tu usuario",
        Subtitle: "PARA INICIAR TU VALORACIÓN",
        DNIPlaceholder: "🪪  Introduce tu DNI o NIE",
        ErrorValidDNI: "El DNI Introducido no es válido",
        ErrorUserSameEmail: "Se ha producido un error al intentar crear su usuario, ya existe un usuario con ese Email, por favor, ponte en contacto con Campmany.",
        ErrorUserSameDNI: "Se ha producido un error al intentar crear su usuario, ya existe un usuario con ese DNI, por favor, ponte en contacto con Campmany.",
        ErrorExistUser: "Se ha producido un error al intentar crear su usuario, ya existe un usuario, por favor, ponte en contacto con Campmany.",
        UnkownError: "Se ha producido un error al intentar crear su usuario, por favor, ponte en contacto con Campmany.",
        ErrorPasswordLong: "Tu contraseña debe tener al menos 8 caracteres",
        ErrorPasswordNumbers: "tu contraseña debe debe contener letras y números",
    }

    @track dni;
    @track password;
    @track validateRespone;
    @track errorMsg;

    @track showPass = false;
    @track showDni = false;
    @track showSpinner = false;
    @track showErrorMsg = false;

    @track inputType = 'password';
    @track eyeIcon = 'utility:preview';

    togglePasswordVisibility() {
        this.inputType = this.inputType === 'password' ? 'text' : 'password';
        this.eyeIcon = this.inputType === 'password' ? 'utility:preview' : 'utility:hide';
    }

    // Handle input changes properly
    handleInput(event) {
        if (event.target.dataset.name === 'pass') {
            this.password = event.target.value;
        }
    }

    @wire(isUserLoggedIn)
    wiredIsUserLoggedIn({ error, data }) {
        if (data) {
            // Si el usuario está logueado, redirige a la página de inicio logueado
            this[NavigationMixin.Navigate]({
                type: 'standard__webPage',
                attributes: {
                    url: '/' 
                }
            });
        } else if (error) {
            console.error('Error checking user login status:', error);
        } else {
            
        }
    }

    connectedCallback() {
        this.setValorationId();
        this.updateStage();
        
        const url = window.location.href;
        const urlParams = new URLSearchParams(new URL(url).search);
        if( urlParams.get('accountId') ){  
            this.showSpinner = true;
            siteCreateExternalUser({ accountId: urlParams.get('accountId') })
            .then(result => {
                this.showSpinner = false;
                window.location.href = result; 
            })
            .catch(error => {
                this.showSpinner = false;                
                console.error('Error creating user: ', error);
            });  
        }else{
            this.showDni = true;           
        } 
    }

    updateStage(){
        updateStage({ recordId: this.valoracionId })
        .then(result => {
          console.log('Result', result);
        })
        .catch(error => {
          console.error('Error:', error);
      });
    }

    //Se obtiene en la url el Id de la valoración del usuario, por lo que sabremos con que cliente estamos tratando
    setValorationId() {
        const url = window.location.href;
        const urlParams = new URLSearchParams(new URL(url).search);
        // Obtener el valor del parámetro "Id"
        this.valoracionId = urlParams.get('Id');
    }

    handleDNI(event) {

        this.showSpinner = true;
        this.dni = this.template.querySelector(`[data-name="dni"]`).value;
        validateClientInfo({ valoracionId: this.valoracionId, dni: this.dni })
            .then(result => {
                this.validateRespone = result;

                //El dni no es valido
                if (this.validateRespone.dniInvalid) {
                    this.template.querySelector(`[data-name="dni"]`).setCustomValidity(this.LABELS.ErrorValidDNI);
                    this.template.querySelector(`[data-name="dni"]`).reportValidity();
                } else

                //Existe otro usuario con ese email
                if (this.validateRespone.otherUserWIthSameEmail) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorUserSameEmail
                    this.showDni = false;
                } else

                //Existe otro cliente con el mismo dni y tiene usuario
                if (this.validateRespone.otherClientSameDNI && this.validateRespone.otherClientSameDNIAndUser) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorUserSameDNI
                    this.showDni = false;
                } else

                //Existe otro cliente con el mismo dni y NO tiene usuario
                if (this.validateRespone.otherClientSameDNI && !this.validateRespone.otherClientSameDNIAndUser) {
                    this.showDni = false;
                    this.showPass = true;
                } else

                //Existe ya un usuario para ese cliente y tiene el mismo email
                if (this.validateRespone.userAlreadyExists && this.validateRespone.userAlreadyExistsAndSameEmail) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorExistUser
                    this.showDni = false;
                } else

                //Existe ya un usuario para ese cliente y NO tiene el mismo email
                if (this.validateRespone.userAlreadyExists && !this.validateRespone.userAlreadyExistsAndSameEmail) {
                    this.showErrorMsg = true;
                    this.errorMsg = this.LABELS.ErrorExistUser
                    this.showDni = false;
                } else

                //Si todo ha ido bien y no hay ningún duplicado
                if (!result.otherClientSameDNI && !result.userAlreadyExists && !result.otherUserWIthSameEmail) {
                    this.showDni = false;
                    this.showPass = true;
                }
            })
            .catch(error => {
                console.error('Error:', error);
                this.showErrorMsg = true;
                this.errorMsg = this.LABELS.UnkownError
                this.showDni = false;
            }).finally(() => {
                this.showSpinner = false;
            });
    }

    handleSubmit() {
        this.showSpinner = true;
        this.password = this.template.querySelector(`[data-name="pass"]`).value;
        createUserAndLogin({ password: this.password, valoracionId: this.valoracionId, ciw: JSON.stringify(this.validateRespone) })
            .then(result => {
                this.showSpinner = false;
                window.location.href = result;  // Redirige al usuario a la comunidad
            })
            .catch(error => {
                this.showSpinner = false;
                let errorMsg = '';
                if(error.body.message.includes('INVALID_NEW_PASSWORD: Your password must be at least 8 characters long')){
                    errorMsg = this.LABELS.ErrorPasswordLong;
                } else
                if(error.body.message.includes('INVALID_NEW_PASSWORD: Your password must include letters and numbers')){
                    errorMsg = this.LABELS.ErrorPasswordNumbers;
                } else {
                    errorMsg = this.LABELS.UnkownError;
                }
                this.template.querySelector(`[data-name="pass"]`).setCustomValidity(errorMsg);
                this.template.querySelector(`[data-name="pass"]`).reportValidity();
                console.error('Error creating user: ', error);
            });
    }
}