import { LightningElement, api, track } from 'lwc';
import getActiveSubscription from '@salesforce/apex/UserProfileHeaderController.getActiveSubscription';
import cancelSubscription from '@salesforce/apex/UserProfileHeaderController.cancelSubscription';
import activeRenewal from '@salesforce/label/c.ActiveRenewal';
import cancelledRenewal from '@salesforce/label/c.CancelledRenewal';
import cancelRenewal from '@salesforce/label/c.CancelRenewal';
import ifYouContinueTheRenewalWillBeCancelled from '@salesforce/label/c.IfYouContinueTheRenewalWillBeCancelled';
import doYouWishToContinue from '@salesforce/label/c.DoYouWishToContinue';
import cancel from '@salesforce/label/c.Cancel';
import continueLabel from '@salesforce/label/c.Continue';
import correctlyCancelledRenewal from '@salesforce/label/c.CorrectlyCancelledRenewal';
import renewalCancellationError from '@salesforce/label/c.RenewalCancellationError';
import subscriptionEnds from '@salesforce/label/c.SubscriptionEnds';

export default class UserProfileHeader extends LightningElement {
    @api 
    get recordId(){
        return this._recordId;
    }
    set recordId(value){
        this._recordId = value;
        this.retrieveActiveSubscription();
    }
    @track subscription;
    @track product;
    @track planName = '';
    @track hasActiveProduct = false;
    @track isCancellable = false;
    @track confirmWindowInfo = {};

    labels = {
        activeRenewal,
        cancelledRenewal,
        cancelRenewal,
        ifYouContinueTheRenewalWillBeCancelled,
        doYouWishToContinue,
        cancel,
        continueLabel,
        correctlyCancelledRenewal,
        renewalCancellationError,
        subscriptionEnds
    };

    get subscriptionEndDate(){
        var d = new Date(0); // The 0 there is the key, which sets the date to the epoch
        d.setUTCSeconds(this.subscription.current_period_end);
        return this.formatDate(d);
    }

    get subscriptionStartDate(){
        var d = new Date(0); // The 0 there is the key, which sets the date to the epoch
        d.setUTCSeconds(this.subscription.current_period_start);
        return this.formatDate(d);
    }

    get remainingDays(){
        var d1 = new Date(0); // The 0 there is the key, which sets the date to the epoch
        d1.setUTCSeconds(this.subscription.current_period_end);
        var d2 = new Date();
        var diffTime = Math.abs(d1 - d2);
        return Math.ceil(diffTime / (1000 * 60 * 60 * 24));
    }

    get statusDescription(){
        switch(this.subscription.status){
            case 'active':
                return this.labels.activeRenewal;
            case 'canceled':
                return this.labels.cancelledRenewal;
            default :
                return this.subscription.status;   
        }
    }

    formatDate(dt){
        var dd = dt.getDate();
        var mm = (dt.getMonth()+1);
        var yy = dt.getFullYear().toString();
        
        if(dd < 10) {
            dd = '0'+dd
        }
        if(mm < 10) {
            mm = '0'+mm
        }

        return dd + '/' + mm + '/' + yy;
    }

    formatDateLong(dt){
        var dd = dt.getDate();
        var mm = (dt.getMonth()+1);
        var yy = dt.getFullYear().toString();
        return dd + ' de ' + this.getMonthName(mm) + ' de ' + yy;
    }

    getMonthName(mm){
        switch(mm){
            case 1:
                return 'enero';
            case 2:
                return 'febrero';
            case 3:
                return 'marzo';
            case 4:
                return 'abril';
            case 5:
                return 'mayo';
            case 6:
                return 'junio';
            case 7:
                return 'julio';
            case 8:
                return 'agosto';
            case 9:
                return 'septiembre';
            case 10:
                return 'octubre';
            case 11:
                return 'noviembre';
            case 12:
                return 'diciembre';
        }
    }

    openModal(){
        this.template.querySelector('.cancel-popup').show();
    }

    hideModal(){
        this.template.querySelector('.cancel-popup').hide();
    }

    openConfirmWindow(windowOptions){
        this.hideModal();
        this.confirmWindowInfo = windowOptions;
        this.template.querySelector('.confirm-window').show();
        setTimeout(() => {
            this.closeConfirmWindow();
            window.location.reload();
        }, 2000);
    }

    closeConfirmWindow(){
        this.template.querySelector('.confirm-window').hide();
    }

    retrieveActiveSubscription(){
        var self = this;
        getActiveSubscription()
        .then(
            function(resultStr){
                console.log('resultStr: ' + resultStr);
                
                var result = JSON.parse(resultStr);                
                if(result.status == 'success'){                    
                    self.subscription = result.subscription;
                    self.product = result.product;
                    self.hasActiveProduct = self.subscription.plan.active;
                    self.isCancellable = result.subscription.cancel_at_period_end != true;
                    console.log('hasActiveProduct: ' + self.hasActiveProduct);
                    
                } else if(result.message){
                    console.log("Error: " + result.message);
                } else {
                    console.log("Error while retrieving subscription.");
                }
            }
        )
        .catch(
            function(err){
                console.log("Error: " + err.message);
                
            }
        );
    }

    unsubscribe(){
        var self = this;
        console.log('unsubscribe');  
        cancelSubscription({subscriptionId : this.subscription.id})
        .then(
            function(resultStr){
                console.log('resultStr: ' + resultStr);
                var result = JSON.parse(resultStr);                
                if(result.status == 'success'){               
                    self.subscription = result.subscription;
                    self.product = result.product;
                    self.hasActiveProduct = self.subscription.plan.active;
                    self.isCancellable = result.subscription.status === 'active';                    
                    self.openConfirmWindow({header: self.labels.cancelledRenewal, bodyIcon: 'utility:check', bodyText: self.labels.correctlyCancelledRenewal });
                } else if(result.message){
                    self.openConfirmWindow({header: 'Error', bodyIcon: 'utility:error', bodyText: self.labels.renewalCancellationError });
                } else {
                    self.openConfirmWindow({header: 'Error', bodyIcon: 'utility:error', bodyText: self.labels.renewalCancellationError });
                }
            }
        )
        .catch(
            function(err){
                console.log("Error: " + err.message);
                self.openConfirmWindow({header: 'Error', bodyIcon: 'utility:error', bodyText: self.labels.renewalCancellationError });
            }
        );
    }

}