import { api, LightningElement, track } from 'lwc';

  //Apex
  import getAllPendingDocuments from '@salesforce/apex/ValMainDocumentTypificationController.getAllPendingDocuments';
  import getDocumentTypificationTypes from
  '@salesforce/apex/ValMainDocumentTypificationController.getDocumentTypificationTypes';
  import getUsers from '@salesforce/apex/ValMainDocumentTypificationController.getUsers';

  // Constants
  const PAGE_SIZE = 2;

  export default class ValValoracionPendingGlobal extends LightningElement {


      clients
      filteredClients
      sObjectType
      @track paginatedClients = [];

      @track selectedDoc;
      @track selectedClient;

      @track showTipificationModal = false;
      @track showDiscardModal = false;

      showSpinner;

      // Variables for pagination
      currentPage = 1;
      totalPages = 1;

      @track FILTERS = [
          {label: 'Cliente', apiName: 'Name', value: '', type: 'text', objectName: 'Account', combobox: false},
          {label: 'DNI', apiName: 'DNI', value: '', type: 'text', objectName: 'Account', combobox: false},
          {label: 'Propietario', apiName: 'OwnerId', value: '', type: 'text', objectName: 'Valoracion__c', combobox: true},
          {label: 'Fecha de envío', apiName: 'createdDate', value: '', type: 'date', objectName: 'DocumentTypification__c',
  combobox: false},
          {label: 'Tipo de documento', apiName: 'type', value: '', type: 'text', objectName: 'DocumentTypification__c',
  combobox: true}
      ]

      ACCOUNT_FIELDS = [
          {label: 'Nombre completo:', fieldName: 'Name'},
          {label: 'DNI:', fieldName: 'DNI'},
          {label: 'Email:', fieldName: 'PersonEmail'},
          {label: 'Telefono:', fieldName: 'Phone'},
          {label: 'Fecha de nacimiento:', fieldName: 'PersonBirthdate'},
          {label: 'Propietario', fieldName: 'OwnerName'}
      ]

      documentTypes;

      connectedCallback() {
          this.getDocumentTypeValues();
          this.getDocuments();
          this.getUsers();
      }

      @api
      getDocuments(){

          this.showSpinner = true;
          getAllPendingDocuments()
              .then(result => {

                  this.clients = result;

                  // DEBUG: Ver la estructura de datos
                  console.log('Clients data:', JSON.stringify(result, null, 2));
                  if (result && result.length > 0) {
                      console.log('First client valorationList:', result[0].valorationList);
                  }

                  // Agregar la propiedad `is + Documento` a cada documento según su tipo
                  this.clients.forEach(client => {
                      client.documentList = client.documentList.map(doc => {
                          return {
                              ...doc,
                              isDni: doc.type === 'DNI',
                              isCertSerPrestados: doc.type === 'Certificado Servicios Prestados',
                              isParteBaja: doc.type === 'Parte Baja',
                              isResolucionParo: doc.type === 'Resolución Paro',
                              isVidaLaboral: doc.type === 'Vida Laboral' || doc.type === 'Documentos VL',
                              isBasesCotizacion: doc.type === 'Bases de Cotización' || doc.type === 'Documentos BC',
                              isInformeMedico: doc.type === 'Informe médico',
                              isCertificadoIAE: doc.type === 'Certificado IAE',
                              isContratoTrabajo: doc.type === 'Contrato de trabajo',
                              isIMSDictamen: doc.type === 'IMS/dictamen',
                              isCartaDespido: doc.type === 'Carta de despido',
                              isFiniquito: doc.type === 'Finiquito',
                              isCondicionesParticulares: doc.type === 'Condiciones Particulares',
                              isCondicionesGenerales: doc.type === 'Condiciones Generales',
                              isCuestionarioSalud: doc.type === 'Cuestionario de salud',
                              isInformeEmpleo: doc.type === 'Informe Demandante Empleo',
                              isGradoDiscapacidad: doc.type === 'Resolución discapacidad',
                              isDependencia: doc.type === 'Resolución dependencia',
                              isServiciosPrestados: doc.type === 'Certificado Servicios Prestados',
                              isNombramiento: doc.type === 'Nombramiento',
                              isNomina: doc.type === 'Nómina',
                              isCertificadoDefuncion: doc.type === 'Certificado de defunción',
                              isLibroFamilia: doc.type === 'Libro de familia',
                              isINSSResolution: doc.type === 'Resolución inicial INSS IP' || doc.type === 'Resolución INSS',
                              isSentencia: doc.type === 'Sentencia',
                              isSeguroDeVida: doc.type === 'Seguro de vida',
                              isInformeSintesis: doc.type == 'Informe síntesis / Dictamen ICAMS (CAT)',
                              isRecargoPrestaciones: doc.type === 'Recargo de prestaciones',
                              urlValoracion: '/'+ doc.valoracionId,
                          };
                      });
                  });

                  this.filteredClients = this.clients;

                  this.totalPages = Math.ceil(this.filteredClients.length / PAGE_SIZE);
                  this.updatePaginatedClients();

                  this.showSpinner = false;
              })
              .catch(error => {
                  console.error('Error:', error);
              });
      }

      @api
      getDocumentTypeValues() {
          getDocumentTypificationTypes()
          .then(result => {
              this.FILTERS.forEach(element => {
                  if(element.apiName == 'type') {
                     element.options = result
                  }
              });
          })
      }

      @api
      getUsers() {
          getUsers()
          .then(result => {
              this.FILTERS.forEach(element => {
                  if(element.apiName == 'OwnerId') {
                     element.options = result
                  }
              });
          })
      }

      actions(event) {
          const docId = event.target.dataset.id;
          const type = event.target.dataset.name;

          this.clients.forEach(client => {
              client.documentList.forEach(doc => {
                  if (doc.id === docId) {
                      this.selectedClient = client;
                      this.selectedDoc = doc;
                  }
              });
          });

          if (type === 'tipification') {
              this.showTipificationModal = true;
          }

          if(type === 'discard') {
              this.showDiscardModal = true;
          }
      }

      handleCloseModal(event) {
          this.clients.forEach(client => {
              client.documentList = client.documentList.filter((item) => item.id !== event.detail.Id);
          });
          this.showTipificationModal = false;
          this.showDiscardModal = false;
      }

      handleCancel() {
          this.showTipificationModal = false;
          this.showDiscardModal = false;
      }

      handleSave(){
          const child = this.showTipificationModal ? this.template.querySelector('c-val-modal-typification') :
  this.showDiscardModal ? this.template.querySelector('c-val-modal-discard') : '';
          child.handleSave();
      }

      // Método para verificar si el tipo es "dni"
      docIsDni(doc) {
          return doc.type === 'dni';
      }

      handleFilterChange(event) {
          this.FILTERS.forEach(element => {
              if(element.apiName == event.target.name) {
                 element.value = event.target.value
              }
          });
      }

      handleSaveFilters(event) {
          this.showSpinner = true
          this.filteredClients = JSON.parse(JSON.stringify(this.clients));

          console.log('Starting filter with:', this.FILTERS);

          this.FILTERS.forEach(element => {
              if(element.value) {
                  console.log('Filtering by:', element.apiName, 'value:', element.value, 'objectName:', element.objectName);

                  if(element.objectName == 'Account') {
                      switch (element.type) {
                          case 'date':
                              if(element.value != null) {
                                  this.filteredClients = this.filteredClients.filter(doc => {
                                      return doc[element.apiName] == (element.value);
                                  });
                              }
                          break;

                          default:
                              this.filteredClients = this.filteredClients.filter(client => {
                                  return client[element.apiName].toLowerCase().includes((element.value).toLowerCase());
                              });
                          break;
                      }

                  } else if(element.objectName == 'Valoracion__c') {
                      // Filtrar por propietario de Valoracion__c
                      console.log('Filtering by Valoracion Owner');
                      this.filteredClients = this.filteredClients.filter(client => {
                          console.log('Client valorationList:', client.valorationList);

                          // Verificar si el cliente tiene valoraciones con el propietario seleccionado
                          const hasMatchingValoracion = client.valorationList &&
                              client.valorationList.some(val => {
                                  console.log('Checking valoracion OwnerId:', val.OwnerId, 'against filter:', element.value);
                                  return val.OwnerId === element.value;
                              });

                          console.log('Has matching valoracion:', hasMatchingValoracion);

                          if (hasMatchingValoracion) {
                              // Obtener los IDs de las valoraciones que coinciden
                              const matchingValoracionIds = client.valorationList
                                  .filter(val => val.OwnerId === element.value)
                                  .map(val => val.Id);

                              console.log('Matching valoracion IDs:', matchingValoracionIds);

                              // Filtrar documentos para mostrar solo los de las valoraciones coincidentes
                              client.documentList = client.documentList.filter(doc => {
                                  return matchingValoracionIds.includes(doc.valoracionId);
                              });

                              console.log('Filtered documents count:', client.documentList.length);

                              return client.documentList.length > 0;
                          }
                          return false;
                      });

                  } else if(element.objectName == 'DocumentTypification__c') {
                      switch (element.type) {
                          case 'date':
                              if(element.value != null) {
                                  this.filteredClients.forEach(client => {
                                      client.documentList = client.documentList.filter(doc => {
                                          return doc[element.apiName] == (element.value);
                                      });
                                  });
                              }
                          break;

                          default:
                              this.filteredClients.forEach(client => {
                                  client.documentList = client.documentList.filter(doc => {
                                      if(doc[element.apiName] != null) {
                                          return doc[element.apiName].toLowerCase().includes((element.value).toLowerCase());
                                      }
                                  });
                              });
                          break;
                      }

                      this.filteredClients = this.filteredClients.filter(client => {
                          return client.documentList.length != 0;
                      });
                  }
              }
          });

          console.log('Filtered clients count:', this.filteredClients.length);

          this.currentPage = 1;
          this.totalPages = Math.ceil(this.filteredClients.length / PAGE_SIZE);
          this.updatePaginatedClients();

          this.showSpinner = false;
      }

      updatePaginatedClients() {
          const startIdx = (this.currentPage - 1) * PAGE_SIZE;
          const endIdx = startIdx + PAGE_SIZE;
          this.paginatedClients = this.filteredClients.slice(startIdx, endIdx);
      }

      nextPage() {
          if (this.currentPage < this.totalPages) {
              this.currentPage++;
              this.updatePaginatedClients();
          }
      }

      prevPage() {
          if (this.currentPage > 1) {
              this.currentPage--;
              this.updatePaginatedClients();
          }
      }

      goToFirstPage() {
          this.currentPage = 1;
          this.updatePaginatedClients();
      }

      goToLastPage() {
          this.currentPage = this.totalPages;
          this.updatePaginatedClients();
      }

      // Método para verificar si el registro es una cuenta
      get isAccountRecord() {
          return this.sObjectType === 'Account'
      }

      get processedClients() {
          let aux = this.paginatedClients.map(client => {
              const fields = this.ACCOUNT_FIELDS.map(field => {
                  let value = client[field.fieldName];

                  // Si el campo es OwnerName, obtener propietarios de las valoraciones
                  if (field.fieldName === 'OwnerName' && client.valorationList && client.valorationList.length > 0) {
                      console.log('Processing OwnerName for client:', client.clientId);
                      console.log('Valoration list:', client.valorationList);

                      // Obtener propietarios únicos de las valoraciones
                      const uniqueOwners = [...new Set(
                          client.valorationList
                              .filter(val => {
                                  // Intentar diferentes formas de acceder al nombre del propietario
                                  const ownerName = val.Owner?.Name || val.OwnerName || null;
                                  console.log('Val OwnerId:', val.OwnerId, 'OwnerName:', ownerName);
                                  return ownerName != null;
                              })
                              .map(val => val.Owner?.Name || val.OwnerName)
                      )];

                      console.log('Unique owners:', uniqueOwners);
                      value = uniqueOwners.length > 0 ? uniqueOwners.join(', ') : value;
                  }

                  return {
                      id: client.clientId,
                      label: field.label,
                      value: value
                  };
              });
              return { ...client, fields };
          });

          return aux
      }

      get isFirstPage() {
          return this.currentPage === 1
      }

      get isLastPage() {
          return this.currentPage === this.totalPages
      }
  }