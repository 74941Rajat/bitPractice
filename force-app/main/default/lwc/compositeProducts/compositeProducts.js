import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getCompositeProducts from '@salesforce/apex/CompositeProductController.getCompositeProducts';
import deleteCompositeProduct from '@salesforce/apex/CompositeProductController.deleteCompositeProduct';
import updateCompositeProducts from '@salesforce/apex/CompositeProductController.updateCompositeProducts';
import getActivePricebooks from '@salesforce/apex/PricebookController.getActivePricebooks';
import updateRate from '@salesforce/apex/PricebookController.giveTheRateofUpdatepriceBook';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import IS_COMPOSITE_FIELD from '@salesforce/schema/Product2.IsComposite__c';

const FIELDS = [IS_COMPOSITE_FIELD];

export default class CompositeProducts extends LightningElement {

    @api recordId;
    isComposite = false;
    showModal = false;
    
    @track pricebookOptions = [];
    @track selectedPricebookId;
    @track selectedPricebookName;
    
    @track draftValues = [];
    compositeProducts = [];

    wiredCompositeProductsResult; // Holds the wire result for refresh

    columns = [
        { label: 'Product Name', fieldName: 'Product_Name__c', type: 'text' },
        { label: 'Quantity', fieldName: 'Quantity__c', type: 'number', editable: true },
        { label: 'Base Rate', fieldName: 'Base_Rate__c', type: 'currency' },
        { label: 'Total Amount', fieldName: 'TotalAmount__c', type: 'currency' },
        {
            type: 'button-icon',
            fixedWidth: 40,
            typeAttributes: {
                iconName: 'utility:delete',
                title: 'Delete',
                name: 'delete',
                alternativeText: 'Delete'
            }
        }
    ];

    @wire(getActivePricebooks)
    wiredPricebook({ data, error }) {
        if (data) {
            this.pricebookOptions = data.map(pb => ({
                label: pb.Name,
                value: pb.Id
            }));
        } else if (error) {
            console.error('Error fetching price books:', error);
        }
    }

    handlePricebook(event) {
        this.selectedPricebookId = event.target.value;
        const selectedOption = this.pricebookOptions.find(pb => pb.value === this.selectedPricebookId);
        this.selectedPricebookName = selectedOption ? selectedOption.label : '';
        console.log('Selected Pricebook Id:', this.selectedPricebookId);
        console.log('Selected Pricebook Name:', this.selectedPricebookName);
        updateRate({pricebookId:this.selectedPricebookId,productId:this.recordId})
            .then(result => {
                console.log('Updated the rate:', result);
                return refreshApex(this.wiredCompositeProductsResult);
            })
         .catch(error => {
            console.log('Error updating the rate:', error);
        });
    }

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredRecord({ data, error }) {
        if (data) {
            this.isComposite = data.fields.IsComposite__c.value;
        } else if (error) {
            console.error('Error loading product record:', error);
        }
    }

    @wire(getCompositeProducts, { productId: '$recordId' })
    wiredCompositeProducts(result) {
        this.wiredCompositeProductsResult = result;
        if (result.data) {
            this.compositeProducts = result.data;
            this.draftValues = [];
        } else if (result.error) {
            console.error('Error fetching composite products:', result.error);
        }
    }

    handleNew() {
        this.showModal = true;
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        if (actionName === 'delete') {
            this.deleteRecord(row.Id);
        }
    }

    deleteRecord(recordId) {
        deleteCompositeProduct({ recordId })
            .then(() => {
                this.showToast('Deleted', 'Record deleted successfully', 'success');
                return refreshApex(this.wiredCompositeProductsResult);
            })
            .catch(error => {
                console.error('Error deleting record:', error);
                this.showToast('Error', 'Failed to delete record', 'error');
            });
    }

    handleSave(event) {
        const updatedFields = event.detail.draftValues;
        updateCompositeProducts({ updatedList: updatedFields })
            .then(() => {
                this.showToast('Updated', 'Records updated successfully', 'success');
                this.draftValues = [];
                return refreshApex(this.wiredCompositeProductsResult);
            })
            .catch(error => {
                console.error('Error updating records:', error);
                this.showToast('Error', 'Failed to update records', 'error');
            });
    }

    handleClose() {
        this.showModal = false;
        refreshApex(this.wiredCompositeProductsResult);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}