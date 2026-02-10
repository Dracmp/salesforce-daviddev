import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import Id from "@salesforce/user/Id";
import createComment from '@salesforce/apex/ArticleCommentController.createComment';
import getCommentList from '@salesforce/apex/ArticleCommentController.getCommentList';
import createResponse from '@salesforce/apex/ArticleCommentController.createCommentResponse';
import deleteComment from '@salesforce/apex/ArticleCommentController.deleteComment';

export default class KnowledgeCommentLWC extends LightningElement {
  @api recordId;
  @track commentsByArticle = [];
  @track showCommentsByArticle = false;
  loading = false;
  commentSelectedReply;
  showCommentArea = false;
  newComment;
  replyingToCommentId = null;
  articleUrl;
  userToReply;
  currentUserId;

  connectedCallback() {
    this.currentUserId = Id;
    this.articleUrl = window.location.href;
    this.getCommentsList();
  }

  getCommentsList() {
    this.loading = true;
    getCommentList({ articleParentId: this.recordId })
      .then((result) => {
        if (result.success) {
          this.processComments(result.data);
        } else {
          this.showToast('Error', result.error, 'error');
        }
        this.loading = false;
      })
      .catch((error) => {
        this.showToast('Error', JSON.stringify(error), 'error');
        this.loading = false;
      });
  }

  processComments(data) {
    let newData = Object.values(data);
    this.commentsByArticle = newData
        .map((item) => {
            let responses = newData
                .filter((comment) => comment.Parent_Comment__c === item.Id)
                .map((comment) => 
                    Object.assign({}, comment, {
                        Url: `/lightning/r/User/${comment.CreatedById}/view`,
                        Date: new Date(comment.CreatedDate).toLocaleString('es-ES'),
                        DeleteComment: this.currentUserId === comment.CreatedById ? true : false
                    })
                );

            return Object.assign({}, item, {
                Url: `/lightning/r/User/${item.CreatedById}/view`,
                Date: new Date(item.CreatedDate).toLocaleString('es-ES'),
                DeleteComment: this.currentUserId === item.CreatedById ? true : false,
                responses: responses
            });
        })
        .filter((item) => !item.Parent_Comment__c);
    this.showCommentsByArticle = true;
  }

  handleChange(event) {
    this.newComment = event.target.value;
  }

  handlePostClick() {
    this.loading = true;
    createComment({ articleParentId: this.recordId, comment: this.newComment, articleUrl: this.articleUrl })
      .then((result) => {
        if (result.success) {
          this.showCommentArea = false;
          this.newComment = '';
          this.getCommentsList();
        } else {
          this.showToast('Error', result.error, 'error');
        }
        this.loading = false;
      })
      .catch((error) => {
        this.showToast('Error!', JSON.stringify(error), 'error');
        this.loading = false;
      });
  }

  handleReply(event) {
    this.replyingToCommentId = event.currentTarget.dataset.id;
    this.commentSelectedReply = this.commentsByArticle.find((comment) => comment.Id == this.replyingToCommentId);
    this.userToReply = this.commentSelectedReply.CreatedById;
    this.showCommentArea = true;
    this.showCommentsByArticle = false;
  }

  handlePostReply() {
    this.loading = true;
    createResponse({
      articleParentId: this.recordId,
      commentParentId: this.commentSelectedReply.Id,
      responseText: this.newComment,
      articleUrl: this.articleUrl,
      notificationReceiverId: this.userToReply
    })
      .then((result) => {
        if (result.success) {
          this.newComment = '';
          this.showCommentArea = false;
          this.getCommentsList();
        } else {
          this.showToast('Error', result.error, 'error');
        }
        this.loading = false;
      })
      .catch((error) => {
        this.showToast('Error!', JSON.stringify(error), 'error');
        this.loading = false;
      });
  }

  handleOpenTextArea() {
    this.showCommentArea = true;
    this.replyingToCommentId = null;
  }

  handleDelete(event) {
    this.loading = true;
    this.replyingToCommentId = event.currentTarget.dataset.id;
    deleteComment({ commentId: this.replyingToCommentId })
      .then((result) => {
        if (result.success) {
          this.getCommentsList();
        } else {
          this.showToast('Error', result.error, 'error');
        }
        this.loading = false;
      })
      .catch((error) => {
        this.showToast('Error!', JSON.stringify(error), 'error');
        this.loading = false;
      });
  }

  handleReturn() {
    this.showCommentArea = false;
    this.showCommentsByArticle = true;
  }

  showToast(title, message, variant) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: title,
        message: message,
        variant: variant
      })
    );
  }
}