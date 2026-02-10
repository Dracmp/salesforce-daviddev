import { LightningElement, wire } from 'lwc';
import staticResourceSearch from '@salesforce/apex/WebinarService.staticResourceSearch';

export default class NextWebinar extends LightningElement {
    @wire(staticResourceSearch, {})
    wiredBody({error, data}) {
        debugger;
        if (data) {
            this.template.querySelector('div').innerHTML = data;
        }
    }
}