import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import cloneShutteringRecord from '@salesforce/apex/ShutteringCloneController.cloneShutteringRecord';

export default class ShutteringCloner extends NavigationMixin(LightningElement) {
    @api recordId;

    handleClone() {
        cloneShutteringRecord({ shutteringId: this.recordId })
            .then((newId) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Shuttering record cloned successfully!',
                        variant: 'success'
                    })
                );

                // Navigate to the newly cloned record
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: newId,
                        objectApiName: 'Shuttering__c',
                        actionName: 'view'
                    }
                });
            })
            .catch((error) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error cloning Shuttering record',
                        message: error?.body?.message || 'Unknown error occurred.',
                        variant: 'error'
                    })
                );
            });
    }
}