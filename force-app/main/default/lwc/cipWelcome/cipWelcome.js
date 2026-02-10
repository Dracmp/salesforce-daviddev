import { LightningElement, api } from 'lwc';
import { FlowNavigationNextEvent } from 'lightning/flowSupport';
import { createRecord } from 'lightning/uiRecordApi';

export default class CipWelcome extends LightningElement {
  @api startProgress;
  @api endProgress;
  @api action;
  @api interview = {};

  handleClick(event) {
    this.startProgress = 0;
    this.endProgress = 10;
    this.action = 'next';

    createRecord({
      apiName: 'CalculatorInterview__c'
    })
      .then((result) => {
        this.interview = {
          Id: result.id
        };

        /*
        window.dataLayer = window.dataLayer || [];
        window.dataLayer.push({
          'event' : 'calculadora',
          'step' : 'inicio' 
        });
        
        window.dataLayer = window.dataLayer || [];
        window.dataLayer.push({
          'event' : 'calculadora_inicio',
        });
        */

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora', step: 'inicio' } })
        );

        document.dispatchEvent(
          new CustomEvent('updateGTMdataLayer', { detail: { event: 'calculadora_inicio' } })
        );

        this.dispatchEvent(new FlowNavigationNextEvent());
      })
      .catch((error) => {
        console.error(error);
      });
  }
}