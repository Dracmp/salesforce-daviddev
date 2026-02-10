import { LightningElement, track, wire, api } from 'lwc';
import { createLog, createLogDetail } from 'c/loggingUtils';
import addWorkingDays from '@salesforce/apex/ExternalFormService.addWorkingDays';
import saveAccount from '@salesforce/apex/ExternalFormService.createAccount';
import saveOpportunity from '@salesforce/apex/ExternalFormService.upsertOpportunity';
import findProvinces from '@salesforce/apex/ExternalFormService.getProvinces';
import fireRoundRobin from '@salesforce/apex/ExternalFormService.fireRoundRobin';
import enrollToCadence from '@salesforce/apex/ExternalFormService.enrollToCadence';
import checkEmail from '@salesforce/apex/ExternalFormService.validateEmail';
import checkPhone from '@salesforce/apex/ExternalFormService.validatePhone';
import findOpportunityOwner from '@salesforce/apex/ExternalFormService.getOpportunityOwner';
import getCadences from '@salesforce/apex/ExternalFormService.getOpportunityCadences';

export default class ExternalCalculatorDespido extends LightningElement {
  currentPage = 1;
  account = { Origen_de_la_oportunidad__pc: 'Calculadora despido' };
  @track opportunity = {};
  @track result = {};
  @api ipAddress;
  @api sourceUrl;
  preventNext = true;
  doAssessment;
  isDismissed;
  logId;

  get provinceOptions() {
    if (this.provinces.data) {
      let _provinces = Object.entries(this.provinces.data).map((entry) => {
        return {
          label: entry[1],
          value: entry[0]
        };
      });

      _provinces.sort(function (a, b) {
        if (a.value === '08') {
          return -1;
        }
        if (b.value === '08') {
          return 1;
        }
        if (a.value === '28') {
          return -1;
        }
        if (b.value === '28') {
          return 1;
        }
        if (a.value === '99') {
          return 1;
        }
        if (b.value === '99') {
          return -1;
        }
        return a.label.localeCompare(b.label, 'es', { ignorePunctuation: true });
      });

      return _provinces;
    }

    return [];
  }

  get lowCompensation() {
    return this.opportunity.Compensation__c < 5000;
  }

  get salarioDiario() {
    return this.result.salarioDiario ? this.result.salarioDiario : 0;
  }

  get showIsDismissed() {
    return this.doAssessment === 'yes';
  }

  @wire(findProvinces, {})
  provinces;

  async handleClick(event) {
    switch (this.currentPage) {
      case 1:
        this.currentPage = 2;

        this.deleteButtons();

        this.template.querySelector('lightning-button[data-name="next"]').classList.remove('slds-hide');

        createLogDetail({ LogId__c: this.logId, Payload__c: JSON.stringify({ page: 2 }) });
        break;
      case 2:
        this.startLoading();
        this.currentPage = 3;

        this.deleteButtons();

        this.calculateCompensantion();

        createLogDetail({
          LogId__c: this.logId,
          Payload__c: JSON.stringify({
            page: 3,
            fechaInicio: this.opportunity.HiringDate__c,
            fechaDespido: this.opportunity.DissmisalDate__c,
            salarioBruto: this.opportunity.SalarioBruto__c,
            provincia: this.account.Province__pc,
            despedido: this.isDismissed
          })
        });
        break;
      case 3:
        this.deleteButtons();

        switch (event.currentTarget.dataset.name) {
          // futurible o no cumple requisito
          case 'premium':
            createLogDetail({
              LogId__c: this.logId,
              Payload__c: JSON.stringify({
                despidoImprocedente: this.opportunity.Compensation__c,
                despidoObjetivo: this.result.indemnizacionObjetivo,
                fechaLimite: this.opportunity.FinePlazo__c
              })
            });
            window.open('https://www.campmanyabogados.com/premium', '_blank');
            break;
          // despedido y cumple requisito
          case 'next':
            if (this.doAssessment === 'yes') {
                // valoración
                this.currentPage = 5;
                this.template.querySelector('lightning-button[data-name="next"]').classList.remove('slds-hide');
                createLogDetail({
                  LogId__c: this.logId,
                  Payload__c: JSON.stringify({
                    page: 5,
                    despidoImprocedente: this.opportunity.Compensation__c,
                    despidoObjetivo: this.result.indemnizacionObjetivo,
                    fechaLimite: this.opportunity.FinePlazo__c
                  })
                });
            } else {
              // no valoración
              this.currentPage = 4;
              this.template.querySelector('lightning-button[data-name="premium"]').classList.remove('slds-hide');
              createLogDetail({
                LogId__c: this.logId,
                Payload__c: JSON.stringify({
                  page: 4,
                  despidoImprocedente: this.opportunity.Compensation__c,
                  despidoObjetivo: this.result.indemnizacionObjetivo,
                  fechaLimite: this.opportunity.FinePlazo__c
                })
              });
            }

            break;

          default:
            break;
        }
        break;
      // datos personales
      case 5:
        this.startLoading();

        if (!(await this.validateFields())) {
          this.stopLoading();
          return;
        }

        let accountId = await saveAccount({ record: this.account });

        this.opportunity.Source__c = '01';
        this.opportunity.BuyerPersona__c = '05';
        this.opportunity.Name = 'Calculadora despido';
        this.opportunity.AccountId = accountId;
        // this.opportunity.OwnerId = await fireRoundRobin({ record: this.opportunity, mode: 'G2' });

        try {
          let opportunityId = await saveOpportunity({ record: this.opportunity });
          this.opportunity.Id = opportunityId;

          let cadences = await getCadences({opportunityId : opportunityId });

          if (!cadences.length) {
            await findOpportunityOwner({ record: this.opportunity, mode: 'G2' });
            await enrollToCadence({ opportunityId: opportunityId });
          }

          createLog({ Id: this.logId, AccountId__c: accountId, OpportunityId__c: opportunityId });
          createLogDetail({
            LogId__c: this.logId,
            Payload__c: JSON.stringify({ page: 5, account: this.account, opportunity: this.opportunity })
          });
        } catch (error) {
          createLogDetail({ LogId__c: this.logId, Payload__c: JSON.stringify({ page: 7, error: error }) });
        }

        this.currentPage = 6;
        this.deleteButtons();
        this.template.querySelector('lightning-button[data-name="finish"]').classList.remove('slds-hide');
        this.stopLoading();
        break;
      // asesor
      case 6:
        window.open('https://www.campmanyabogados.com/premium', '_blank');
        break;
      default:
        break;
    }

    [...this.template.querySelectorAll('div[data-page]')].forEach((page) => {
      page.classList.add('slds-hide');
    });

    this.template.querySelector('div[data-page="' + this.currentPage + '"]').classList.remove('slds-hide');

    this.validateForm();
  }

  handleChange(event) {
    if (Object.hasOwn(event.currentTarget.dataset, 'object') && Object.hasOwn(event.currentTarget.dataset, 'field')) {
      switch (event.currentTarget.dataset.object) {
        case 'opportunity':
          this.opportunity[event.currentTarget.dataset.field] = event.currentTarget.value;
          break;
        case 'account':
          this.account[event.currentTarget.dataset.field] = event.currentTarget.value;
          break;

        default:
          break;
      }
      this[event.currentTarget.dataset.object][event.currentTarget.dataset.field] = event.currentTarget.value;
    }
    this.validateForm();
  }

  handleSelection(event) {
    var option = event.currentTarget.value;

    switch (option) {
      case 'yesAssessment':
        this.doAssessment = 'yes';
        break;
      case 'noAssessment':
        this.doAssessment = 'no';
        this.isDismissed = null;
        break;
      case 'realDismissalDate':
        this.isDismissed = 'yes';
        this.refs.province.classList.remove('slds-hide');
        break;
      case 'futuribleDismissalDate':
        this.isDismissed = 'no';
        this.account.Province__pc = null;
        this.refs.province.classList.add('slds-hide');
        break;
      default:
        break;
    }

    this.validateForm();
  }

  validateForm() {
    switch (this.currentPage) {
      case 2:
        this.preventNext = !(
          this.opportunity.HiringDate__c &&
          this.opportunity.DissmisalDate__c &&
          this.opportunity.SalarioBruto__c &&
          this.isDismissed &&
          ((this.isDismissed === 'yes' && this.account.Province__pc) || this.isDismissed === 'no')
        );
        break;

      case 3:
        this.preventNext = !this.doAssessment;
        break;

      case 5:
        this.preventNext = !(
          this.account.FirstName &&
          this.account.LastName &&
          this.account.PersonEmail &&
          this.account.Phone
        );
        break;

      default:
        this.preventNext = false;
        break;
    }
  }

  async validateFields() {
    try {
      let validation = await Promise.all([
        checkEmail({ email: this.account.PersonEmail }),
        checkPhone({ phone: this.account.Phone })
      ]);

      let emailValidationResult = validation[0];
      let phoneValidationResult = validation[1];

      let emailField = this.template.querySelector('lightning-input[data-field="PersonEmail"]');
      let phoneField = this.template.querySelector('lightning-input[data-field="Phone"]');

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

      emailField.reportValidity();
      phoneField.reportValidity();

      return emailValidationResult.valid && phoneValidationResult.valid;
    } catch (error) {
      createLogDetail({
        LogId__c: this.logId,
        Payload__c: JSON.stringify({
          error: error
        })
      });
      console.error(error);
      return false;
    }
  }

  monthsBetween(startDate, endDate) {
    if (!startDate || !endDate) {
      return 0;
    }

    let years = endDate.getFullYear() - startDate.getFullYear();
    let months = endDate.getMonth() - startDate.getMonth();
    let result = years * 12 + months;

    if (endDate.getDate() >= startDate.getDate()) {
      result = result + 1;
    }

    return result;
  }

  async calculateCompensantion() {
    let startDate = new Date(this.opportunity.HiringDate__c);
    let endDate = new Date(this.opportunity.DissmisalDate__c);
    let fechaCambio = new Date('2012-02-12');

    this.result.salarioDiario = this.opportunity.SalarioBruto__c / 365;

    if (startDate < fechaCambio) {
      this.result.mesesAntes = this.monthsBetween(startDate, fechaCambio);
      this.result.mesesDespues = this.monthsBetween(fechaCambio, endDate);
    } else {
      this.result.mesesAntes = 0;
      this.result.mesesDespues = this.monthsBetween(startDate, endDate);
    }

    let indemnizacionAntes = (this.opportunity.SalarioBruto__c / 365) * this.result.mesesAntes * 3.75;
    let indemnizacionDespues = (this.opportunity.SalarioBruto__c / 365) * this.result.mesesDespues * 2.75;
    let indemnizacionObjetivo =
      ((this.opportunity.SalarioBruto__c / 365) * this.monthsBetween(startDate, endDate) * 20) / 12;

    let indemnizacionTotal = indemnizacionAntes + indemnizacionDespues;

    // Aplicar el tope máximo legal
    let topeMaximo = (this.opportunity.SalarioBruto__c / 365) * 720; // Tope de 720 días
    let topeMaximoObjetivo = (this.opportunity.SalarioBruto__c / 365) * 360;
    indemnizacionTotal = Math.min(indemnizacionTotal, topeMaximo);

    // Actualizar el estado con los resultados
    this.opportunity.Compensation__c = indemnizacionTotal;
    this.result.indemnizacionObjetivo = Math.min(indemnizacionObjetivo, topeMaximoObjetivo);

    if (this.account.Province__pc) {
      this.opportunity.FinePlazo__c = await addWorkingDays({
        province: this.account.Province__pc,
        startDate: this.opportunity.DissmisalDate__c,
        daysToAdd: 20
      });

      this.result.FinePlazo = this.formatDate(new Date(this.opportunity.FinePlazo__c));
    }

    if (this.lowCompensation || this.isDismissed === 'no') {
      this.template.querySelector('lightning-button[data-name="premium"]').classList.remove('slds-hide');
    } else {
      this.template.querySelector('lightning-button[data-name="next"]').classList.remove('slds-hide');
    }

    this.result.HiringDate = this.formatDate(startDate);
    this.result.DissmisalDate = this.formatDate(endDate);

    this.stopLoading();
  }

  deleteButtons() {
    [...this.template.querySelectorAll('lightning-button')].forEach((button) => {
      button.classList.add('slds-hide');
    });
  }

  startLoading() {
    this.refs.spinner.classList.remove('slds-hide');
    this.refs.body.classList.add('slds-hide');
  }

  stopLoading() {
    this.refs.spinner.classList.add('slds-hide');
    this.refs.body.classList.remove('slds-hide');
  }

  async connectedCallback() {
    this.logId = await createLog({
      LightningWebComponent__c: 'ExternalCalculatorDespido',
      Status__c: '01',
      IpAddress__c: this.ipAddress,
      SourceUrl__c: this.sourceUrl
    });

    this.preventNext = false;
  }

  formatDate(date) {
    return `${date.getDate().toString().padStart(2, '0')}-${(date.getMonth() + 1)
      .toString()
      .padStart(2, '0')}-${date.getFullYear()}`;
  }
}