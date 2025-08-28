import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import clonePricebookWithEntries from '@salesforce/apex/PricebookCloneController.clonePricebookWithEntries';
import { NavigationMixin } from 'lightning/navigation';

export default class PricebookCloner extends NavigationMixin(LightningElement) {
    @api recordId;

    handleClone() {
        clonePricebookWithEntries({ pricebookId: this.recordId })
            .then((newId) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Pricebook and its entries cloned successfully.',
                        variant: 'success'
                    })
                );

                // Navigate to the newly cloned Pricebook
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: newId,
                        objectApiName: 'Pricebook2',
                        actionName: 'view'
                    }
                });
            })
            .catch((error) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body?.message || 'Failed to clone pricebook.',
                        variant: 'error'
                    })
                );
            });
    }
}