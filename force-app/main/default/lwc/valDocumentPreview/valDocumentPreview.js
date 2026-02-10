import { LightningElement,api } from 'lwc';
import {NavigationMixin} from 'lightning/navigation'

export default class ValDocumentPreview extends NavigationMixin(LightningElement) {
    @api url;
    @api altText;
    @api docTitle;
    @api image;
    @api documentId;
    @api extension;

    previewHandler(){
        console.log('previewHandler. documentId: ' + this.documentId);
        this[NavigationMixin.Navigate]({ 
            type:'standard__namedPage',
            attributes:{ 
                pageName:'filePreview'
            },
            state:{ 
                selectedRecordId: this.documentId
            }
        })
    }

    get iconName() {
        if (this.extension) {
          if (this.extension === "pdf") {
            return "doctype:pdf";
          }
          if (this.extension === "ppt") {
            return "doctype:ppt";
          }
          if (this.extension === "xls") {
            return "doctype:excel";
          }
          if (this.extension === "xlsx") {
            return "doctype:excel";
          }
          if (this.extension === "csv") {
            return "doctype:csv";
          }
          if (this.extension === "txt") {
            return "doctype:txt";
          }
          if (this.extension === "xml") {
            return "doctype:xml";
          }
          if (this.extension === "doc") {
            return "doctype:word";
          }
          if (this.extension === "zip") {
            return "doctype:zip";
          }
          if (this.extension === "rtf") {
            return "doctype:rtf";
          }
          if (this.extension === "psd") {
            return "doctype:psd";
          }
          if (this.extension === "html") {
            return "doctype:html";
          }
          if (this.extension === "gdoc") {
            return "doctype:gdoc";
          }
          if (this.extension === "mp3") {
            return "doctype:audio";
          }
          if (this.extension === "mp4") {
            return "doctype:mp4";
          }
        }
        return "doctype:image";
      }

      get isImage() {
        if (this.extension) {
          if (this.extension === "pdf") {
            return false;
          }
          if (this.extension === "ppt") {
            return false;
          }
          if (this.extension === "xls") {
            return false;
          }
          if (this.extension === "xlsx") {
            return false;
          }
          if (this.extension === "csv") {
            return false;
          }
          if (this.extension === "txt") {
            return false;
          }
          if (this.extension === "xml") {
            return false;
          }
          if (this.extension === "doc") {
            return false;
          }
          if (this.extension === "zip") {
            return false;
          }
          if (this.extension === "rtf") {
            return false;
          }
          if (this.extension === "psd") {
            return false;
          }
          if (this.extension === "html") {
            return false;
          }
          if (this.extension === "gdoc") {
            return false;
          }
          if (this.extension === "mp3") {
            return false;
          }
          if (this.extension === "mp4") {
            return false;
          }
        }
        return true;
      }

}