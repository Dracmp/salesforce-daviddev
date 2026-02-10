import { LightningElement,track } from 'lwc';
import checkEmail from '@salesforce/apex/FormDespidoJuryoController.validateEmail';
import checkPhone from '@salesforce/apex/FormDespidoJuryoController.validatePhone';
import sendInfoCliente from '@salesforce/apex/FormDespidoJuryoController.sendInfoCliente';
import createFormSubmission from '@salesforce/apex/FormDespidoJuryoController.createFormSubmission';

export default class FormDespidoJuryo extends LightningElement {

    isHookError = false;
    showSpinner = false;
    showBodyContainer = true;
    showQuestions = true;

    @track form = {};

    async handleClick() {
        try {
            this.isHookError = false;

            await this.validateFields();

            if (!this.checkForm()) {
                return;
            }else{
                this.startLoading();
                
                let responseHook = await sendInfoCliente({ email: this.form.email, name: this.form.firstName, lastname: this.form.lastName,  phone: this.form.phone });
                if(responseHook){
                    this.createNewFormSubmission();                
                }else{
                    this.isHookError = true;
                    this.stopLoading();
                    return;
                }
            }            
        } catch (error) {
            console.error('Error handleClick: ', error);
            this.stopLoading();
        }        
    }

    handleChange(event) {
        const fieldName = event.currentTarget.dataset.name;
        const value = event.currentTarget.value ? event.currentTarget.value.trim() : null;

        switch (fieldName) {   
            case 'email':
                this.form.email = value;
                break;
            case 'phone':
                this.form.phone = value;
                break;    
            case 'firstname':
                this.form.firstName = value;
                break;
            case 'lastname':
                this.form.lastName = value;
                break;
            default:
            break;
        }  
    } 

    async validateFields() {
        return Promise.all([
        checkEmail({ email: this.form.email }),
        checkPhone({ phone: this.form.phone })
        ]).then((result) => {
            let emailValidationResult = result[0];
            let phoneValidationResult = result[1];

            let nameField = this.template.querySelector('lightning-input[data-name="firstname"]');
            let lastnameField = this.template.querySelector('lightning-input[data-name="lastname"]');
            let emailField = this.template.querySelector('lightning-input[data-name="email"]');
            let phoneField = this.template.querySelector('lightning-input[data-name="phone"]');

            if (emailValidationResult.valid) {
                emailField.setCustomValidity('');
            } else {
                emailField.setCustomValidity('Correo electrónico inválido');
            }

            if (phoneValidationResult.valid) {
                phoneField.setCustomValidity('');
            } else {
                phoneField.setCustomValidity('Teléfono inválido');
            }

            if (this.form.firstName) {
                nameField.setCustomValidity('');
            } else {
                nameField.setCustomValidity('Debes introducir un nombre');
            }

            if (this.form.lastName) {
                lastnameField.setCustomValidity('');
            } else {
                lastnameField.setCustomValidity('Debes introducir un nombre');
            }

            nameField.reportValidity();
            lastnameField.reportValidity();
            emailField.reportValidity();
            phoneField.reportValidity();
        });
    }

    createNewFormSubmission(){
        createFormSubmission()
        .then((result) => {
            if (result.success){
                this.showQuestions = false;  
                this.stopLoading();              
            }     
        })
        .catch((error) => {
            console.error('Error createFormSubmission: ', error);
            this.stopLoading();   
        });   
    }

    checkForm() {
        let inputs = this.template.querySelectorAll('lightning-input');
        return [...inputs].every((i) => {
            return i.checkValidity();
        });
    }  

    startLoading() {
        this.showSpinner = true;
        this.showBodyContainer = false;
    }

    stopLoading() {
        this.showSpinner = false;
        this.showBodyContainer = true;
    }
}