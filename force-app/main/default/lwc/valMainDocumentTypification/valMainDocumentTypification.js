import { api, LightningElement } from 'lwc';

export default class ValMainDocumentTypification extends LightningElement {
    @api miPicklist;
    @api mode;
    @api recordId;
}