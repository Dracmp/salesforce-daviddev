import { LightningElement, api } from 'lwc';

export default class CipProgressBar extends LightningElement {
  @api
  startProgress = 0;

  @api
  endProgress = 50;

  get progressBarStyle() {
    return `width: ${this.startProgress}%;`;
  }

  renderedCallback() {
    setTimeout(() => {
      this.template.querySelector('.progress-bar > div').style.width = `${this.endProgress}%`;
    }, 0);
  }
}