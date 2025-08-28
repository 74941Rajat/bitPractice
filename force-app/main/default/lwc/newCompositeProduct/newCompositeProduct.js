import { LightningElement, api, track } from 'lwc';
import getProductsByPricebook from '@salesforce/apex/PricebookController.getProductsByPricebook';
import saveCompositeProducts from '@salesforce/apex/CompositeProductController.saveCompositeProducts';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class NewCompositeProduct extends LightningElement {

    @api recordId;

    @track productEntries = [];
    @track selectedProducts = [];
    @track draftValues = [];
    @track currentStep = '1';
    isEnablecancel = true;

    columns = [
        { label: 'Product Name', fieldName: 'ProductName', type: 'text' },
        { label: 'Base Price', fieldName: 'UnitPrice', type: 'currency' }
    ];

    editColumns = [
        { label: 'Product Name', fieldName: 'ProductName', type: 'text' },
        { label: 'Quantity', fieldName: 'Quantity__c', type: 'number', editable: true },
        { label: 'Base Rate', fieldName: 'Rate__c', type: 'currency' }
    ];

    // Auto-load products when Step 1 becomes active
    get isStepOne() {
        if (this.currentStep === '1' && (!this.productEntries || this.productEntries.length === 0)) {
            this.handlePricebook();
        }
        return this.currentStep === '1';
    }

    get isStepTwo() {
        return this.currentStep === '2';
    }

    get isEnablenext() {
        return this.currentStep !== '2';
    }

    get isEnablePrev() {
        return this.currentStep !== '1';
    }

    get isEnablefinish() {
        return this.currentStep === '2';
    }

    handlePricebook() {
        getProductsByPricebook()
            .then(result => {
                this.productEntries = result.map(entry => ({
                    Id: entry.Product2Id,              // Used as key for datatable
                    Product2Id: entry.Product2Id,      // Explicitly store Product2Id
                    UnitPrice: entry.UnitPrice,
                    ProductName: entry.Product2.Name
                }));
            })
            .catch(error => {
                console.error('Error fetching products:', error);
                this.showToast('Error', 'Failed to fetch products', 'error');
            });
    }

    handleProductRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedProducts = selectedRows.map(row => ({
            Id: row.Id,
            Product2Id: row.Product2Id,
            ProductName: row.ProductName,
            Quantity__c: 1,
            Rate__c: row.UnitPrice,
            Sale_Rate__c: row.UnitPrice
        }));
    }

    handleSave(event) {
        const updates = event.detail.draftValues;

        this.selectedProducts = this.selectedProducts.map(prod => {
            const changed = updates.find(update => update.Id === prod.Id);
            return changed ? { ...prod, ...changed } : prod;
        });

        this.draftValues = [];
    }

    handleonclickstep(event) {
        this.currentStep = event.target.value;
    }

    handlecancel() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleCancelx() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handlenext() {
        if (this.currentStep === '1') {
            this.currentStep = '2';
            this.isEnablecancel = false;
        }
    }

    handlePrev() {
        if (this.currentStep === '2') {
            this.currentStep = '1';
            this.isEnablecancel = true;
        }
    }

    handlefinish() {
        const finalSelectedProducts = this.selectedProducts.map(pro => ({
            Product_Name__c: pro.ProductName,
            Quantity__c: pro.Quantity__c,
            Base_Rate__c: pro.Rate__c,
            product_Id__c: pro.Product2Id,
            Main_Product__c: this.recordId
        }));

        saveCompositeProducts({ compositeList: finalSelectedProducts })
            .then(() => {
                this.showToast('Success', 'Composite Products saved successfully', 'success');
                this.selectedProducts = [];
                this.dispatchEvent(new CustomEvent('close'));
            })
            .catch(error => {
                console.error(error);
                this.showToast('Error', 'Failed to save Composite Products', 'error');
            });
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
}