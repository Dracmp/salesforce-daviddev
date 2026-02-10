import { LightningElement, api } from 'lwc';
export default class Onboarding extends LightningElement {
    @api
    options = [{ label: "English", value: "en" }, { label: "German", value: "de" }, { label: "Spanish", value: "es" }, { label: "French", value: "fr" }, { label: "Italian", value: "it" }, { label: "Japanese", value: "ja" }];
    @api
    value;
}