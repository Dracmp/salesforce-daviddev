import { LightningElement, api, track } from "lwc"
import getDocumentsForValoracion from "@salesforce/apex/ValDocumentsHelper.getDocumentsForValoracion";
import hasPendingDiseaseQuestions from "@salesforce/apex/ValSectionMedicalDataController.hasPendingDiseaseQuestions";
import getValoracionData from '@salesforce/apex/ValMainFlowController.getValoracionData';
import getBuyerPersona from '@salesforce/apex/ValMainFlowController.getBuyerPersona';
import getAccountData from "@salesforce/apex/ValMainFlowController.getAccountData";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ValMainFlow extends LightningElement {
  @api valoracionId
  @api accountId
  @track activeSection = "pending"
  @track activeTab = "documents"
  @track pendingDocuments = []
  @track inValidationDocuments = []
  @track validatedDocuments = []
  @track rejectedDocuments = []
  @track dniValidado = false
  @track advisorFirstName = '';
  @track advisorLastName = '';
  @track advisorFullName = '';
  @track accountData = {}
  @track activeBadgeSection = 'pending'; // match default activeSection
  @track hasPendingMedicalQuestions = false;
      @track showInstructions = false;

    openModal() {
        this.showInstructions = true;
    }

    closeModal() {
        this.showInstructions = false;
    }

    stopPropagation(event) {
        event.stopPropagation();
    }
  
  connectedCallback() {
    console.log("✅ Entrando en valMainFlow para ID:", this.valoracionId)
    this.cargarDocumentos()
    this.cargarDatosValoracion();

    getBuyerPersona({ valoracionId: this.valoracionId })
      .then((result) => {
        this.buyerPersona = result;
        console.log("🧠 BuyerPersona cargado:", result);
      })
      .catch((error) => {
        console.error("❌ Error al obtener BuyerPersona:", error);
      });

    this.template.addEventListener("refreshdocuments", () => {
      console.log("🔄 Evento refreshdocuments recibido en valMainFlow")
      this.cargarDocumentos()
    })

    if (this.accountId) {
        this.cargarDatosAccount();
      
        hasPendingDiseaseQuestions({ accountId: this.accountId })
          .then(result => {
            this.hasPendingMedicalQuestions = result;
            console.log('🧠 ¿Preguntas médicas pendientes?', result);
          })
          .catch(error => {
            console.error('❌ Error al verificar preguntas médicas pendientes:', error);
          });
      } else {
        console.warn("⚠️ No se ha pasado accountId para obtener datos de Account");
      }
  }

  cargarDocumentos() {
    console.log(
      "🔄 Llamando a getDocumentsForValoracion con ID:",
      this.valoracionId,
    )
    getDocumentsForValoracion({ valoracionId: this.valoracionId })
      .then((result) => {
        const nuevosSinSubir = []
        const nuevosEnValidacion = []
        const nuevosValidados = []
        const nuevosRechazados = []

        result.forEach((doc) => {
          if (!doc) return

          const nameLower = doc.name ? doc.name.toLowerCase() : ""
          doc.isDni = nameLower.includes("dni")

          if (doc.isDni) {
            this.dniDocument = doc
            if (doc.fileValidated) {
              this.dniValidado = true
              nuevosValidados.push(doc)
            } else if (doc.fileInValidation) {
              nuevosEnValidacion.push(doc)
            } else if (doc.fileRejected) {
              nuevosRechazados.push(doc)
            } else {
              nuevosSinSubir.push(doc)
            }
          } else {
            if (doc.fileValidated) {
              nuevosValidados.push(doc)
            } else if (doc.fileInValidation) {
              nuevosEnValidacion.push(doc)
            } else if (doc.fileRejected) {
              nuevosRechazados.push(doc)
            } else {
              nuevosSinSubir.push(doc)
            }
          }
        })

        this.pendingDocuments = [...nuevosSinSubir]
        this.inValidationDocuments = [...nuevosEnValidacion]
        this.validatedDocuments = [...nuevosValidados]
        this.rejectedDocuments = [...nuevosRechazados]

        console.log(
          "✅ pendingDocuments final:",
          JSON.stringify(this.pendingDocuments),
        )
        console.log(
          `✅ Clasificación: pending=${this.pendingDocuments.length}, inValidation=${this.inValidationDocuments.length}, validated=${this.validatedDocuments.length}, rejected=${this.rejectedDocuments.length}`,
        )
        console.log(`✅ DNI validado: ${this.dniValidado}`)
  
  // Si estamos en pestaña de documentos, ajustar el acordeón por defecto según disponibilidad
    if (this.activeTab === 'documents') {
    if (nuevosSinSubir.length > 0) {
        this.activeSection = 'pending';
        this.activeBadgeSection = 'pending';
    } else if (nuevosEnValidacion.length > 0) {
        this.activeSection = 'invalidation';
        this.activeBadgeSection = 'invalidation';
    } else if (nuevosRechazados.length > 0) {
        this.activeSection = 'rejected';
        this.activeBadgeSection = 'rejected';
    } else if (nuevosValidados.length > 0) {
        this.activeSection = 'validated';
        this.activeBadgeSection = 'validated';
    } else {
        this.activeSection = 'pending'; // fallback
        this.activeBadgeSection = 'pending';
    }
}
      })
      .catch((error) => console.error("❌ Error al cargar documentos:", error))
}

  cargarDatosValoracion() {
    getValoracionData({ valoracionId: this.valoracionId })
      .then(result => {
        this.valoracionData = result;
        console.log("🧾 Valoración cargada:", result);

        // 💬 Extract advisor name fields
        this.advisorFirstName = result.Owner?.FirstName || '';
        this.advisorLastName = result.Owner?.LastName || '';
        this.advisorFullName = result.Owner?.Name || '';
      })
      .catch(error => {
        console.error("❌ Error al obtener la valoración:", error);
      });
  }

  cargarDatosAccount() {
    console.log(
      "🔄 Llamando a getAccountData con valoracionId:",
      this.valoracionId,
    )
    getAccountData({ valoracionId: this.valoracionId })
      .then((result) => {
        this.accountData = result
        console.log("✅ Datos de Account obtenidos:", this.accountData)
      })
      .catch((error) => console.error("❌ Error al obtener Account:", error))
  }

  get welcomeMessageParts() {
    const name = this.accountData.FirstName || '';
    const pendingCount = this.pendingDocuments?.length || 0;
    const rejectedCount = this.rejectedDocuments?.length || 0;
    const validatedCount = this.validatedDocuments?.length || 0;
    const inValidationCount = this.inValidationDocuments?.length || 0;
    const stage = this.valoracionData?.Stage__c || '';

    if (stage === 'Resultado') {
        return {
            greeting: `✅ ${name}, `,
            before: `ya puedes `,
            highlighted: `ver el resultado`,
            after: ` de tu valoración.`,
            highlightClass: 'highlight-result',
            section: 'result'
        };
    }

    if (this.hasPendingMedicalQuestions) {
        return {
            greeting: `⚠️ ${name}, `,
            before: `tienes `,
            highlighted: `preguntas pendientes`,
            after: `.`,
            highlightClass: 'highlight-pending',
            section: 'medical'
        };
    }

    if (rejectedCount > 0) {
        return {
            greeting: `⚠️ Hola ${name}, `,
            before: `tienes `,
            highlighted: `${rejectedCount} documento${rejectedCount === 1 ? '' : 's'} rechazado${rejectedCount === 1 ? '' : 's'}`,
            after: `.`,
            highlightClass: 'highlight-rejected',
            section: 'rejected'
        };
    }

    if (pendingCount > 0) {
        return {
            greeting: `Hola ${name}, `,
            before: `tienes `,
            highlighted: `${pendingCount} documento${pendingCount === 1 ? '' : 's'} pendiente${pendingCount === 1 ? '' : 's'}`,
            after: ` de aportar`,
            highlightClass: 'highlight-pending',
            section: 'pending'
        };
    }

    if (pendingCount === 0 && inValidationCount === 0 && rejectedCount === 0 && validatedCount > 0) {
        return {
            greeting: `¡Genial ${name}! `,
            before: ``,
            highlighted: `Todos tus documentos han sido validados`,
            after: ``,
            highlightClass: 'highlight-validated'
        };
    }

    return {
        greeting: `Hola ${name}, `,
        before: ``,
        highlighted: `aquí puedes aportar tus documentos 📄`,
        after: ``,
        highlightClass: ''
    };
}

get welcomeMessageClass() {
    const stage = this.valoracionData?.Stage__c || '';

    if (stage === 'Resultado') {
        return 'welcome-message highlight-block-result';
    }

    if (this.rejectedDocuments?.length > 0) {
        return 'welcome-message highlight-block';
    }
    return 'welcome-message';
}

handleBadgeClick(event) {
    const section = event.target.dataset.section;

    const tabSections = ['medical', 'result', 'personal', 'labor', 'pension'];
    if (tabSections.includes(section)) {
        this.switchTab(section);
        return;
    }

    this.activeSection = section;
    this.activeBadgeSection = section;

    setTimeout(() => {
        const summary = this.template.querySelector('.summary-badges');
        if (summary) {
            const topOffset = summary.getBoundingClientRect().top + window.scrollY - 40;
            window.scrollTo({
                top: topOffset,
                behavior: 'smooth'
            });
        }
    }, 0);
}

  get pendingBadgeClass() {
    return `badge badge-pending${this.activeBadgeSection === "pending" ? " badge-active-pending" : ""}`
  }

  get inValidationBadgeClass() {
    return `badge badge-validation${this.activeBadgeSection === "invalidation" ? " badge-active-validation" : ""}`
  }

  get validatedBadgeClass() {
    return `badge badge-validated${this.activeBadgeSection === "validated" ? " badge-active-validated" : ""}`
  }

  get rejectedBadgeClass() {
    return `badge badge-rejected${this.activeBadgeSection === "rejected" ? " badge-active-rejected" : ""}`
  }

  // 🧭 MÉTODOS DE NAVEGACIÓN
 
  handleClickDocuments() {
    this.activeTab = "documents"
  }
  handleClickPersonal() {
    this.activeTab = "personal"
  }
  handleClickLabor() {
    this.activeTab = "labor"
  }
  handleClickMedical() {
    this.activeTab = "medical"
  }
  handleClickPension() {
    this.activeTab = "pension"
  }
  handleClickResult() {
    this.activeTab = "result"
  }

  // 👁️ GETTERS de visibilidad
  
  get showDocuments() {
    return this.activeTab === "documents"
  }
  get showPersonal() {
    return this.activeTab === "personal"
  }
  get showLabor() {
    return this.activeTab === "labor"
  }
  get showMedical() {
    return this.activeTab === "medical"
  }
  get showPension() {
    return this.activeTab === "pension"
  }
  get showResult() {
    return this.activeTab === "result"
  }

  // 🎯 GETTERS de clase activa para cada botón
  
  get documentsButtonClass() {
    let classes = "nav-icon";
    if (this.activeTab === "documents") {
        classes += " active";
    }
    if (this.rejectedDocuments?.length > 0) {
        classes += " notification";
    }
    return classes;
}
  get personalButtonClass() {
    return this.activeTab === "personal" ? "nav-icon active" : "nav-icon"
  }
  get laborButtonClass() {
    return this.activeTab === "labor" ? "nav-icon active" : "nav-icon"
  }
  get medicalButtonClass() {
    let classes = "nav-icon";
    if (this.activeTab === "medical") {
        classes += " active";
    }
    if (this.hasPendingMedicalQuestions) {
        classes += " notification";
    }
    return classes;
}
  get pensionButtonClass() {
    return this.activeTab === "pension" ? "nav-icon active" : "nav-icon"
  }
  get resultButtonClass() {
    return this.activeTab === "result" ? "nav-icon active" : "nav-icon"
  }

  get showPensionButton() {
  const allowedPersonas = [
    'persona_1', 'persona_2', 'persona_3',
    'persona_4', 'persona_8', 'persona_9', 'persona_11'
  ];
  return (
    this.valoracionData?.MedicalVal__c === true &&
    allowedPersonas.includes(this.buyerPersona)
  );
  }

get showMedicalInfo() {
  const allowedPersonas = [
    'persona_1', 'persona_2', 'persona_3',
    'persona_4', 'persona_8', 'persona_9', 'persona_11'
  ];
  return allowedPersonas.includes(this.buyerPersona);
}

get showResultButton() {
    const stage = this.valoracionData?.Stage__c;
    const resultsSent = this.valoracionData?.ResultsSent__c === true;
    const viability = this.valoracionData?.ValorationViability__c;

    // ResultsSent true
    if (!resultsSent) {
        return false;
    }

    // Resultado + (Viable o Inviable)
    if (stage === 'Resultado' && (viability === 'Viable' || viability === 'Inviable')) {
        return true;
    }

    // Completada + (Viable o Inviable)
    if (stage === 'Completada' && (viability === 'Viable' || viability === 'Inviable')) {
        return true;
    }

    // Seguimiento + Futurible
    if (stage === 'Seguimiento' && viability === 'Futurible') {
        return true;
    }

    return false;
}

  // 🔤 Labels dinámicos
 
  get pendingLabel() {
    return `📂 Pendientes de subir (${this.pendingDocuments.length})`
  }
  get inValidationLabel() {
    return `🟠 En validación (${this.inValidationDocuments.length})`
  }
  get validatedLabel() {
    return `✅ Validados (${this.validatedDocuments.length})`
  }
  get rejectedLabel() {
    return `❌ Rechazados (${this.rejectedDocuments.length})`
  }

// Get para conocer los documentos en cada estado

  get hasPending() {
    return this.pendingDocuments?.length > 0
  }
  get hasInValidation() {
    return this.inValidationDocuments?.length > 0
  }
  get hasValidated() {
    return this.validatedDocuments?.length > 0
  }
  get hasRejected() {
    return this.rejectedDocuments?.length > 0
  }

  // 📊 Progreso

  get progressPercent() {
    const total =
      this.pendingDocuments.length +
      this.inValidationDocuments.length +
      this.validatedDocuments.length +
      this.rejectedDocuments.length
    return total > 0
      ? Math.round((this.validatedDocuments.length / total) * 100)
      : 0
  }

  get progressText() {
    return this.progressPercent === 100
      ? "¡Todos los documentos validados!"
      : `${this.progressPercent}% completado`
  }

  get birthdateFormatted() {
    if (!this.accountData.PersonBirthdate) return ""
    const date = new Date(this.accountData.PersonBirthdate)
    const day = String(date.getDate()).padStart(2, "0")
    const month = String(date.getMonth() + 1).padStart(2, "0")
    const year = date.getFullYear()
    return `${day}/${month}/${year}`
  }

  get documentTypeForDni() {
    return this.dniDocument && this.dniDocument.name
      ? this.dniDocument.name
      : ""
  }

  get pendingDocumentsWithKey() {
    return this.pendingDocuments.map(doc => ({
      ...doc,
      uniqueKey: `${doc.documentTypificationId || doc.id || 'pending'}-${doc.contentDocumentId || Date.now()}`
    }));
}
get rejectedDocumentsWithKey() {
    return this.rejectedDocuments.map((doc, index) => ({
        ...doc,
        uniqueKey: `${doc.documentTypificationId || doc.id || 'rejected'}-${index}`
    }));
}
get inValidationDocumentsWithKey() {
    return this.inValidationDocuments.map((doc, index) => ({
        ...doc,
        uniqueKey: `${doc.documentTypificationId || doc.id || 'invalidation'}-${index}`
    }));
}
get validatedDocumentsWithKey() {
    return this.validatedDocuments.map((doc, index) => ({
        ...doc,
        uniqueKey: `${doc.documentTypificationId || doc.id || 'validated'}-${index}`
    }));
}


  @track contentClass = "tab-content"

  handleClickDocuments() {
    this.switchTab("documents")
  }
  handleClickPersonal() {
    this.switchTab("personal")
  }
  handleClickLabor() {
    this.switchTab("labor")
  }
  handleClickMedical() {
    this.switchTab("medical")
  }
  handleClickPension() {
    this.switchTab("pension")
  }
  handleClickResult() {
    this.switchTab("result")
  }

handleCallAdvisor() {
    const isMobile = /Mobi|Android|iPhone|iPad/i.test(navigator.userAgent);

    if (isMobile) {
        window.location.href = 'tel:+34123456789'; // or dynamic number
    } else {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Llamada no disponible',
                message: 'Abre esta página desde un móvil para llamar a tu asesor.',
                variant: 'info'
            })
        );
    }
}

  handleEmailAdvisor() {
    const advisorName = this.advisorFirstName || this.advisorFullName || 'tu asesor/a';
    const subject = `Consulta sobre mi valoración (${this.valoracionId})`;
    const body = `Hola ${advisorName},\n\nMe gustaría hablar contigo acerca de mi valoración.\n\nGracias de antemano,\n\nUn saludo.`;

    const mailtoLink = `mailto:valoraciones@campmanyabogados.com?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
    window.location.href = mailtoLink;
  }

  switchTab(tabName) {
    this.contentClass = "tab-content" // reset first
    this.activeTab = tabName

    // Force fade-in transition with slight async delay
    setTimeout(() => {
      this.contentClass = "tab-content fade-in"
    }, 0)
  }

}