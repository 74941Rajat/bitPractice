import { LightningElement,api } from 'lwc';
import refershrate from '@salesforce/apex/RefreshItemController.RefreshRate';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class ReferchWorkItemValues extends LightningElement {
    @api recordId;

    handleclick() {
        refershrate({ recordId: this.recordId })
        .then(result => {
                this.dispatchEvent(     
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Rate refreshed successfully',
                        variant: 'success'
                    })
                );
             setTimeout(() => window.location.reload(), 2000);
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body.message,
                        variant: 'error'
                    })
                );
            });  
    }
}