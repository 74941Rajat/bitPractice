import { LightningElement, api, track, wire } from 'lwc';
import getFilteredEntries from '@salesforce/apex/PricebookEntryController.getFilteredEntries';
import updateEntries from '@salesforce/apex/PricebookEntryController.updateEntries';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class PricebookEntryMassUpdater extends LightningElement {
    @api recordId;

    @track allEntries = [];
    @track selectedRowIds = [];
    @track isLoading = false;

    unitPrice;
    discount;
    useStandardPrice = false;
    searchKey = '';

    wiredResult;

    columns = [
        { label: 'Product Name', fieldName: 'Product2Name', type: 'text' },
        { label: 'Unit Price', fieldName: 'UnitPrice', type: 'currency' },
        {
            label: 'Discount %',
            fieldName: 'Discount__c',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 2, maximumFractionDigits: 2 }
        },
        { label: 'Discounted List Price', fieldName: 'Discounted_List_Price__c' }
    ];

    @wire(getFilteredEntries, { pricebookId: '$recordId', searchKey: '$searchKey' })
    wiredEntries(result) {
        this.wiredResult = result;
        const { data, error } = result;

        if (data) {
            this.allEntries = data.map(row => ({
                ...row,
                Product2Name: row.Product2?.Name
            }));
        } else if (error) {
            this.showToast('Error loading entries', error.body?.message || error.message, 'error');
        }
    }

    handleInputChange(event) {
        const { name, value } = event.target;
        if (name === 'UnitPrice') this.unitPrice = parseFloat(value);
        if (name === 'Discount__c') this.discount = parseFloat(value);
    }

    handleSearchChange(event) {
        this.searchKey = event.target.value;
    }

    handleRowSelection(event) {
        this.selectedRowIds = event.detail.selectedRows.map(row => row.Id);
    }

    async handleMassUpdate() {
        if (this.selectedRowIds.length === 0) {
            this.showToast('Error', 'No rows selected', 'error');
            return;
        }

        this.isLoading = true;

        const updated = this.allEntries
            .filter(entry => this.selectedRowIds.includes(entry.Id))
            .map(entry => {
                let updatedEntry = { Id: entry.Id };
                if (this.unitPrice !== undefined) updatedEntry.UnitPrice = this.unitPrice;
                if (this.discount !== undefined) updatedEntry.Discount__c = this.discount;
                updatedEntry.UseStandardPrice = this.useStandardPrice;
                return updatedEntry;
            });

        try {
            await updateEntries({ entriesToUpdate: updated });
            await refreshApex(this.wiredResult); // auto refresh after update

            this.showToast('Success', `${updated.length} entries updated successfully.`, 'success');

            // Reset inputs and selection
            this.unitPrice = undefined;
            this.discount = undefined;
            this.selectedRowIds = [];
        } catch (err) {
            this.showToast('Error', err.body?.message || err.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}