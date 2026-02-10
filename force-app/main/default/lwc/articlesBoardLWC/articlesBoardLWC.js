import { LightningElement, api, wire } from 'lwc';
import firstFilteredArticlesSearch from '@salesforce/apex/BoardArticlesController.firstFilteredArticlesSearch';
import searchArticlesByParam from '@salesforce/apex/BoardArticlesController.searchArticlesByParam';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const EXPEDIENTE_FIELDS = [
    "CaseRecord__c.Court__c",
    "CaseRecord__c.MainPathology__c"
]

const COURT_FIELD = [
    "Address__c.Name"
]

export default class ArticlesBoardLWC extends LightningElement {
  @api recordId;
  baseUrl;
  groupName = 'Legal';
  courtId;
  courtName;
  pathology;
  categorizedArticles = [];
  param;


  connectedCallback(){
    this.baseUrl = window.location.origin + '/lightning/r/Knowledge__kav/';
} 

  @wire(getRecord, { recordId: "$recordId", fields: EXPEDIENTE_FIELDS})
    getArticles( {error, data} ) {
        if (error) {
            console.error('Error retrieving article details:', error);
            this.showNotification('Error', 'Failed to load article details', 'error');
        } else if (data) {
            this.courtId = data.fields.Court__c.value;
            this.pathology = data.fields.MainPathology__c.displayValue;
        }
    }

    @wire(getRecord, { recordId: "$courtId", fields: COURT_FIELD})
    getCourt( {error, data} ) {
        if (error) {
            console.error('Error retrieving article details:', error);
            this.showNotification('Error', 'Error cargando los articulos', 'error');
        } else if (data) {
            this.courtName = data.fields.Name.value;
            this.loadArticles();
        }
    }

  loadArticles() {
    firstFilteredArticlesSearch({ groupName: this.groupName, court: this.courtName, pathology: this.pathology })
      .then((data) => {
        this.categoryObjectController(data);
      })
      .catch((error) => {
        console.error('Error retrieving articles:', error);
        this.showNotification('Error', 'Error cargando los articulos', 'error');
      });
  }

  categoryObjectController(data){
    const articlesByCategory = {};
    for (const articleId in data) {
      if (data.hasOwnProperty(articleId)) {
        const article = data[articleId];
        const category = article.Category;
        const categoryfinal = category.replaceAll('_', ' ');

        if (!articlesByCategory[categoryfinal]) {
          articlesByCategory[categoryfinal] = {
            categoryfinal,
            articles: []
          };
        }

        articlesByCategory[categoryfinal].articles.push({
          Id: articleId,
          Title: article.Title,
          Url: this.baseUrl + articleId + '/view'
        });
      }
    }

    this.categorizedArticles = undefined;
    this.categorizedArticles = Object.values(articlesByCategory);
  }

  changeHandler(event){
    this.param = event.detail.value;
  }

  handleSearch(){
    searchArticlesByParam({ groupName: this.groupName, param: this.param })
    .then((data) => {
        console.log(data);
      this.categoryObjectController(data);
    })
    .catch((error) => {
      console.error('Error retrieving articles:', error);
      this.showNotification('Error', 'Failed to load articles', 'error');
    });
}

  showNotification(title, message, variant) {
    const evt = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant,
    });
    this.dispatchEvent(evt);
}
}