import { LightningElement, api, wire } from 'lwc';
import getPremiumLayer from '@salesforce/apex/UserService.getPremiumLawyer';

export default class PremiumLawyerData extends LightningElement {
    @api userId;

    @wire(getPremiumLayer, { userId: '$userId' })
    lawyer;
}