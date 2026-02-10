import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createAccount from '@salesforce/apex/CaseService.createPersonAccountFromCase';

export default class CreateAccountFromCase extends LightningElement {
  @api recordId;

  @wire(CurrentPageReference)
  wiredPageRef(result) {
    if (result) {
      this.recordId = result.state.recordId;

      createAccount({ caseId: this.recordId })
        .then(() => {
          this.dispatchEvent(
            new ShowToastEvent({
              title: 'Contacto creado satisfactoriamente',
              variant: 'success'
            })
          );
        })
        .catch((error) => {
          this.dispatchEvent(
            new ShowToastEvent({
              title: 'Ha ocurrido un error al crear el contacto',
              message: error,
              variant: 'error'
            })
          );
          console.error(error);
        })
        .finally(() => {
          window.location.replace(`/${this.recordId}`);
        });
    }
  }
}